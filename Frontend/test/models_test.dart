import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unistore/models/cart.dart';
import 'package:unistore/models/category.dart';
import 'package:unistore/models/home_feed.dart';
import 'package:unistore/models/product.dart';
import 'package:unistore/models/user.dart';

void main() {
  group('Product.fromJson', () {
    test('parses the full product payload returned by the API', () {
      final product = Product.fromJson({
        'id': 1,
        'slug': 'graphing-calculator-cx',
        'name': 'Graphing Calculator CX',
        'name_ar': 'آلة حاسبة بيانية CX',
        'description': 'Exam-ready calculator.',
        'description_ar': 'آلة حاسبة جاهزة للاختبارات.',
        'price': '649.00',
        'old_price': 749,
        'currency': 'SAR',
        'image_url': 'http://localhost:8000/products/product-graphing-calculator.png',
        'stock': 24,
        'in_stock': true,
        'rating': 4.8,
        'reviews_count': 214,
        'sold_count': 512,
        'is_featured': true,
        'discount_percent': 13,
        'is_favorite': true,
        'category': {
          'id': 3,
          'slug': 'electronics',
          'name': 'Electronics',
          'name_ar': 'الأجهزة الإلكترونية',
          'icon': 'laptop',
          'color': '#2F6FED',
        },
      });

      // Numeric strings from MySQL decimals must be coerced safely.
      expect(product.price, 649.0);
      expect(product.oldPrice, 749.0);
      expect(product.formattedPrice, '649.00 SAR');
      expect(product.inStock, isTrue);
      expect(product.isFavorite, isTrue);
      expect(product.discountPercent, 13);
      expect(product.category?.slug, 'electronics');
      expect(product.label(true), 'آلة حاسبة بيانية CX');
    });

    test('falls back to safe defaults when optional keys are missing', () {
      final product = Product.fromJson({'id': 7});

      expect(product.id, 7);
      expect(product.name, '');
      expect(product.price, 0);
      expect(product.oldPrice, isNull);
      expect(product.currency, 'SAR');
      expect(product.inStock, isFalse);
      expect(product.category, isNull);
    });

    test('copyWith only replaces the favourite flag', () {
      final product = Product.fromJson({'id': 2, 'slug': 'pen', 'is_favorite': false});

      final toggled = product.copyWith(isFavorite: true);

      expect(toggled.isFavorite, isTrue);
      expect(toggled.id, product.id);
      expect(toggled.slug, product.slug);
    });
  });

  group('ProductCategory.fromJson', () {
    test('maps the icon key to a Material icon and parses the colour', () {
      final category = ProductCategory.fromJson({
        'id': 1,
        'slug': 'electronics',
        'name': 'Electronics',
        'name_ar': 'إلكترونيات',
        'icon': 'laptop',
        'color': '#2F6FED',
        'products_count': 4,
      });

      expect(category.label(false), 'Electronics');
      expect(category.label(true), 'إلكترونيات');
      expect(category.productsCount, 4);
      expect(category.tint.toARGB32(), 0xFF2F6FED);
    });

    test('unknown icons and malformed colours fall back safely', () {
      final category = ProductCategory.fromJson({'id': 9, 'icon': 'unknown', 'color': 'zzz'});

      expect(category.slug, '');
      expect(category.icon, 'unknown');
      expect(category.tint.toARGB32(), 0xFF1F2A6B);
    });
  });

  group('AppUser.fromJson', () {
    test('reads the stats block produced by UserResource', () {
      final user = AppUser.fromJson({
        'id': 1,
        'name': 'Sara AlQahtani',
        'email': 'student@unistore.app',
        'university': 'King Saud University',
        'locale': 'ar',
        'stats': {'favorites': 3, 'cart_items': 2},
      });

      expect(user.initial, 'S');
      expect(user.favoritesCount, 3);
      expect(user.cartItemsCount, 2);
      expect(user.university, 'King Saud University');
    });

    test('survives a round trip through the SharedPreferences cache', () {
      const original = AppUser(
        id: 5,
        name: 'Omar',
        email: 'omar@unistore.app',
        favoritesCount: 1,
        cartItemsCount: 4,
      );

      final restored = AppUser.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      );

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.favoritesCount, 1);
      expect(restored.cartItemsCount, 4);
    });

    test('blank names produce a placeholder initial', () {
      final user = AppUser.fromJson({'id': 2, 'name': '   '});

      expect(user.initial, '?');
    });
  });

  group('CartSummary.fromJson', () {
    test('parses lines and the summary totals', () {
      final cart = CartSummary.fromJson({
        'items': [
          {
            'id': 1,
            'quantity': 2,
            'line_total': 1298,
            'product': {'id': 3, 'name': 'Calculator', 'price': 649, 'stock': 5},
          },
        ],
        'summary': {'items_count': 2, 'subtotal': 1298, 'currency': 'SAR'},
      });

      expect(cart.lines, hasLength(1));
      expect(cart.lines.first.quantity, 2);
      expect(cart.itemsCount, 2);
      expect(cart.formattedSubtotal, '1298.00 SAR');
      expect(cart.isEmpty, isFalse);
    });

    test('an empty cart is still a valid summary', () {
      final cart = CartSummary.fromJson({
        'items': [],
        'summary': {'items_count': 0, 'subtotal': 0, 'currency': 'SAR'},
      });

      expect(cart.isEmpty, isTrue);
      expect(cart.itemsCount, 0);
      expect(cart.currency, 'SAR');
    });
  });

  group('HomeFeed.fromJson', () {
    test('groups the four sections returned by /api/home', () {
      final feed = HomeFeed.fromJson({
        'categories': [
          {'id': 1, 'slug': 'electronics', 'name': 'Electronics', 'name_ar': 'إلكترونيات'},
        ],
        'featured': [
          {'id': 1, 'slug': 'calculator', 'name': 'Calculator'},
        ],
        'newest': [
          {'id': 2, 'slug': 'notebook', 'name': 'Notebook'},
        ],
        'popular': [
          {'id': 3, 'slug': 'backpack', 'name': 'Backpack'},
        ],
      });

      expect(feed.categories, hasLength(1));
      expect(feed.featured.single.slug, 'calculator');
      expect(feed.newest.single.slug, 'notebook');
      expect(feed.popular.single.slug, 'backpack');
      expect(feed.isEmpty, isFalse);
    });

    test('an empty payload reports isEmpty so the UI can show its empty state', () {
      expect(HomeFeed.fromJson(const {}).isEmpty, isTrue);
      expect(HomeFeed.empty.isEmpty, isTrue);
    });
  });
}