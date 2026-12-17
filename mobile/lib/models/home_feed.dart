import 'category.dart';
import 'product.dart';

/// Aggregated payload for the Home screen (`GET /api/home`).
class HomeFeed {
  const HomeFeed({
    required this.categories,
    required this.featured,
    required this.newest,
    required this.popular,
  });

  final List<ProductCategory> categories;
  final List<Product> featured;
  final List<Product> newest;
  final List<Product> popular;

  static const empty = HomeFeed(
    categories: [],
    featured: [],
    newest: [],
    popular: [],
  );

  bool get isEmpty =>
      categories.isEmpty && featured.isEmpty && newest.isEmpty && popular.isEmpty;

  factory HomeFeed.fromJson(Map<String, dynamic> json) {
    return HomeFeed(
      categories: _list(json['categories']).map(ProductCategory.fromJson).toList(),
      featured: _list(json['featured']).map(Product.fromJson).toList(),
      newest: _list(json['newest']).map(Product.fromJson).toList(),
      popular: _list(json['popular']).map(Product.fromJson).toList(),
    );
  }
}

List<Map<String, dynamic>> _list(dynamic value) {
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().toList();
}