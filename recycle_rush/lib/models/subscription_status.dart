import 'subscription_plan.dart';

/// Possible states for a user's subscription.
enum SubscriptionState {
  /// User has never subscribed.
  none,

  /// Subscription is active and not expired.
  active,

  /// Subscription was cancelled but still within the paid period.
  cancelled,

  /// Subscription has passed its expiry date.
  expired,

  /// Payment failed; user is in a grace period (still has access).
  gracePeriod,

  /// Subscription is paused.
  paused,

  /// Status is being loaded from the backend.
  loading,

  /// An error occurred while fetching status.
  error,
}

/// Represents the current subscription entitlement for the signed-in user.
class SubscriptionStatus {
  /// Whether the user currently has active premium access.
  final bool isPremium;

  /// When the current premium period ends (null if not premium).
  final DateTime? premiumExpiresAt;

  /// The currently active subscription row (null if none).
  final ActiveSubscription? activeSubscription;

  /// All available plans returned from the backend.
  final List<SubscriptionPlan> availablePlans;

  /// UI-level state derived from the data.
  final SubscriptionState state;

  const SubscriptionStatus({
    required this.isPremium,
    this.premiumExpiresAt,
    this.activeSubscription,
    this.availablePlans = const [],
    this.state = SubscriptionState.none,
  });

  /// Default state used before any backend call.
  factory SubscriptionStatus.initial() => const SubscriptionStatus(
        isPremium: false,
        state: SubscriptionState.none,
      );

  /// Loading placeholder.
  factory SubscriptionStatus.loading() => const SubscriptionStatus(
        isPremium: false,
        state: SubscriptionState.loading,
      );

  /// Error placeholder.
  factory SubscriptionStatus.error() => const SubscriptionStatus(
        isPremium: false,
        state: SubscriptionState.error,
      );

  factory SubscriptionStatus.fromJson(Map<String, dynamic> json) {
    final isPremium = json['is_premium'] as bool? ?? false;

    DateTime? expiresAt;
    final expiresStr = json['premium_expires_at'] as String?;
    if (expiresStr != null) {
      expiresAt = DateTime.tryParse(expiresStr);
    }

    ActiveSubscription? activeSub;
    final subJson = json['active_subscription'] as Map<String, dynamic>?;
    if (subJson != null) {
      activeSub = ActiveSubscription.fromJson(subJson);
    }

    final plansJson = json['plans'] as List<dynamic>? ?? [];
    final plans = plansJson
        .cast<Map<String, dynamic>>()
        .map(SubscriptionPlan.fromJson)
        .toList();

    SubscriptionState state;
    if (!isPremium) {
      state = SubscriptionState.none;
    } else if (activeSub?.status == 'grace_period') {
      state = SubscriptionState.gracePeriod;
    } else if (activeSub?.status == 'cancelled') {
      state = SubscriptionState.cancelled;
    } else if (activeSub?.status == 'paused') {
      state = SubscriptionState.paused;
    } else {
      state = SubscriptionState.active;
    }

    return SubscriptionStatus(
      isPremium: isPremium,
      premiumExpiresAt: expiresAt,
      activeSubscription: activeSub,
      availablePlans: plans,
      state: state,
    );
  }

  /// Convenience — the monthly plan from available plans, if present.
  SubscriptionPlan? get monthlyPlan => availablePlans
      .where((p) => p.duration == 'monthly')
      .cast<SubscriptionPlan?>()
      .firstOrNull;

  /// Convenience — the yearly plan from available plans, if present.
  SubscriptionPlan? get yearlyPlan => availablePlans
      .where((p) => p.duration == 'yearly')
      .cast<SubscriptionPlan?>()
      .firstOrNull;
}

/// Summarises the active subscription row returned by the backend.
class ActiveSubscription {
  final int id;
  final String planId;
  final String status;
  final String storeSource;
  final DateTime? expiresAt;
  final bool autoRenew;

  const ActiveSubscription({
    required this.id,
    required this.planId,
    required this.status,
    required this.storeSource,
    this.expiresAt,
    this.autoRenew = true,
  });

  factory ActiveSubscription.fromJson(Map<String, dynamic> json) {
    DateTime? expiresAt;
    final expiresStr = json['expires_at'] as String?;
    if (expiresStr != null) expiresAt = DateTime.tryParse(expiresStr);

    return ActiveSubscription(
      id: json['id'] as int,
      planId: json['plan_id'] as String,
      status: json['status'] as String,
      storeSource: json['store_source'] as String,
      expiresAt: expiresAt,
      autoRenew: json['auto_renew'] as bool? ?? true,
    );
  }
}
