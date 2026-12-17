import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_localizations.dart';
import '../../models/category.dart';
import '../../models/home_feed.dart';
import '../../models/product.dart';
import '../../widgets/brand_widgets.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/product_card.dart';
import '../favorites/favorites_screen.dart';
import '../products/products_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeFeed? _feed;
  String? _error;
  bool _loading = true;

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

    final app = AppScope.of(context, listen: false);

    try {
      final feed = await app.repository.home();
      if (!mounted) return;
      setState(() {
        _feed = feed;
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

  /// Replaces a product wherever it appears so hearts stay in sync between rails.
  void _replaceProduct(Product updated) {
    final feed = _feed;
    if (feed == null) return;

    List<Product> swap(List<Product> source) => source
        .map((item) => item.id == updated.id ? updated : item)
        .toList(growable: false);

    setState(() {
      _feed = HomeFeed(
        categories: feed.categories,
        featured: swap(feed.featured),
        newest: swap(feed.newest),
        popular: swap(feed.popular),
      );
    });
  }

  void _openSearch([String? query]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductsScreen(initialQuery: query)),
    );
  }

  void _openCategory(String slug, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductsScreen(categorySlug: slug, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final firstName = (app.user?.name ?? '').split(' ').first;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _buildBody(context, l10n, firstName),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations l10n, String firstName) {
    if (_loading && _feed == null) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          SkeletonBox(height: 26, width: 160),
          SizedBox(height: 16),
          SkeletonBox(height: 52, radius: 16),
          SizedBox(height: 20),
          SkeletonBox(height: 26, width: 120),
          SizedBox(height: 16),
          SkeletonBox(height: 96, radius: 18),
          SizedBox(height: 24),
          SkeletonBox(height: 250, radius: 20),
        ],
      );
    }

    if (_error != null && _feed == null) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          ErrorState(message: _error!, onRetry: _load),
        ],
      );
    }

    final feed = _feed ?? HomeFeed.empty;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildHeader(context, l10n, firstName)),
        if (feed.categories.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader(title: l10n.categories)),
          SliverToBoxAdapter(child: _CategoryStrip(
            categories: feed.categories,
            isArabic: l10n.isArabic,
            onTap: _openCategory,
          )),
        ],
        if (feed.featured.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: SectionHeader(
              title: l10n.featured,
              actionLabel: l10n.seeAll,
              onAction: () => _openSearch(),
            ),
          ),
          SliverToBoxAdapter(
            child: ProductRail(products: feed.featured, onProductChanged: _replaceProduct),
          ),
        ],
        if (feed.popular.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: SectionHeader(
              title: l10n.popular,
              actionLabel: l10n.seeAll,
              onAction: () => _openSearch(),
            ),
          ),
          SliverToBoxAdapter(
            child: ProductRail(products: feed.popular, onProductChanged: _replaceProduct),
          ),
        ],
        if (feed.newest.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: SectionHeader(
              title: l10n.newest,
              actionLabel: l10n.seeAll,
              onAction: () => _openSearch(),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 24),
            sliver: SliverToBoxAdapter(
              child: ProductGrid(
                products: feed.newest.take(6).toList(),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                onProductChanged: _replaceProduct,
              ),
            ),
          ),
        ],
        if (feed.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.inventory_2_outlined,
              title: l10n.noProducts,
              subtitle: l10n.noProductsHint,
              actionLabel: l10n.retry,
              onAction: _load,
            ),
          ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, AppLocalizations l10n, String firstName) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.school_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      firstName.isEmpty ? l10n.appName : l10n.greeting(firstName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.homeSubtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.favorites,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FavoritesScreen()),
                ),
                icon: const Icon(Icons.favorite_border_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () => _openSearch(),
            child: AbsorbPointer(
              child: TextField(
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search_rounded, size: 22),
                  suffixIcon: Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.tune_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({
    required this.categories,
    required this.isArabic,
    required this.onTap,
  });

  final List<ProductCategory> categories;
  final bool isArabic;
  final void Function(String slug, String title) onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final category = categories[index];
          final tint = category.tint;

          return SizedBox(
            width: 84,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onTap(category.slug, category.label(isArabic)),
              child: Column(
                children: [
                  Container(
                    height: 62,
                    width: 62,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: tint.withValues(alpha: 0.18)),
                    ),
                    child: Icon(category.iconData, color: tint, size: 26),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    category.label(isArabic),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}