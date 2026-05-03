import 'package:flutter/material.dart';
import '../design/eco_colors.dart';
import '../models/shop_item.dart';
import '../services/auth_service.dart';
import '../services/coin_service.dart';
import '../services/session_service.dart';
import '../game/recycle_rush_game.dart';
import 'game_screen.dart';

/// Shown before each game — lets the player choose a power-up from
/// their inventory or buy one on the spot, then launches GameScreen.
class PowerUpSelectionScreen extends StatefulWidget {
  final GameMode mode;
  final double timedDurationSeconds;

  const PowerUpSelectionScreen({
    super.key,
    required this.mode,
    this.timedDurationSeconds = RecycleRushGame.defaultTimedDurationSeconds,
  });

  @override
  State<PowerUpSelectionScreen> createState() =>
      _PowerUpSelectionScreenState();
}

class _PowerUpSelectionScreenState extends State<PowerUpSelectionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<ShopItem> _shopItems = [];
  List<Map<String, dynamic>> _inventory = [];
  int _balance = 0;
  bool _isLoading = true;
  int? _selectedItemId;
  int? _purchasingItemId; // Tracks which item is being purchased to prevent double-clicks

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        CoinService.instance.getShopItems(),
        CoinService.instance.getInventory(),
        CoinService.instance.getBalance(),
      ]);
      if (!mounted) return;
      setState(() {
        _shopItems = (results[0] as List<Map<String, dynamic>>)
            .map((j) => ShopItem.fromJson(j))
            .toList();
        _inventory = results[1] as List<Map<String, dynamic>>;
        _balance = results[2] as int;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _buyItem(ShopItem item) async {
    // Prevent double-clicks while a purchase is in flight
    if (_purchasingItemId != null) return;

    if (!AuthService.instance.isAuthenticated) {
      _showMessage('Sign in to purchase power-ups', isError: true);
      return;
    }
    if (_balance < item.price) {
      _showMessage(
          'Need ${item.price - _balance} more VRcoins to buy this',
          isError: true);
      return;
    }

    // Confirmation dialog (consistent with ShopScreen)
    final confirm = await _showPurchaseConfirmation(item);
    if (confirm != true || !mounted) return;

    setState(() => _purchasingItemId = item.id);

    try {
      final result = await CoinService.instance.purchaseItem(item.id);
      if (!mounted) return;

      if (result != null && result['success'] == true) {
        setState(() {
          _balance = result['new_balance'] as int? ?? _balance;
          _purchasingItemId = null;
        });
        _showMessage('Purchased ${item.name}!');
        await _loadData();
        if (!mounted) return;
        _tabController.animateTo(0);
      } else {
        setState(() => _purchasingItemId = null);
        _showMessage('Purchase failed. Try again.', isError: true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _purchasingItemId = null);
      _showMessage('Purchase failed. Try again.', isError: true);
    }
  }

  Future<bool?> _showPurchaseConfirmation(ShopItem item) {
    return showDialog<bool>(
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
          'This will cost ${item.price} VRcoins.\nBalance after: ${_balance - item.price} 🪙',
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
                style: TextStyle(color: EC.forestGreen, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showMessage(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? EC.heartRed : EC.leafGreen,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  ShopItem? _shopItemForId(int itemId) {
    try {
      return _shopItems.firstWhere((s) => s.id == itemId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _navigateToGame() async {
    // Guard: user must be authenticated to track plays
    if (!AuthService.instance.isAuthenticated) {
      _showMessage('Sign in to play', isError: true);
      return;
    }

    // Guard: check if player can play now (session not on cooldown, has plays remaining)
    final canPlay = await SessionService.instance.canPlayNow();
    if (!canPlay) {
      _showMessage('Session on cooldown. Try again later.', isError: true);
      return;
    }

    if (!mounted) return;

    final selectedItem =
        _selectedItemId != null ? _shopItemForId(_selectedItemId!) : null;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (ctx, a, b) => GameScreen(
        mode: widget.mode,
        timedDurationSeconds: widget.timedDurationSeconds,
        selectedPowerUpId: _selectedItemId?.toString(),
        selectedPowerUpEffectType: selectedItem?.effectType,
      ),
      transitionDuration: const Duration(milliseconds: 400),
      transitionsBuilder: (ctx, a, b, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EC.menuBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            TabBar(
              controller: _tabController,
              labelColor: EC.forestGreen,
              unselectedLabelColor: EC.textLight,
              indicatorColor: EC.leafGreen,
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 1),
              tabs: const [
                Tab(text: 'MY INVENTORY'),
                Tab(text: 'BUY'),
              ],
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(EC.leafGreen),
                      ),
                    )
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildInventoryTab(),
                        _buildShopTab(),
                      ],
                    ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: EC.cardBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back, color: EC.textDark, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'POWER-UP',
                  style: TextStyle(
                    color: EC.forestGreen,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                Text(
                  'Choose one before you play',
                  style: TextStyle(color: EC.textMed, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: EC.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: EC.coinGold.withValues(alpha: 0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🪙', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 4),
                Text(
                  '$_balance',
                  style: const TextStyle(
                    color: EC.earthBrown,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryTab() {
    final owned = _inventory
        .where(
            (inv) => ((inv['quantity'] as num?)?.toInt() ?? 0) > 0)
        .toList();

    if (owned.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎒', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 16),
              const Text(
                'No power-ups yet',
                style: TextStyle(
                    color: EC.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Buy power-ups from the BUY tab to use them in game.',
                textAlign: TextAlign.center,
                style: TextStyle(color: EC.textMed, fontSize: 13),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: () => _tabController.animateTo(1),
                child: const Text('Browse Power-Ups →',
                    style: TextStyle(
                        color: EC.leafGreen, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: owned.length,
      itemBuilder: (context, index) {
        final inv = owned[index];
        final itemId = (inv['item_id'] as num?)?.toInt() ?? 0;
        final quantity = (inv['quantity'] as num?)?.toInt() ?? 0;
        final isSelected = _selectedItemId == itemId;

        return _InventoryCard(
          itemId: itemId,
          shopItem: _shopItemForId(itemId),
          quantity: quantity,
          isSelected: isSelected,
          onSelect: () =>
              setState(() => _selectedItemId = isSelected ? null : itemId),
        );
      },
    );
  }

  Widget _buildShopTab() {
    if (!AuthService.instance.isAuthenticated) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, color: EC.textLight, size: 64),
              const SizedBox(height: 16),
              const Text(
                'Sign in to purchase power-ups',
                style: TextStyle(
                    color: EC.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Earn VRcoins by playing games and use them to unlock helpful power-ups.',
                style: TextStyle(color: EC.textMed, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  // Going back to main menu where the user can sign in
                  Navigator.of(context).pop();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [EC.leafGreen, EC.forestGreen]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: EC.forestGreen.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.login, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'GO TO SIGN IN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_shopItems.isEmpty) {
      return const Center(
        child: Text('No power-ups available.',
            style: TextStyle(color: EC.textMed)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _shopItems.length,
      itemBuilder: (context, index) {
        final item = _shopItems[index];
        final isPurchasing = _purchasingItemId == item.id;
        return _ShopBuyCard(
          item: item,
          canAfford: _balance >= item.price,
          isPurchasing: isPurchasing,
          coinsNeeded: item.price - _balance,
          onBuy: () => _buyItem(item),
        );
      },
    );
  }

  Widget _buildBottomBar() {
    final selectedName =
        _selectedItemId != null ? _shopItemForId(_selectedItemId!)?.name : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: EC.cardBg,
        border: Border(
            top: BorderSide(color: EC.grassLight.withValues(alpha: 0.3))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  selectedName != null
                      ? '$selectedName selected'
                      : 'No power-up selected',
                  style: TextStyle(
                    color: selectedName != null ? EC.forestGreen : EC.textLight,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  selectedName != null
                      ? 'Tap again to deselect'
                      : 'Play without a boost',
                  style: const TextStyle(color: EC.textLight, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => _navigateToGame(),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [EC.leafGreen, EC.forestGreen]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: EC.forestGreen.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Text(
                'PLAY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Inventory card ─────────────────────────────────────────────────────────────

class _InventoryCard extends StatelessWidget {
  final int itemId;
  final ShopItem? shopItem;
  final int quantity;
  final bool isSelected;
  final VoidCallback onSelect;

  const _InventoryCard({
    required this.itemId,
    required this.shopItem,
    required this.quantity,
    required this.isSelected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final icon = shopItem?.displayIcon ?? '🎁';
    final name = shopItem?.name ?? 'Power-up #$itemId';
    final desc = shopItem?.description ?? '';

    return GestureDetector(
      onTap: onSelect,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? EC.leafGreen.withValues(alpha: 0.1) : EC.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? EC.leafGreen
                : EC.grassLight.withValues(alpha: 0.4),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                      color: EC.leafGreen.withValues(alpha: 0.15),
                      blurRadius: 12)
                ]
              : null,
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          color: EC.textDark,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(desc,
                        style:
                            const TextStyle(color: EC.textMed, fontSize: 12)),
                  ],
                  const SizedBox(height: 4),
                  Text('x$quantity available',
                      style: const TextStyle(
                          color: EC.leafGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? EC.leafGreen : EC.menuBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? EC.leafGreen
                      : EC.grassLight.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                isSelected ? 'SELECTED' : 'SELECT',
                style: TextStyle(
                  color: isSelected ? Colors.white : EC.textMed,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shop buy card ──────────────────────────────────────────────────────────────

class _ShopBuyCard extends StatelessWidget {
  final ShopItem item;
  final bool canAfford;
  final bool isPurchasing;
  final int coinsNeeded;
  final VoidCallback onBuy;

  const _ShopBuyCard({
    required this.item,
    required this.canAfford,
    required this.isPurchasing,
    required this.coinsNeeded,
    required this.onBuy,
  });

  Color get _accent {
    switch (item.effectType) {
      case 'extra_life':
        return EC.heartRed;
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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EC.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: canAfford ? _accent.withValues(alpha: 0.4) : EC.sandBeige,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
                child: Text(item.displayIcon,
                    style: const TextStyle(fontSize: 26))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: TextStyle(
                        color: canAfford ? EC.textDark : EC.textLight,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 3),
                Text(item.description,
                    style: TextStyle(
                        color: canAfford ? EC.textMed : EC.textLight,
                        fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: (canAfford && !isPurchasing) ? onBuy : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isPurchasing
                    ? _accent.withValues(alpha: 0.25)
                    : canAfford
                        ? _accent.withValues(alpha: 0.12)
                        : EC.sandBeige.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: canAfford
                      ? _accent.withValues(alpha: 0.5)
                      : EC.sandBeige,
                ),
              ),
              child: isPurchasing
                  ? const SizedBox(
                      width: 32,
                      height: 32,
                      child: Padding(
                        padding: EdgeInsets.all(4),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(EC.forestGreen),
                        ),
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🪙', style: TextStyle(fontSize: 12)),
                            const SizedBox(width: 3),
                            Text('${item.price}',
                                style: TextStyle(
                                    color: canAfford ? _accent : EC.textLight,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          canAfford
                              ? 'BUY'
                              : 'NEED $coinsNeeded MORE',
                          style: TextStyle(
                              color: canAfford ? _accent : EC.textLight,
                              fontSize: 9,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
