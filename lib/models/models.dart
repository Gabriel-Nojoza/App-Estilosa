class Category {
  final String id;
  final String name;
  final String? imageUrl;

  const Category({required this.id, required this.name, this.imageUrl});
}

/// Uma combinação vendável (ex.: Camiseta Preta / M).
class Variant {
  final String id;
  final String? size;
  final String? color;
  final double price;
  final double? compareAtPrice;
  final int stock;

  const Variant({
    required this.id,
    this.size,
    this.color,
    required this.price,
    this.compareAtPrice,
    this.stock = 99,
  });

  bool get available => stock > 0;
  String get label => [color, size].whereType<String>().join(' / ');
}

class Product {
  final String id;
  final String name;
  final String description;
  final List<String> images;
  final List<Variant> variants;
  final List<String> categoryIds;
  final String? url;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.images,
    required this.variants,
    this.categoryIds = const [],
    this.url,
  });

  double get price => variants.isEmpty
      ? 0
      : variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);

  double? get compareAtPrice {
    if (variants.isEmpty) return null;
    final v = variants.firstWhere((v) => v.price == price);
    return (v.compareAtPrice ?? 0) > v.price ? v.compareAtPrice : null;
  }

  bool get onSale => compareAtPrice != null;
  int? get discountPercent =>
      onSale ? (100 - price / compareAtPrice! * 100).round() : null;

  List<String> get sizes => _unique(variants.map((v) => v.size));
  List<String> get colors => _unique(variants.map((v) => v.color));

  Variant? findVariant({String? size, String? color}) {
    for (final v in variants) {
      final sizeOk = sizes.isEmpty || v.size == size;
      final colorOk = colors.isEmpty || v.color == color;
      if (sizeOk && colorOk) return v;
    }
    return null;
  }

  static List<String> _unique(Iterable<String?> items) {
    final seen = <String>[];
    for (final i in items) {
      if (i != null && i.isNotEmpty && !seen.contains(i)) seen.add(i);
    }
    return seen;
  }
}

class CartItem {
  final Product product;
  final Variant variant;
  int quantity;

  CartItem({required this.product, required this.variant, this.quantity = 1});

  double get total => variant.price * quantity;
  String get key => variant.id;
}

/// Ordenação usada no catálogo.
enum ProductSort { relevance, priceAsc, priceDesc, newest }

class CheckoutContact {
  final String name;
  final String email;
  final String phone;

  const CheckoutContact(
      {required this.name, required this.email, required this.phone});

  String get firstName => name.trim().split(' ').first;
  String get lastName {
    final parts = name.trim().split(' ');
    return parts.length > 1 ? parts.sublist(1).join(' ') : '-';
  }
}
