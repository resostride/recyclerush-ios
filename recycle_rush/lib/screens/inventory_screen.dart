import 'package:flutter/material.dart';
import '../design/eco_colors.dart';
import '../models/shop_item.dart';
import '../services/coin_service.dart';

/// View-only inventory screen showing all owned power-ups.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<Map<String, dynamic>> _inventory = [];
  List<ShopItem> _shopItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        CoinService.instance.getInventory(),
        CoinService.instance.getShopItems(),
      ]);
      if (!mounted) return;
      setState(() {
        _inventory = List<Map<String, dynamic>>.from(results[0] as List);
        _shopItems = ((results[1] as List).cast<Map<String, dynamic>>())
            .map((j) => ShopItem.fromJson(j))
            .toList();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  ShopItem? _shopItemForId(int itemId) {
    try {
      return _shopItems.firstWhere((s) => s.id == itemId);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EC.menuBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: EC.cardBg,
                shape: BoxShape.circle,
                border:
                    Border.all(color: EC.grassLight.withValues(alpha: 0.4)),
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
                  'INVENTORY',
                  style: TextStyle(
                    color: EC.forestGreen,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                Text(
                  'Your power-ups',
                  style: TextStyle(color: EC.textMed, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(EC.leafGreen),
        ),
      );
    }

    final owned = _inventory
        .where((inv) => ((inv['quantity'] as num?)?.toInt() ?? 0) > 0)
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
                'Empty Inventory',
                style: TextStyle(
                    color: EC.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'No power-ups owned yet. Visit the shop to get started!',
                textAlign: TextAlign.center,
                style: TextStyle(color: EC.textMed, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: EC.leafGreen,
      backgroundColor: EC.cardBg,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: owned.length,
        itemBuilder: (context, index) {
          final inv = owned[index];
          final itemId = (inv['item_id'] as num?)?.toInt() ?? 0;
          final quantity = (inv['quantity'] as num?)?.toInt() ?? 0;
          final shopItem = _shopItemForId(itemId);

          return _InventoryItemCard(
            itemId: itemId,
            shopItem: shopItem,
            quantity: quantity,
          );
        },
      ),
    );
  }
}

class _InventoryItemCard extends StatelessWidget {
  final int itemId;
  final ShopItem? shopItem;
  final int quantity;

  const _InventoryItemCard({
    required this.itemId,
    required this.shopItem,
    required this.quantity,
  });

  @override
  Widget build(BuildContext context) {
    final icon = shopItem?.displayIcon ?? '🎁';
    final name = shopItem?.name ?? 'Power-up #$itemId';
    final desc = shopItem?.description ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EC.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: EC.grassLight.withValues(alpha: 0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: EC.forestGreen.withValues(alpha: 0.08),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: EC.leafGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: EC.leafGreen.withValues(alpha: 0.3),
              ),
            ),
            child: Center(
              child: Text(icon, style: const TextStyle(fontSize: 32)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: EC.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                if (desc.isNotEmpty) ...[
                  Text(
                    desc,
                    style: const TextStyle(
                      color: EC.textMed,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: EC.leafGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'x$quantity',
                    style: const TextStyle(
                      color: EC.leafGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
