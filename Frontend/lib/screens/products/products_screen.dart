import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/state/app_state.dart';
import '../../core/utils/app_localizations.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/product_card.dart';

/// Full catalogue browser: search, category filter, sorting and pagination.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({
    super.key,
    this.initialQuery,
    this.categorySlug,
    this.title,
  });

  final String? initialQuery;
  final String? categorySlug;
  final String? title;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  final List<Product> _products = [];
  List<ProductCategory> _categories = [];

  String? _activeCategory;
  String _sort = 'newest';
  String _query = '';

  int _page = 1;
  int _lastPage = 1;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasError = false;
  String? _error;

  Timer? _debounce;

  static const _sortOptions = <String, List<String>>{
    'newest': ['الأحدث', 'Newest'],
    'popular': ['الأكثر طلباً', 'Best sellers'],
    'price_asc': ['السعر: من الأقل', 'Price: low to high'],
    'price_desc': ['السعر: من الأعلى', 'Price: high to low'],
    'rating': ['الأعلى تقييماً', 'Top rated'],
  };

  @override
  void initState() {
    super.initState();
    _activeCategory = widget.categorySlug;
    _query = widget.initialQuery ?? '';
    _searchController.text = _query;
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadCategories();
      await _load(reset: true);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 220) {
      _loadMore();
    }
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await AppScope.of(context, listen: false).repository.categories();
      if (!mounted) return;
      setState(() => _categories = categories);
    } on ApiException {
      // The filter row is optional; products still load without it.
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _hasError = false;
        _error = null;
        _page = 1;
      });
    }

    try {
      final page = await AppScope.of(context, listen: false).repository.products(
        query: _query.isEmpty ? null : _query,
        categorySlug: _activeCategory,
        sort: _sort,
        page: _page,
      );

      if (!mounted) return;

      setState(() {
        if (_page == 1) _products.clear();
        _products.addAll(page.items);
        _lastPage = page.lastPage;
        _loading = false;
        _loadingMore = false;
        _hasError = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
        _loadingMore = false;
        _hasError = true;

        // The failed page was pre-incremented so the retry must not skip it.
        if (_page > 1) _page -= 1;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _page >= _lastPage || _loading) return;

    setState(() {
      _loadingMore = true;
      _page += 1;
    });

    await _load();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 420), () {
      setState(() => _query = value.trim());
      _load(reset: true);
    });
  }

  void _selectCategory(String? slug) {
    setState(() => _activeCategory = slug);
    _load(reset: true);
  }

  void _replaceProduct(Product updated) {
    final index = _products.indexWhere((item) => item.id == updated.id);
    if (index == -1) return;
    setState(() => _products[index] = updated);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? l10n.allProducts),
        actions: [
          PopupMenuButton<String>(
            tooltip: l10n.search,
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (value) {
              setState(() => _sort = value);
              _load(reset: true);
            },
            itemBuilder: (context) => _sortOptions.entries
                .map(
                  (entry) => PopupMenuItem(
                    value: entry.key,
                    child: Text(l10n.isArabic ? entry.value[0] : entry.value[1]),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: _onQueryChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search_rounded, size: 21),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.cancel,
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            _onQueryChanged('');
                          },
                        ),
                ),
              ),
            ),
            if (_categories.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    _FilterChip(
                      label: l10n.allProducts,
                      selected: _activeCategory == null,
                      onSelected: () => _selectCategory(null),
                    ),
                    ..._categories.map(
                      (category) => _FilterChip(
                        label: category.label(l10n.isArabic),
                        selected: _activeCategory == category.slug,
                        onSelected: () => _selectCategory(category.slug),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Expanded(child: _buildResults(l10n)),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(AppLocalizations l10n) {
    if (_loading) {
      return GridView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: 6,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.62,
        ),
        itemBuilder: (_, __) => const SkeletonBox(height: 240, radius: 20),
      );
    }

    // A failed "load more" must not wipe the page the student is reading.
    if (_hasError && _products.isEmpty) {
      return ErrorState(message: _error ?? l10n.somethingWentWrong, onRetry: () => _load(reset: true));
    }

    if (_products.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: l10n.noProducts,
        subtitle: l10n.noProductsHint,
        actionLabel: l10n.retry,
        onAction: () => _load(reset: true),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: Stack(
        children: [
          ProductGrid(
            products: _products,
            onProductChanged: _replaceProduct,
          ),
          if (_loadingMore)
            const Positioned(
              bottom: 18,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  height: 26,
                  width: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        showCheckmark: false,
        selectedColor: Theme.of(context).colorScheme.primary,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
          color: selected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
        ),
        side: BorderSide.none,
      ),
    );
  }
}