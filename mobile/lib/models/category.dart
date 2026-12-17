import 'package:flutter/material.dart';

/// Category as returned by `GET /api/categories`.
class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.slug,
    required this.name,
    required this.nameAr,
    this.icon = 'grid',
    this.color = '#1F2A6B',
    this.productsCount = 0,
  });

  final int id;
  final String slug;
  final String name;
  final String nameAr;
  final String icon;
  final String color;
  final int productsCount;

  String label(bool isArabic) => isArabic ? nameAr : name;

  /// Maps the API icon key to a Material icon so the UI never hardcodes strings.
  IconData get iconData {
    switch (icon) {
      case 'notebook':
        return Icons.menu_book_rounded;
      case 'laptop':
        return Icons.laptop_mac_rounded;
      case 'bag':
        return Icons.backpack_rounded;
      case 'shirt':
        return Icons.checkroom_rounded;
      case 'ruler':
        return Icons.straighten_rounded;
      case 'flask':
        return Icons.science_rounded;
      default:
        return Icons.grid_view_rounded;
    }
  }

  Color get tint {
    final hex = color.replaceFirst('#', '');
    final value = int.tryParse(hex, radix: 16);
    if (value == null || hex.length != 6) return const Color(0xFF1F2A6B);
    return Color(0xFF000000 | value);
  }

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    return ProductCategory(
      id: _int(json['id']),
      slug: (json['slug'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      nameAr: (json['name_ar'] as String?) ?? '',
      icon: (json['icon'] as String?) ?? 'grid',
      color: (json['color'] as String?) ?? '#1F2A6B',
      productsCount: _int(json['products_count']),
    );
  }
}

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}