import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/api_client.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_localizations.dart';
import '../../models/product.dart';
import '../../repositories/api_repository.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/product_card.dart';

/// Full product page: gallery, price, availability, favourite and cart actions.
class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    super.key,
    required this.slug,
    this.productId,
  });

  final String slug;
  final int? productId;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  ProductDetail? _detail;
  bool _loading = true;
  bool _addingToCart = false;
  bool _togglingFavorite = false;
  String? _error;
  int _quantity = 1;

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
      final detail = await AppScope.of(context, listen: false)
          .repository
          .productDetail(widget.slug);

      if (!mounted) return;
      setState(() {
        _detail = detail;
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

  Future<void> _toggleFavorite() async {
    final product = _detail?.product;
    if (product == null || _togglingFavorite) return;

    setState(() => _togglingFavorite = true);

    final app = AppScope.of(context, listen: false);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      if (product.isFavorite) {
        await app.repository.removeFavorite(product.id);
      } else {
        await app.repository.addFavorite(product.id);
      }

      if (!mounted) return;

      setState(() {
        _detail = ProductDetail(
          product: product.copyWith(isFavorite: !product.isFavorite),
          related: _detail!.related,
        );
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _detail!.product.isFavorite ? l10n.addedToFavorites : l10n.removedFromFavorites,
          ),
        ),
      );

      // The profile counter follows the heart instantly; the server remains the
      // source of truth on the next refresh.
      app.adjustCounters(favoritesDelta: _detail!.product.isFavorite ? 1 : -1);
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _togglingFavorite = false);
    }
  }

  Future<void> _addToCart() async {
    final product = _detail?.product;
    if (product == null || _addingToCart) return;

    setState(() => _addingToCart = true);

    final app = AppScope.of(context, listen: false);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await app.repository.addToCart(productId: product.id, quantity: _quantity);

      if (!mounted) return;

      messenger.showSnackBar(SnackBar(content: Text(l10n.addedToCart)));
      app.adjustCounters(cartDelta: _quantity);
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.productDetails),
        actions: [
          if (_detail != null)
            IconButton(
              tooltip: _detail!.product.isFavorite
                  ? l10n.removeFromFavorites
                  : l10n.addToFavorites,
              onPressed: _togglingFavorite ? null : _toggleFavorite,
              icon: Icon(
                _detail!.product.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: _detail!.product.isFavorite ? AppColors.danger : null,
              ),
            ),
        ],
      ),
      body: SafeArea(child: _buildBody(l10n)),
      bottomNavigationBar: _detail == null ? null : _buildBottomBar(l10n),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: 280, radius: 24),
            SizedBox(height: 22),
            SkeletonBox(height: 26, width: 220),
            SizedBox(height: 12),
            SkeletonBox(height: 16, width: 140),
            SizedBox(height: 22),
            SkeletonBox(height: 90, radius: 16),
          ],
        ),
      );
    }

    if (_error != null || _detail == null) {
      return ErrorState(
        message: _error ?? l10n.somethingWentWrong,
        onRetry: _load,
      );
    }

    final product = _detail!.product;
    final isArabic = l10n.isArabic;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 300,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(26),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.network(
              product.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Center(
                child: Icon(Icons.broken_image_outlined, color: AppColors.textSecondary, size: 42),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (product.category != null)
                      Chip(
                        label: Text(product.category!.label(isArabic)),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: product.category!.tint.withValues(alpha: 0.12),
                        labelStyle: TextStyle(
                          color: product.category!.tint,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    const Spacer(),
                    const Icon(Icons.star_rounded, color: AppColors.accent, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      product.rating.toStringAsFixed(1),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${product.reviewsCount} ${l10n.reviews}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  product.label(isArabic),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 23,
                        height: 1.35,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      product.formattedPrice,
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                      ),
                    ),
                    if (product.formattedOldPrice != null) ...[
                      const SizedBox(width: 10),
                      Text(
                        product.formattedOldPrice!,
                        style: const TextStyle(
                          fontSize: 14,
                          decoration: TextDecoration.lineThrough,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: product.inStock ? AppColors.successSoft : AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        product.inStock
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        size: 19,
                        color: product.inStock ? AppColors.success : AppColors.danger,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          product.inStock
                              ? '${l10n.inStock} — ${product.stock} ${l10n.unitsLeft}'
                              : l10n.outOfStock,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: product.inStock ? AppColors.success : AppColors.danger,
                          ),
                        ),
                      ),
                      Text(
                        '${product.soldCount} ${l10n.sold}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(l10n.description, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  product.details(isArabic),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.8),
                ),
                if (product.inStock) ...[
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Text(
                        l10n.items,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      const Spacer(),
                      _QuantityStepper(
                        value: _quantity,
                        max: product.stock < AppConstants.maxCartQuantity
                            ? product.stock
                            : AppConstants.maxCartQuantity,
                        onChanged: (value) => setState(() => _quantity = value),
                      ),
                    ],
                  ),
                ],
                if (_detail!.related.isNotEmpty) ...[
                  const SizedBox(height: 30),
                  Text(l10n.relatedProducts, style: Theme.of(context).textTheme.titleMedium),
                ],
              ],
            ),
          ),
          if (_detail!.related.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ProductRail(products: _detail!.related),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(AppLocalizations l10n) {
    final product = _detail?.product;
    if (product == null) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        border: Border(top: BorderSide(color: Theme.of(context).dividerTheme.color!)),
      ),
      child: Row(
        children: [
          OutlinedButton(
            onPressed: _togglingFavorite ? null : _toggleFavorite,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(58, 54),
              padding: EdgeInsets.zero,
              side: BorderSide(
                color: product.isFavorite ? AppColors.danger : AppColors.primary,
              ),
            ),
            child: Icon(
              product.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: product.isFavorite ? AppColors.danger : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: (!product.inStock || _addingToCart) ? null : _addToCart,
              icon: _addingToCart
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  : const Icon(Icons.shopping_cart_rounded, size: 20),
              label: Text(product.inStock ? l10n.addToCart : l10n.outOfStock),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
          Text(
            '$value',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          IconButton(
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}