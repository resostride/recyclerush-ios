import 'dart:async';

import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'subscription_service.dart';

/// Ad placement identifiers used throughout the app.
///
/// These are stub constants — no live SDK is wired up yet.
/// Swap the placeholder strings with real unit IDs from your ad network
/// (Google AdMob, Unity Ads, etc.) when activating ads.
class AdPlacement {
  AdPlacement._();

  /// Banner shown at the bottom of the main menu.
  static const String mainMenuBanner = 'placeholder/main_menu_banner';

  /// Banner shown near the top of the shop.
  static const String shopTopBanner = 'placeholder/shop_top_banner';

  /// Banner shown on game over flow.
  static const String gameOverBanner = 'placeholder/game_over_banner';

  /// Banner shown on results screen.
  static const String resultsBanner = 'placeholder/results_banner';

  /// Interstitial shown after the results screen dismissal.
  static const String postGameInterstitial = 'placeholder/post_game_interstitial';

  /// Rewarded ad offered to the user in exchange for bonus VRcoins or a revive.
  static const String rewardedRevive = 'placeholder/rewarded_revive';

  /// Rewarded ad offered for bonus coins on the results screen.
  static const String rewardedBonusCoins = 'placeholder/rewarded_bonus_coins';
}

/// Stub ad service — all methods are no-ops until a real ad SDK is integrated.
///
/// Design contract:
///   - ALL ad display methods are gated by [isPremium]. Premium users never
///     see ads. Check this before calling any show* method.
///   - Call [initialize] once at app startup (currently a no-op).
///   - Replace the body of each method with real SDK calls when activating ads.
///
/// Example integration points:
///   - [main.dart]          → call AdsService.instance.initialize()
///   - [main_menu_screen]   → call showBannerAd(AdPlacement.mainMenuBanner)
///   - [results_screen]     → call showInterstitial(AdPlacement.postGameInterstitial)
///   - [game over overlay]  → call showRewarded(AdPlacement.rewardedRevive, ...)
class AdsService {
  static AdsService? _instance;
  static AdsService get instance => _instance ??= AdsService._();
  AdsService._();

  bool _initialized = false;
  bool? _cachedIsPremium;
  DateTime? _premiumCacheAt;

  static const Duration _premiumCacheTtl = Duration(minutes: 3);

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  /// Initialize the ad SDK.
  ///
  /// TODO: Replace with real SDK init, e.g.:
  ///   await MobileAds.instance.initialize();
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    debugPrint('[AdsService] placeholder — SDK not yet integrated');
  }

  /// Resolve if current user has premium entitlement from backend profile data.
  ///
  /// Premium users must never see ads.
  Future<bool> isPremiumUser({bool forceRefresh = false}) async {
    if (!AuthService.instance.isAuthenticated) {
      _cachedIsPremium = false;
      _premiumCacheAt = DateTime.now();
      return false;
    }

    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedIsPremium != null &&
        _premiumCacheAt != null &&
        now.difference(_premiumCacheAt!) < _premiumCacheTtl) {
      return _cachedIsPremium!;
    }

    final status = await SubscriptionService.instance.getStatus();
    _cachedIsPremium = status.isPremium;
    _premiumCacheAt = now;
    return _cachedIsPremium!;
  }

  Future<bool> shouldShowAds({bool forceRefresh = false}) async {
    return !(await isPremiumUser(forceRefresh: forceRefresh));
  }

  /// Release SDK resources when the app is closing.
  void dispose() {
    // TODO: clean up ad SDK resources
    debugPrint('[AdsService] dispose placeholder');
  }

  // ── Banner ─────────────────────────────────────────────────────────────────

  /// Show a banner ad at the given placement.
  ///
  /// [isPremium] — Pass the current premium status. Ad is suppressed for
  ///               premium users.
  ///
  /// Returns a placeholder widget key that the calling widget tree can use
  /// as an anchor. In the real implementation this would return a loaded
  /// BannerAdWidget.
  Future<void> showBannerAd({
    required String placement,
    bool? isPremium,
  }) async {
    final premium = isPremium ?? await isPremiumUser(forceRefresh: true);
    if (premium) return;
    // TODO: load and attach banner ad
    debugPrint('[AdsService] showBannerAd placeholder: $placement');
  }

  /// Remove the currently displayed banner (e.g. when navigating away).
  Future<void> hideBannerAd({required String placement}) async {
    // TODO: dispose banner ad
    debugPrint('[AdsService] hideBannerAd placeholder: $placement');
  }

  // ── Interstitial ───────────────────────────────────────────────────────────

  /// Preload an interstitial so it is ready to show immediately.
  Future<void> loadInterstitial({required String placement}) async {
    // TODO: preload interstitial ad
    debugPrint('[AdsService] loadInterstitial placeholder: $placement');
  }

  /// Show an interstitial ad.
  ///
  /// [isPremium]   — Ad is suppressed for premium users.
  /// [onDismissed] — Callback invoked after the ad closes (or immediately if
  ///                 suppressed / not loaded).
  Future<void> showInterstitial({
    required String placement,
    BuildContext? context,
    bool? isPremium,
    Duration demoDuration = const Duration(seconds: 3),
    VoidCallback? onDismissed,
  }) async {
    final premium = isPremium ?? await isPremiumUser(forceRefresh: true);
    if (premium) {
      onDismissed?.call();
      return;
    }

    if (context != null && context.mounted) {
      await _showDemoFullscreenAd(
        context: context,
        title: 'Demo Interstitial Ad',
        subtitle: 'Replace with your SDK interstitial implementation.',
        duration: demoDuration,
      );
    } else {
      await Future<void>.delayed(demoDuration);
    }

    // TODO: replace with preloaded interstitial ad show flow
    debugPrint('[AdsService] showInterstitial placeholder: $placement');
    onDismissed?.call();
  }

  // ── Rewarded ───────────────────────────────────────────────────────────────

  /// Preload a rewarded ad.
  Future<void> loadRewarded({required String placement}) async {
    // TODO: preload rewarded ad
    debugPrint('[AdsService] loadRewarded placeholder: $placement');
  }

  /// Show a rewarded ad.
  ///
  /// [isPremium]    — Ad is suppressed for premium users; [onEarned] is still
  ///                  called so the reward is granted regardless.
  /// [onEarned]     — Called when the user earns the reward.
  /// [onDismissed]  — Called after the ad closes (or immediately if not shown).
  Future<void> showRewarded({
    required String placement,
    BuildContext? context,
    bool? isPremium,
    Duration demoDuration = const Duration(seconds: 5),
    required VoidCallback onEarned,
    VoidCallback? onDismissed,
  }) async {
    final premium = isPremium ?? await isPremiumUser(forceRefresh: true);
    if (premium) {
      // Premium users get the reward without watching an ad
      onEarned();
      onDismissed?.call();
      return;
    }

    if (context != null && context.mounted) {
      await _showDemoFullscreenAd(
        context: context,
        title: 'Demo Rewarded Ad',
        subtitle: 'Reward unlocks after countdown ends.',
        duration: demoDuration,
      );
    } else {
      await Future<void>.delayed(demoDuration);
    }

    // TODO: replace with rewarded ad callbacks from real SDK
    debugPrint('[AdsService] showRewarded placeholder: $placement');
    onEarned();
    onDismissed?.call();
  }

  Future<void> _showDemoFullscreenAd({
    required BuildContext context,
    required String title,
    required String subtitle,
    required Duration duration,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _DemoFullscreenAdDialog(
        title: title,
        subtitle: subtitle,
        duration: duration,
      ),
    );
  }
}

