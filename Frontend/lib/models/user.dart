/// Authenticated user with the counters exposed by `GET /api/profile`.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.studentId,
    this.university,
    this.avatarUrl,
    this.locale = 'ar',
    this.favoritesCount = 0,
    this.cartItemsCount = 0,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? studentId;
  final String? university;
  final String? avatarUrl;
  final String locale;
  final int favoritesCount;
  final int cartItemsCount;

  /// First letter used by the avatar fallback.
  String get initial {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';

    return trimmed.substring(0, 1).toUpperCase();
  }

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    String? studentId,
    String? university,
    String? locale,
    int? favoritesCount,
    int? cartItemsCount,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      studentId: studentId ?? this.studentId,
      university: university ?? this.university,
      avatarUrl: avatarUrl,
      locale: locale ?? this.locale,
      favoritesCount: favoritesCount ?? this.favoritesCount,
      cartItemsCount: cartItemsCount ?? this.cartItemsCount,
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'];

    return AppUser(
      id: _asInt(json['id']) ?? 0,
      name: (json['name'] as String?)?.trim() ?? '',
      email: (json['email'] as String?)?.trim() ?? '',
      phone: _asString(json['phone']),
      studentId: _asString(json['student_id']),
      university: _asString(json['university']),
      avatarUrl: _asString(json['avatar_url']),
      locale: (json['locale'] as String?) ?? 'ar',
      favoritesCount: stats is Map ? _asInt(stats['favorites']) ?? 0 : 0,
      cartItemsCount: stats is Map ? _asInt(stats['cart_items']) ?? 0 : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'student_id': studentId,
        'university': university,
        'avatar_url': avatarUrl,
        'locale': locale,
        'stats': {
          'favorites': favoritesCount,
          'cart_items': cartItemsCount,
        },
      };
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String? _asString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}