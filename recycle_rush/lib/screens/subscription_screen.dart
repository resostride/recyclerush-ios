import 'dart:io';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../design/eco_colors.dart';
import '../models/subscription_plan.dart';
import '../models/subscription_status.dart';
import '../services/auth_service.dart';
import '../services/subscription_service.dart';
import 'first_launch_login_screen.dart';
import '../widgets/neon_button.dart';

/// Shared subscription management screen.
///
/// Navigated to from:
///  - ShopScreen  → "Go Premium" / "Manage Subscription" banner
///  - SettingsScreen → "Subscription" section
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  SubscriptionStatus _status = SubscriptionStatus.loading();
  bool _actionInProgress = false;
  bool _authVerified = false;
  late final Razorpay _razorpay;
  String? _pendingPlanId;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onRazorpayPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onRazorpayPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onRazorpayExternalWallet);
    WidgetsBinding.instance.addPostFrameCallback((_) => _verifyAuthAndLoad());
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    setState(() => _status = SubscriptionStatus.loading());
    final result = await SubscriptionService.instance.getStatus();
    if (mounted) setState(() => _status = result);
  }

  Future<void> _verifyAuthAndLoad() async {
    if (!mounted) return;

    if (!AuthService.instance.isAuthenticated) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const FirstLaunchLoginScreen(),
        ),
        (route) => false,
      );
      return;
    }

    _authVerified = true;
    await _loadStatus();
  }

  Future<void> _startPurchase(SubscriptionPlan plan) async {
    if (_actionInProgress) return;
    setState(() => _actionInProgress = true);

    final order = await SubscriptionService.instance.createRazorpayOrder(
      planId: plan.id,
    );

    if (order == null) {
      if (mounted) {
        _showMessage('Could not create payment order. Please try again.', isError: true);
        setState(() => _actionInProgress = false);
      }
      return;
    }

    final orderId = order['order_id'] as String?;
    final keyId = order['key_id'] as String?;
    final amountPaise = order['amount_paise'];
    final amount = amountPaise is num ? amountPaise.toInt() : null;
    final currency = (order['currency'] as String?) ?? 'INR';

    if (orderId == null || keyId == null || amount == null) {
      if (mounted) {
        _showMessage('Payment configuration is incomplete.', isError: true);
        setState(() => _actionInProgress = false);
      }
      return;
    }

    _pendingPlanId = plan.id;
    try {
      _razorpay.open({
        'key': keyId,
        'amount': amount,
        'currency': currency,
        'name': 'Recycle Rush',
        'description': plan.name,
        'order_id': orderId,
        'retry': {'enabled': true, 'max_count': 2},
        'send_sms_hash': true,
      });
    } catch (e) {
      if (mounted) {
        _showMessage('Could not open Razorpay checkout: $e', isError: true);
        setState(() => _actionInProgress = false);
      }
    }
  }

  Future<void> _restorePurchases() async {
    if (_actionInProgress) return;
    setState(() => _actionInProgress = true);

    // Razorpay subscriptions are verified server-side; this action simply
    // refreshes profile/subscription status from backend.
    await _loadStatus();

    if (mounted) {
      setState(() => _actionInProgress = false);
      _showMessage('Subscription status refreshed.');
    }
  }

  Future<void> _onRazorpayPaymentSuccess(PaymentSuccessResponse response) async {
    final planId = _pendingPlanId;
    final paymentId = response.paymentId;
    final orderId = response.orderId;
    final signature = response.signature;

    if (planId == null || paymentId == null || orderId == null || signature == null) {
      if (mounted) {
        _showMessage('Payment succeeded but verification data is incomplete.', isError: true);
        setState(() => _actionInProgress = false);
      }
      return;
    }

    final result = await SubscriptionService.instance.verifyRazorpayPayment(
      planId: planId,
      razorpayPaymentId: paymentId,
      razorpayOrderId: orderId,
      razorpaySignature: signature,
    );

    if (result?['success'] == true) {
      await _loadStatus();
      if (mounted) {
        _showMessage('Premium activated successfully.');
      }
    } else {
      if (mounted) {
        _showMessage('Payment verification failed. Please contact support.', isError: true);
      }
    }

    _pendingPlanId = null;
    if (mounted) {
      setState(() => _actionInProgress = false);
    }
  }

  void _onRazorpayPaymentError(PaymentFailureResponse response) {
    _pendingPlanId = null;
    if (!mounted) return;

    setState(() => _actionInProgress = false);
    final reason = response.message?.trim();
    _showMessage(
      reason == null || reason.isEmpty
          ? 'Payment cancelled or failed. Please try again.'
          : 'Payment failed: $reason',
      isError: true,
    );
  }

  void _onRazorpayExternalWallet(ExternalWalletResponse response) {
    if (!mounted) return;
    _showMessage('Continue payment in ${response.walletName ?? 'external wallet'}.');
  }

  Future<void> _openManageUrl() async {
    final platform = Platform.isIOS ? 'ios' : 'android';
    final url = await SubscriptionService.instance.getManageUrl(platform: platform);
    if (url == null) {
      if (mounted) _showMessage('Could not retrieve management link.', isError: true);
      return;
    }
    // Open the URL using url_launcher or the platform's native handler.
    // For now this is a no-op placeholder until url_launcher is added.
    // TODO: replace with url_launcher: await launchUrl(Uri.parse(url));
    debugPrint('[SubscriptionScreen] manage url: $url');
    if (mounted) {
      _showMessage('Opening subscription management…');
    }
  }

  void _showMessage(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? EC.heartRed : EC.cardBg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EC.menuBg,
      appBar: AppBar(
        backgroundColor: EC.forestGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'PREMIUM',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (!_authVerified) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(EC.leafGreen),
        ),
      );
    }

    if (_status.state == SubscriptionState.loading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(EC.leafGreen),
        ),
      );
    }

    if (_status.state == SubscriptionState.error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: EC.textLight, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Could not load subscription info.',
              style: TextStyle(color: EC.textMed),
            ),
            const SizedBox(height: 16),
            NeonButton(
              text: 'RETRY',
              icon: Icons.refresh,
              color: EC.leafGreen,
              width: 160,
              height: 44,
              fontSize: 14,
              onPressed: _loadStatus,
            ),
          ],
        ),
      );
    }

    if (_status.isPremium) {
      return _buildActiveView();
    }

    return _buildUpgradeView();
  }

  // ── Active premium view ────────────────────────────────────────────────────

  Widget _buildActiveView() {
    final sub = _status.activeSubscription;
    final expiresAt = _status.premiumExpiresAt;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Premium badge
          _PremiumBadge(expiresAt: expiresAt, sub: sub),
          const SizedBox(height: 24),

          // Benefits reminder
          _SectionCard(
            icon: '✨',
            title: 'Your Premium Benefits',
            child: _buildBenefitsList(),
          ),
          const SizedBox(height: 20),

          // Manage subscription
          _SectionCard(
            icon: '⚙️',
            title: 'Manage Subscription',
            child: Column(
              children: [
                _ActionTile(
                  icon: Icons.open_in_new,
                  label: 'Open Store Subscription Settings',
                  subtitle: 'Cancel, pause or change plan',
                  onTap: _openManageUrl,
                ),
                const Divider(height: 1, color: Color(0xFFE0E0E0)),
                _ActionTile(
                  icon: Icons.restore,
                  label: 'Refresh Subscription Status',
                  subtitle: 'Pull latest entitlement from backend',
                  onTap: _actionInProgress ? null : _restorePurchases,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── Upgrade / paywall view ─────────────────────────────────────────────────

  Widget _buildUpgradeView() {
    final monthly = _status.monthlyPlan;
    final yearly = _status.yearlyPlan;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero banner
          _HeroBanner(),
          const SizedBox(height: 24),

          // Benefits
          _SectionCard(
            icon: '🌿',
            title: 'What you get with Premium',
            child: _buildBenefitsList(),
          ),
          const SizedBox(height: 24),

          // Plan cards
          if (yearly != null) ...[
            _PlanCard(
              plan: yearly,
              monthlyPlan: monthly,
              isHighlighted: true,
              onTap: _actionInProgress ? null : () => _startPurchase(yearly),
            ),
            const SizedBox(height: 12),
          ],
          if (monthly != null) ...[
            _PlanCard(
              plan: monthly,
              monthlyPlan: null,
              isHighlighted: false,
              onTap: _actionInProgress ? null : () => _startPurchase(monthly),
            ),
            const SizedBox(height: 20),
          ],

          // Restore
          Center(
            child: TextButton.icon(
              onPressed: _actionInProgress ? null : _restorePurchases,
              icon: const Icon(Icons.restore, size: 18, color: EC.textLight),
              label: const Text(
                'Refresh subscription status',
                style: TextStyle(color: EC.textLight, fontSize: 13),
              ),
            ),
          ),

          // Legal note
          const SizedBox(height: 8),
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Subscriptions auto-renew unless cancelled at least 24 hours before the '
                'renewal date. Manage or cancel anytime in your store account settings.',
                textAlign: TextAlign.center,
                style: TextStyle(color: EC.textLight, fontSize: 11, height: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildBenefitsList() {
    const benefits = [
      ('🚫', 'Ad-free gameplay', 'No interruptions, ever'),
      ('⭐', 'Premium badge', 'Exclusive profile indicator'),
      ('♻️', 'Support green gaming', 'Help us keep the game alive'),
    ];
    return Column(
      children: benefits.map((b) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(b.$1, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.$2,
                      style: const TextStyle(
                        color: EC.textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      b.$3,
                      style: const TextStyle(color: EC.textMed, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ── Private sub-widgets ───────────────────────────────────────────────────────

class _PremiumBadge extends StatelessWidget {
  final DateTime? expiresAt;
  final ActiveSubscription? sub;

  const _PremiumBadge({this.expiresAt, this.sub});

  @override
  Widget build(BuildContext context) {
    final expiryText = expiresAt != null
        ? 'Active until ${_formatDate(expiresAt!)}'
        : 'Active';
    final renewText = sub?.autoRenew == true ? 'Auto-renews' : 'Cancelled (access until expiry)';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [EC.forestGreen, EC.leafGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: EC.forestGreen.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text('⭐', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PREMIUM ACTIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  expiryText,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  renewText,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
}

class _HeroBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [EC.splashTop, EC.splashMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text('🌿', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text(
            'Go Premium',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Play without limits. Support sustainable gaming.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String icon;
  final String title;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EC.leafGreen.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: EC.leafGreen.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: EC.forestGreen,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: EC.leafGreen, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: EC.textDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: EC.textMed, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: EC.textLight),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final SubscriptionPlan? monthlyPlan;
  final bool isHighlighted;
  final VoidCallback? onTap;

  const _PlanCard({
    required this.plan,
    required this.monthlyPlan,
    required this.isHighlighted,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final savings = plan.savingsLabel(monthlyPlan);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isHighlighted
              ? EC.forestGreen.withValues(alpha: 0.06)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isHighlighted ? EC.forestGreen : EC.sandBeige,
            width: isHighlighted ? 2 : 1,
          ),
          boxShadow: isHighlighted
              ? [
                  BoxShadow(
                    color: EC.forestGreen.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        plan.duration == 'yearly' ? 'Yearly' : 'Monthly',
                        style: TextStyle(
                          color: isHighlighted ? EC.forestGreen : EC.textDark,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      if (isHighlighted) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: EC.sunYellow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'BEST VALUE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: EC.textDark,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (plan.hasTrial)
                    Text(
                      plan.trialLabel,
                      style:
                          const TextStyle(color: EC.leafGreen, fontSize: 12),
                    ),
                  if (savings != null)
                    Text(
                      savings,
                      style:
                          const TextStyle(color: EC.leafGreen, fontSize: 12),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  plan.priceLabel,
                  style: TextStyle(
                    color: isHighlighted ? EC.forestGreen : EC.textDark,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                  ),
                ),
                Text(
                  plan.periodLabel,
                  style:
                      const TextStyle(color: EC.textMed, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