/// Lightweight in-app banner used as an ad-slot placeholder.
///
/// It auto-hides for premium users and shows a refresh countdown to mimic
/// banner refresh behavior until a real SDK widget is plugged in.
class DemoBannerAd extends StatefulWidget {
  const DemoBannerAd({
    super.key,
    required this.placement,
    this.height = 60,
    this.refreshIntervalSeconds = 30,
    this.margin = const EdgeInsets.symmetric(horizontal: 12),
  });

  final String placement;
  final double height;
  final int refreshIntervalSeconds;
  final EdgeInsets margin;

  @override
  State<DemoBannerAd> createState() => _DemoBannerAdState();
}

class _DemoBannerAdState extends State<DemoBannerAd> {
  bool _loading = true;
  bool _visible = false;
  Timer? _timer;
  int _secondsToRefresh = 0;

  @override
  void initState() {
    super.initState();
    _secondsToRefresh = widget.refreshIntervalSeconds;
    _resolveVisibility();
  }

  Future<void> _resolveVisibility() async {
    final shouldShow = await AdsService.instance.shouldShowAds(forceRefresh: true);
    if (!mounted) return;
    setState(() {
      _visible = shouldShow;
      _loading = false;
    });
    if (shouldShow) {
      _startRefreshTimer();
    }
  }

  void _startRefreshTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _secondsToRefresh--;
        if (_secondsToRefresh <= 0) {
          _secondsToRefresh = widget.refreshIntervalSeconds;
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || !_visible) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: widget.margin,
      height: widget.height,
      decoration: BoxDecoration(
        color: const Color(0xFF1A2E1A).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF81C784).withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          const Icon(Icons.ad_units_rounded, color: Color(0xFFB9F6CA), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Demo Banner Ad Slot',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${widget.placement} • refresh in ${_secondsToRefresh}s',
                  style: const TextStyle(
                    color: Color(0xFFA5D6A7),
                    fontSize: 10,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'DEMO',
            style: TextStyle(
              color: Color(0xFFB9F6CA),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
    );
  }
}

class _DemoFullscreenAdDialog extends StatefulWidget {
  const _DemoFullscreenAdDialog({
    required this.title,
    required this.subtitle,
    required this.duration,
  });

  final String title;
  final String subtitle;
  final Duration duration;

  @override
  State<_DemoFullscreenAdDialog> createState() => _DemoFullscreenAdDialogState();
}

class _DemoFullscreenAdDialogState extends State<_DemoFullscreenAdDialog> {
  Timer? _timer;
  late int _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.duration.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) {
        timer.cancel();
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.duration.inSeconds;
    final progress = total == 0 ? 1.0 : (total - _remaining) / total;

    return Dialog(
      backgroundColor: const Color(0xFF102414),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 60),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFB9F6CA), size: 40),
            const SizedBox(height: 10),
            Text(
              widget.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              widget.subtitle,
              style: const TextStyle(color: Color(0xFFA5D6A7), fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: const Color(0xFF274530),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF81C784)),
            ),
            const SizedBox(height: 10),
            Text(
              'Ad closes in ${_remaining.clamp(0, total)}s',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
