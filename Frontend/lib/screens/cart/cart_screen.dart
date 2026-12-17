import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/api_client.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_localizations.dart';
import '../../models/cart.dart';
import '../../widgets/common_widgets.dart';
import '../products/products_screen.dart';

/// Server-backed cart for the signed-in student.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  CartSummary? _cart;
  bool _loading = true;
  String? _error;
  int? _busyProductId;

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
      final cart = await AppScope.of(context, listen: false).repository.cart();
      if (!mounted) return;
      setState(() {
        _cart = cart;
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

  /// Stock and the server-side per-line ceiling, whichever is lower.
  int _lineLimit(CartLine line) {
    final ceiling = line.product.stock < AppConstants.maxCartQuantity
        ? line.product.stock
        : AppConstants.maxCartQuantity;
    return ceiling < 1 ? 1 : ceiling;
  }

  Future<void> _changeQuantity(CartLine line, int quantity) async {
    if (quantity < 1) return;

    setState(() => _busyProductId = line.product.id);

    try {
      final cart = await AppScope.of(context, listen: false).repository.updateCartQuantity(
        productId: line.product.id,
        quantity: quantity,
      );

      if (!mounted) return;
      setState(() => _cart = cart);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busyProductId = null);
    }
  }

  Future<void> _remove(CartLine line) async {
    setState(() => _busyProductId = line.product.id);

    try {
      final cart = await AppScope.of(context, listen: false)
          .repository
          .removeFromCart(line.product.id);

      if (!mounted) return;
      setState(() => _cart = cart);

      AppScope.of(context, listen: false).refreshProfile().catchError((_) {});
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busyProductId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.cart),
        actions: [
          IconButton(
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
      return ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, __) => const SkeletonBox(height: 104, radius: 18),
      );
    }

    if (_error != null) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    final cart = _cart;

    if (cart == null || cart.isEmpty) {
      return EmptyState(
        icon: Icons.shopping_cart_outlined,
        title: l10n.cartEmpty,
        subtitle: l10n.noProductsHint,
        actionLabel: l10n.browseProducts,
        onAction: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ProductsScreen()),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              itemCount: cart.lines.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final line = cart.lines[index];
                final busy = _busyProductId == line.product.id;
                final isArabic = l10n.isArabic;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          height: 82,
                          width: 82,
                          child: Image.network(
                            line.product.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppColors.surfaceMuted,
                              child: const Icon(
                                Icons.image_not_supported_outlined,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              line.product.label(isArabic),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              line.product.formattedPrice,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                _StepButton(
                                  icon: Icons.remove_rounded,
                                  enabled: !busy && line.quantity > 1,
                                  onPressed: () => _changeQuantity(line, line.quantity - 1),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: busy
                                      ? const SizedBox(
                                          height: 16,
                                          width: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : Text(
                                          '${line.quantity}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                        ),
                                ),
                                _StepButton(
                                  icon: Icons.add_rounded,
                                  enabled: !busy && line.quantity < _lineLimit(line),
                                  onPressed: () => _changeQuantity(line, line.quantity + 1),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: l10n.remove,
                                  visualDensity: VisualDensity.compact,
                                  onPressed: busy ? null : () => _remove(line),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: AppColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.of(context).padding.bottom),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            border: Border(top: BorderSide(color: Theme.of(context).dividerTheme.color!)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    l10n.subtotal,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const Spacer(),
                  Text(
                    cart.formattedSubtotal,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 19,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.isArabic
                            ? 'الدفع غير مفعّل في هذه النسخة الأكاديمية.'
                            : 'Checkout is not enabled in this academic build.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.lock_outline_rounded, size: 18),
                label: Text(l10n.isArabic ? 'إتمام الطلب' : 'Checkout'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onPressed : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 28,
        width: 28,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? AppColors.textPrimary : AppColors.textSecondary,
        ),
      ),
    );
  }
}