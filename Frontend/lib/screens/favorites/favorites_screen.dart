import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/state/app_state.dart';
import '../../core/utils/app_localizations.dart';
import '../../models/product.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/product_card.dart';
import '../products/products_screen.dart';

/// Saved products for the signed-in student (persisted in MySQL, per user).
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Product> _products = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final products = await AppScope.of(context, listen: false).repository.favorites();
      if (!mounted) return;
      setState(() {
        _products = products;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  /// Removed favourites leave the list immediately and the counter follows.
  void _onFavoriteChanged(Product updated) {
    final removed = _products.any((item) => item.id == updated.id);

    setState(() => _products = _products.where((item) => item.id != updated.id).toList());

    if (removed) {
      AppScope.of(context, listen: false).adjustCounters(favoritesDelta: -1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.favorites),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(l10n)),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_loading) {
      return GridView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: 4,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.62,
        ),
        itemBuilder: (_, __) => const SkeletonBox(height: 240, radius: 20),
      );
    }

    if (_error != null) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    if (_products.isEmpty) {
      return EmptyState(
        icon: Icons.favorite_border_rounded,
        title: l10n.favoritesEmpty,
        subtitle: l10n.favoritesEmptyHint,
        actionLabel: l10n.browseProducts,
        onAction: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ProductsScreen()),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(
              children: [
                Text(
                  '${_products.length} ${l10n.items}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProductsScreen()),
                  ),
                  child: Text(l10n.browseProducts),
                ),
              ],
            ),
          ),
          Expanded(
            child: ProductGrid(
              products: _products,
              onProductChanged: _onFavoriteChanged,
            ),
          ),
        ],
      ),
    );
  }
}