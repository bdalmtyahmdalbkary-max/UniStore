import 'product.dart';

class CartLine {
  const CartLine({
    required this.id,
    required this.quantity,
    required this.lineTotal,
    required this.product,
  });

  final int id;
  final int quantity;
  final double lineTotal;
  final Product product;

  factory CartLine.fromJson(Map<String, dynamic> json) {
    return CartLine(
      id: _int(json['id']),
      quantity: _int(json['quantity']),
      lineTotal: _double(json['line_total']),
      product: Product.fromJson(
        json['product'] is Map<String, dynamic> ? json['product'] as Map<String, dynamic> : const {},
      ),
    );
  }
}

class CartSummary {
  const CartSummary({
    required this.lines,
    required this.itemsCount,
    required this.subtotal,
    required this.currency,
  });

  final List<CartLine> lines;
  final int itemsCount;
  final double subtotal;
  final String currency;

  bool get isEmpty => lines.isEmpty;

  String get formattedSubtotal => '${subtotal.toStringAsFixed(2)} $currency';

  factory CartSummary.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final lines = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(CartLine.fromJson)
            .toList()
        : <CartLine>[];

    return CartSummary(
      lines: lines,
      itemsCount: _int(summary['items_count']),
      subtotal: _double(summary['subtotal']),
      currency: (summary['currency'] as String?) ?? 'SAR',
    );
  }

  static const empty = CartSummary(
    lines: [],
    itemsCount: 0,
    subtotal: 0,
    currency: 'SAR',
  );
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