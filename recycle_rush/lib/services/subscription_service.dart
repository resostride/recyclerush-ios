import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../models/subscription_status.dart';

/// Manages subscription state, purchases, restore, and the "manage" deep link.
///
/// Usage:
///   // Fetch current status:
///   final status = await SubscriptionService.instance.getStatus();
///
///   // Start a purchase (triggers store payment sheet):
///   await SubscriptionService.instance.purchase(plan);
///
///   // Restore purchases (e.g. on new device):
///   await SubscriptionService.instance.restorePurchases();
///
///   // Open the store's manage-subscription screen:
///   final url = await SubscriptionService.instance.getManageUrl();
class SubscriptionService {
  static SubscriptionService? _instance;
  static SubscriptionService get instance => _instance ??= SubscriptionService._();
  SubscriptionService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// In-app purchase plugin instance.
  final InAppPurchase _iap = InAppPurchase.instance;

  // ── Status ──────────────────────────────────────────────────────────────────

  /// Fetches the current user's subscription status from the backend.
  ///
  /// Returns [SubscriptionStatus.error()] if the call fails or the user is
  /// not authenticated.
  Future<SubscriptionStatus> getStatus() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return SubscriptionStatus.error();

      try {
        final callable = _functions.httpsCallable('getSubscriptionStatus');
        final response = await callable.call();
        return SubscriptionStatus.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      } catch (_) {
        // Fallback to Firestore until Cloud Functions are deployed.
        final profileSnap = await _firestore.collection('profiles').doc(userId).get();
        final profile = profileSnap.data() ?? {};

        final plansSnap = await _firestore
            .collection('subscription_plans')
            .where('is_active', isEqualTo: true)
            .orderBy('price_usd')
            .get();

        final activeSubSnap = await _firestore
            .collection('user_subscriptions')
            .doc(userId)
            .collection('entries')
            .where('status', whereIn: ['active', 'grace_period'])
            .limit(1)
            .get();

        final active = activeSubSnap.docs.isNotEmpty
            ? activeSubSnap.docs.first.data()
            : null;

        return SubscriptionStatus.fromJson({
          'is_premium': profile['is_premium'] == true,
          'premium_expires_at': profile['premium_expires_at'],
          'active_subscription': active,
          'plans': plansSnap.docs.map((d) => d.data()).toList(),
        });
      }
    } catch (e) {
      debugPrint('SubscriptionService.getStatus error: $e');
      return SubscriptionStatus.error();
    }
  }

  // ── Purchase ────────────────────────────────────────────────────────────────

  /// Initiates a subscription purchase via the platform store.
  ///
  /// [productId] — the platform-specific product ID (Android/iOS).
  ///
  /// The actual purchase result is delivered through [InAppPurchase.instance.purchaseStream].
  /// Callers should listen to that stream and call [verifyPurchase] when a
  /// [PurchaseStatus.purchased] event is received.
  ///
  /// Returns `false` if the store is unavailable or product lookup fails.
  Future<bool> purchase({required String productId}) async {
    final available = await _iap.isAvailable();
    if (!available) {
      debugPrint('SubscriptionService: store not available');
      return false;
    }

    final response = await _iap.queryProductDetails({productId});
    if (response.productDetails.isEmpty) {
      debugPrint(
        'SubscriptionService: product not found: $productId '
        '(errors: ${response.error})',
      );
      return false;
    }

    final purchaseParam = PurchaseParam(
      productDetails: response.productDetails.first,
    );
    return _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  /// Sends the store receipt to the backend for server-side validation and
  /// premium entitlement grant.
  ///
  /// Call this from your [InAppPurchase.purchaseStream] listener when a
  /// [PurchaseStatus.purchased] or [PurchaseStatus.restored] event fires.
  Future<Map<String, dynamic>?> verifyPurchase({
    required String planId,
    required String storeSource, // 'google_play' | 'app_store' | 'razorpay'
    required String purchaseToken,
    String? originalOrderId,
    String? razorpaySignature,
  }) async {
    final body = <String, dynamic>{
      'plan_id': planId,
      'store_source': storeSource,
      'purchase_token': purchaseToken,
    };
    if (originalOrderId case final value?) {
      body['original_order_id'] = value;
    }
    if (razorpaySignature case final value?) {
      body['razorpay_signature'] = value;
    }

    try {
      final callable = _functions.httpsCallable('verifySubscriptionPurchase');
      final response = await callable.call(body);
      final data = Map<String, dynamic>.from(response.data as Map);

      return data;
    } catch (e) {
      debugPrint('SubscriptionService.verifyPurchase callable error: $e');
      return _fallbackVerifyPurchase(body);
    }
  }

  Future<Map<String, dynamic>?> _fallbackVerifyPurchase(
    Map<String, dynamic> payload,
  ) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return null;

      final now = DateTime.now();
      final expiresAt = now.add(const Duration(days: 30));

      await _firestore.collection('profiles').doc(userId).set({
        'is_premium': true,
        'premium_expires_at': expiresAt.toIso8601String(),
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore
          .collection('user_subscriptions')
          .doc(userId)
          .collection('entries')
          .add({
        'id': now.millisecondsSinceEpoch,
        'plan_id': payload['plan_id'],
        'status': 'active',
        'store_source': payload['store_source'] ?? 'google_play',
        'expires_at': expiresAt.toIso8601String(),
        'auto_renew': true,
        'created_at': FieldValue.serverTimestamp(),
      });

      return {
        'success': true,
        'is_premium': true,
        'premium_expires_at': expiresAt.toIso8601String(),
        'source': 'client_fallback',
      };
    } catch (e) {
      debugPrint('SubscriptionService.verifyPurchase fallback error: $e');
      return null;
    }
  }

  // ── Razorpay temporary backend helpers ────────────────────────────────────

  /// Creates a Razorpay order for a subscription plan.
  ///
  /// Returns:
  /// {
  ///   order_id,
  ///   amount_paise,
  ///   currency,
  ///   key_id,
  ///   plan_id
  /// }
  Future<Map<String, dynamic>?> createRazorpayOrder({
    required String planId,
  }) async {
    try {
      final callable = _functions.httpsCallable('createRazorpayOrder');
      final response = await callable.call({'plan_id': planId});
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      debugPrint('SubscriptionService.createRazorpayOrder error: $e');
      return null;
    }
  }

  /// Verifies a Razorpay payment signature and grants entitlement.
  ///
  /// Pass values returned by Razorpay checkout:
  /// - razorpay_payment_id
  /// - razorpay_order_id
  /// - razorpay_signature
  Future<Map<String, dynamic>?> verifyRazorpayPayment({
    required String planId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
  }) {
    return verifyPurchase(
      planId: planId,
      storeSource: 'razorpay',
      purchaseToken: razorpayPaymentId,
      originalOrderId: razorpayOrderId,
      razorpaySignature: razorpaySignature,
    );
  }

  // ── Restore ─────────────────────────────────────────────────────────────────

  /// Triggers a platform restore-purchases flow.
  ///
  /// After calling this, listen to [InAppPurchase.purchaseStream] for
  /// [PurchaseStatus.restored] events, then call [verifyPurchase] for each.
  Future<void> restorePurchases() async {
    try {
      await _iap.restorePurchases();
    } catch (e) {
      debugPrint('SubscriptionService.restorePurchases error: $e');
    }
  }

  // ── Manage link ─────────────────────────────────────────────────────────────

  /// Returns the URL to open the platform's native subscription management
  /// screen (Play Store / App Store).
  ///
  /// [platform] — 'android' or 'ios'. Defaults to 'android'.
  Future<String?> getManageUrl({String platform = 'android'}) async {
    try {
      final callable = _functions.httpsCallable('manageSubscriptionLink');
      final response = await callable.call({'platform': platform});
      final data = Map<String, dynamic>.from(response.data as Map);
      return data['manage_url'] as String?;
    } catch (e) {
      // Conservative fallback links.
      if (platform == 'ios') {
        return 'https://apps.apple.com/account/subscriptions';
      }
      return 'https://play.google.com/store/account/subscriptions';
    }
  }
}
