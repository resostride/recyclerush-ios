import 'package:flutter/material.dart';
import '../design/eco_colors.dart';
import '../models/shop_item.dart';
import '../models/subscription_status.dart';
import '../services/coin_service.dart';
import '../services/auth_service.dart';
import '../services/subscription_service.dart';
import '../services/ads_service.dart';
import '../widgets/neon_button.dart';
import 'first_launch_login_screen.dart';
import 'subscription_screen.dart';

/// Eco-themed shop screen for browsing and purchasing items with VRcoins.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  List<ShopItem> _items = [];
  int _balance = 0;
  bool _isLoading = true;
  String? _error;
  bool _authVerified = false;

  // ── Subscription state (additive — does not affect existing shop logic) ──
  SubscriptionStatus? _premiumStatus;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _verifyAuthAndLoad());
  }

  Future<void> _loadPremiumStatus() async {
    final status = await SubscriptionService.instance.getStatus();
    if (mounted) setState(() => _premiumStatus = status);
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
    await Future.wait([
      _loadShopData(),
      _loadPremiumStatus(),
    ]);
  }

  Future<void> _loadShopData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        CoinService.instance.getShopItems(),
        CoinService.instance.getBalance(),
      ]);

      final itemsJson = results[0] as List<Map<String, dynamic>>;
      final balance = results[1] as int;

      if (!mounted) return;
      setState(() {
        _items = itemsJson.map((j) => ShopItem.fromJson(j)).toList();
        _balance = balance;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load shop. Check your connection.';
        _isLoading = false;
      });
    }
  }

  Future<void> _purchaseItem(ShopItem item) async {
    if (!AuthService.instance.isAuthenticated) {
      _showMessage('Sign in to purchase items', isError: true);
      return;
    }
    if (_balance < item.price) {
      _showMessage(
          'Need ${item.price - _balance} more VRcoins to buy this',
          isError: true);
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: EC.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: EC.leafGreen.withValues(alpha: 0.3)),
        ),
        title: Text(
          'Purchase ${item.name}?',
          style: const TextStyle(color: EC.textDark, fontSize: 18),
        ),
        content: Text(
          'This will cost ${item.price} VRcoins.',
          style: const TextStyle(color: EC.textMed),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: EC.textLight)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Buy',
                style: TextStyle(color: EC.forestGreen)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final result = await CoinService.instance.purchaseItem(item.id);
      if (!mounted) return;
      if (result != null && result['success'] == true) {
        setState(() {
          _balance = result['new_balance'] as int? ?? _balance;
        });
        _showMessage('Purchased ${item.name}!');
      } else {
        _showMessage('Purchase failed. Try again.', isError: true);
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage('Purchase failed. Try again.', isError: true);
    }
  }

  void _showMessage(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? EC.heartRed : EC.cardBg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EC.menuBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildPremiumBanner(),
            const DemoBannerAd(
              placement: AdPlacement.shopTopBanner,
              margin: EdgeInsets.fromLTRB(16, 0, 16, 12),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  // ── Premium banner (additive — no changes to existing shop widgets) ─────────

  Widget _buildPremiumBanner() {
    final isPremium = _premiumStatus?.isPremium ?? false;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (ctx, a, b) => const SubscriptionScreen(),
          transitionDuration: const Duration(milliseconds: 400),
          transitionsBuilder: (ctx, a, b, child) =>
              FadeTransition(opacity: a, child: child),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isPremium
                ? [EC.forestGreen, EC.leafGreen]
                : [EC.splashTop, EC.splashMid],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: EC.forestGreen.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Text(
              isPremium ? '⭐' : '🌿',
              style: const TextStyle(fontSize: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPremium ? 'PREMIUM ACTIVE' : 'GO PREMIUM',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    isPremium
                        ? 'Enjoy ad-free gameplay  •  Manage subscription'
                        : 'Play ad-free  •  Support eco gaming',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: EC.cardBg,
                shape: BoxShape.circle,
                border: Border.all(color: EC.grassLight.withValues(alpha: 0.4)),
              ),
              child: const Icon(Icons.arrow_back,
                  color: EC.textDark, size: 22),
            ),
          ),
          const SizedBox(width: 16),
          // Title
          const Row(
            children: [
              Text('🌿', style: TextStyle(fontSize: 22)),
              SizedBox(width: 6),
              Text(
                'ECO SHOP',
                style: TextStyle(
                  color: EC.forestGreen,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Balance
          _ShopAnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: EC.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Color.fromRGBO(
                        255,
                        179,
                        0,
                        0.4 + _pulseController.value * 0.2),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromRGBO(
                          255, 179, 0, 0.1 * _pulseController.value),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🪙', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 6),
                    Text(
                      '$_balance',
                      style: const TextStyle(
                        color: EC.earthBrown,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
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

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(EC.leafGreen),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: EC.textLight, size: 48),
            const SizedBox(height: 12),
            Text(_error!,
                style: const TextStyle(color: EC.textMed)),
            const SizedBox(height: 16),
            NeonButton(
              text: 'RETRY',
              icon: Icons.refresh,
              color: EC.leafGreen,
              width: 160,
              height: 44,
              fontSize: 14,
              onPressed: _loadShopData,
            ),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return const Center(
        child: Text(
          'No items available yet.',
          style: TextStyle(color: EC.textMed, fontSize: 16),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadShopData,
      color: EC.leafGreen,
      backgroundColor: EC.cardBg,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        itemBuilder: (context, index) {
          return _ShopItemCard(
            item: _items[index],
            canAfford: _balance >= _items[index].price,
            onPurchase: () => _purchaseItem(_items[index]),
          );
        },
      ),
    );
  }
}

class _ShopItemCard extends StatelessWidget {
  final ShopItem item;
  final bool canAfford;
  final VoidCallback onPurchase;

  const _ShopItemCard({
    required this.item,
    required this.canAfford,
    required this.onPurchase,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EC.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: canAfford
              ? EC.leafGreen.withValues(alpha: 0.4)
              : EC.sandBeige,
        ),
        boxShadow: canAfford
            ? [
                BoxShadow(
                  color: EC.forestGreen.withValues(alpha: 0.10),
                  blurRadius: 16,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _effectColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _effectColor.withValues(alpha: 0.3),
              ),
            ),
            child: Center(
              child: Text(
                item.displayIcon,
                style: const TextStyle(fontSize: 28),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    color: canAfford ? EC.textDark : EC.textLight,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: TextStyle(
                    color: canAfford ? EC.textMed : EC.textLight,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Price + Buy
          GestureDetector(
            onTap: canAfford ? onPurchase : null,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: canAfford
                    ? _effectColor.withValues(alpha: 0.12)
                    : EC.sandBeige.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: canAfford
                      ? _effectColor.withValues(alpha: 0.5)
                      : EC.sandBeige,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🪙', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 4),
                  Text(
                    '${item.price}',
                    style: TextStyle(
                      color: canAfford ? _effectColor : EC.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color get _effectColor {
    switch (item.effectType) {
      case 'time_freeze':
        return EC.skyBlue;
      case 'magnet':
        return EC.leafGreen;
      case 'shield':
        return EC.skyBlue;
      default:
        return EC.textMed;
    }
  }
}

class _ShopAnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext, Widget?) builder;

  const _ShopAnimatedBuilder({
    required Animation<double> animation,
    required this.builder,
  }) : super(listenable: animation);

  @override
  Widget build(BuildContext context) => builder(context, null);
}
