import 'category.dart';

/// Product as returned by the catalogue endpoints.
class Product {
  const Product({
    required this.id,
    required this.slug,
    required this.name,
    required this.nameAr,
    required this.description,
    required this.descriptionAr,
    required this.price,
    required this.currency,
    required this.imageUrl,
    required this.stock,
    required this.inStock,
    required this.rating,
    required this.reviewsCount,
    required this.soldCount,
    required this.isFavorite,
    this.oldPrice,
    this.isFeatured = false,
    this.discountPercent,
    this.category,
  });

  final int id;
  final String slug;
  final String name;
  final String nameAr;
  final String description;
  final String descriptionAr;
  final double price;
  final double? oldPrice;
  final String currency;
  final String imageUrl;
  final int stock;
  final bool inStock;
  final double rating;
  final int reviewsCount;
  final int soldCount;
  final bool isFeatured;
  final bool isFavorite;
  final int? discountPercent;
  final ProductCategory? category;

  String label(bool isArabic) => isArabic ? nameAr : name;

  String details(bool isArabic) => isArabic ? descriptionAr : description;

  String get formattedPrice => '${price.toStringAsFixed(2)} $currency';

  String? get formattedOldPrice =>
      oldPrice == null ? null : '${oldPrice!.toStringAsFixed(2)} $currency';

  Product copyWith({bool? isFavorite}) {
    return Product(
      id: id,
      slug: slug,
      name: name,
      nameAr: nameAr,
      description: description,
      descriptionAr: descriptionAr,
      price: price,
      oldPrice: oldPrice,
      currency: currency,
      imageUrl: imageUrl,
      stock: stock,
      inStock: inStock,
      rating: rating,
      reviewsCount: reviewsCount,
      soldCount: soldCount,
      isFeatured: isFeatured,
      isFavorite: isFavorite ?? this.isFavorite,
      discountPercent: discountPercent,
      category: category,
    );
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'];

    return Product(
      id: _int(json['id']),
      slug: (json['slug'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      nameAr: (json['name_ar'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      descriptionAr: (json['description_ar'] as String?) ?? '',
      price: _double(json['price']),
      oldPrice: json['old_price'] == null ? null : _double(json['old_price']),
      currency: (json['currency'] as String?) ?? 'SAR',
      imageUrl: (json['image_url'] as String?) ?? '',
      stock: _int(json['stock']),
      inStock: json['in_stock'] == true,
      rating: _double(json['rating']),
      reviewsCount: _int(json['reviews_count']),
      soldCount: _int(json['sold_count']),
      isFeatured: json['is_featured'] == true,
      isFavorite: json['is_favorite'] == true,
      discountPercent: json['discount_percent'] == null ? null : _int(json['discount_percent']),
      category: categoryJson is Map<String, dynamic> ? ProductCategory.fromJson(categoryJson) : null,
    );
  }
}

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

double _double(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}