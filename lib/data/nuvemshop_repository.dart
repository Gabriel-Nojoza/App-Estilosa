import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../core/html.dart';
import '../models/models.dart';
import 'store_repository.dart';

/// Adaptador para Nuvemshop.
///
/// O token da API Nuvemshop dá acesso de administrador à loja, então ele
/// fica no proxy (pasta /server, roda na VPS) e o app só chama o proxy:
///   GET  {proxy}/categories
///   GET  {proxy}/products?category_id=&q=&page=&sort_by=
///   GET  {proxy}/products/{id}
///   POST {proxy}/checkout   -> cria um draft order e devolve checkout_url
class NuvemshopRepository extends StoreRepository {
  final _client = http.Client();

  @override
  bool get needsContactForCheckout => true;

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(AppConfig.nuvemshopProxyUrl);
    return base.replace(
      path: '${base.path}$path',
      queryParameters: query?.isEmpty ?? true ? null : query,
    );
  }

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final res = await _client.get(_uri(path, query));
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw StoreException('Erro ${res.statusCode} ao falar com a loja');
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  /// Campos multilíngues da Nuvemshop vêm como {"pt": "...", "es": "..."}.
  static String _t(dynamic field) {
    if (field is String) return field;
    if (field is Map) return (field['pt'] ?? field.values.first ?? '').toString();
    return '';
  }

  Product _parse(Map<String, dynamic> p) {
    final attrs = [for (final a in (p['attributes'] as List? ?? [])) _t(a).toLowerCase()];
    final sizeIdx = attrs.indexWhere((a) => a.contains('tam') || a == 'size');
    final colorIdx = attrs.indexWhere((a) => a.contains('cor') || a == 'color');

    final variants = (p['variants'] as List).map((v) {
      final values = [for (final x in (v['values'] as List? ?? [])) _t(x)];
      final price = double.tryParse('${v['price']}') ?? 0;
      final promo = double.tryParse('${v['promotional_price']}');
      final hasPromo = promo != null && promo > 0 && promo < price;
      return Variant(
        id: '${v['id']}',
        size: sizeIdx >= 0 && sizeIdx < values.length ? values[sizeIdx] : null,
        color: colorIdx >= 0 && colorIdx < values.length ? values[colorIdx] : null,
        price: hasPromo ? promo! : price,
        compareAtPrice: hasPromo
            ? price
            : double.tryParse('${v['compare_at_price']}'),
        // stock null = estoque infinito na Nuvemshop
        stock: v['stock'] == null ? 999 : (v['stock'] as num).toInt(),
      );
    }).toList();

    return Product(
      id: '${p['id']}',
      name: _t(p['name']),
      description: htmlToText(_t(p['description'])),
      images: [for (final i in (p['images'] as List? ?? [])) i['src'] as String],
      variants: variants,
      categoryIds: [for (final c in (p['categories'] as List? ?? [])) '${c['id']}'],
      url: p['canonical_url'],
    );
  }

  @override
  Future<List<Category>> getCategories() async {
    final data = await _get('/categories') as List? ?? [];
    return [
      for (final c in data)
        if (c['parent'] == null || c['parent'] == 0)
          Category(
            id: '${c['id']}',
            name: _t(c['name']),
            imageUrl: c['image'] is Map ? c['image']['src'] : null,
          ),
    ];
  }

  @override
  Future<List<Product>> getFeatured() =>
      getProducts(sort: ProductSort.newest);

  @override
  Future<Product?> getProduct(String id) async {
    final data = await _get('/products/$id');
    return data == null ? null : _parse(data);
  }

  @override
  Future<List<Product>> getProducts({
    String? categoryId,
    String? query,
    ProductSort sort = ProductSort.relevance,
    int page = 1,
  }) async {
    final data = await _get('/products', {
      if (categoryId != null) 'category_id': categoryId,
      if ((query ?? '').trim().isNotEmpty) 'q': query!.trim(),
      'page': '$page',
      'per_page': '20',
      'published': 'true',
      'sort_by': switch (sort) {
        ProductSort.priceAsc => 'price-ascending',
        ProductSort.priceDesc => 'price-descending',
        ProductSort.newest => 'created-at-descending',
        ProductSort.relevance => 'user',
      },
    });
    return [for (final p in (data as List? ?? [])) _parse(p)];
  }

  @override
  Future<CheckoutResult?> createCheckout(List<CartItem> items,
      {CheckoutContact? contact}) async {
    if (contact == null) return null;
    final res = await _client.post(
      _uri('/checkout'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contact_name': contact.firstName,
        'contact_lastname': contact.lastName,
        'contact_email': contact.email,
        'contact_phone': contact.phone,
        'products': [
          for (final i in items)
            {'variant_id': int.parse(i.variant.id), 'quantity': i.quantity}
        ],
      }),
    );
    if (res.statusCode >= 300) {
      throw StoreException('Não foi possível gerar o checkout');
    }
    final url = jsonDecode(res.body)['checkout_url'] as String?;
    return url == null ? null : ExternalCheckout(Uri.parse(url));
  }
}
