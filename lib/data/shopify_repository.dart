import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../models/models.dart';
import 'store_repository.dart';

/// Adaptador para Shopify (Storefront GraphQL API).
/// Crie o token em: Admin > Configurações > Apps > Desenvolver apps >
/// Storefront API (permissões de leitura de produtos e escrita de carrinho).
class ShopifyRepository extends StoreRepository {
  final _client = http.Client();
  final Map<String, String?> _cursors = {};

  Uri get _endpoint => Uri.https(AppConfig.shopifyDomain,
      '/api/${AppConfig.shopifyApiVersion}/graphql.json');

  Future<Map<String, dynamic>> _query(String query,
      [Map<String, dynamic> variables = const {}]) async {
    final res = await _client.post(
      _endpoint,
      headers: {
        'Content-Type': 'application/json',
        'X-Shopify-Storefront-Access-Token': AppConfig.shopifyToken,
      },
      body: jsonEncode({'query': query, 'variables': variables}),
    );
    if (res.statusCode != 200) {
      throw StoreException('Erro ${res.statusCode} ao falar com a loja');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (body['errors'] != null) throw StoreException('${body['errors']}');
    return body['data'] as Map<String, dynamic>;
  }

  static const _productFields = '''
    id title description onlineStoreUrl
    images(first: 8) { nodes { url } }
    variants(first: 100) { nodes {
      id availableForSale
      price { amount } compareAtPrice { amount }
      selectedOptions { name value }
    } }
  ''';

  Product _parse(Map<String, dynamic> n) {
    final variants = (n['variants']['nodes'] as List).map((v) {
      String? opt(List<String> names) {
        for (final o in v['selectedOptions'] as List) {
          if (names.contains((o['name'] as String).toLowerCase())) {
            return o['value'] as String;
          }
        }
        return null;
      }

      return Variant(
        id: v['id'],
        size: opt(['tamanho', 'size']),
        color: opt(['cor', 'color']),
        price: double.parse(v['price']['amount']),
        compareAtPrice: v['compareAtPrice'] == null
            ? null
            : double.parse(v['compareAtPrice']['amount']),
        stock: v['availableForSale'] == true ? 99 : 0,
      );
    }).toList();

    return Product(
      id: n['id'],
      name: n['title'],
      description: n['description'] ?? '',
      images: [for (final i in n['images']['nodes'] as List) i['url'] as String],
      variants: variants,
      url: n['onlineStoreUrl'],
    );
  }

  @override
  Future<List<Category>> getCategories() async {
    final data = await _query('''{
      collections(first: 20) { nodes { id title image { url } } }
    }''');
    return [
      for (final c in data['collections']['nodes'] as List)
        Category(id: c['id'], name: c['title'], imageUrl: c['image']?['url']),
    ];
  }

  @override
  Future<List<Product>> getFeatured() => getProducts(sort: ProductSort.newest);

  @override
  Future<Product?> getProduct(String id) async {
    final data = await _query(
        'query(\$id: ID!) { product(id: \$id) { $_productFields } }',
        {'id': id});
    final p = data['product'];
    return p == null ? null : _parse(p);
  }

  @override
  Future<List<Product>> getProducts({
    String? categoryId,
    String? query,
    ProductSort sort = ProductSort.relevance,
    int page = 1,
  }) async {
    final cacheKey = '$categoryId|$query|$sort';
    if (page == 1) _cursors.remove(cacheKey);
    if (page > 1 && _cursors[cacheKey] == null) return [];

    final (sortKey, reverse) = switch (sort) {
      ProductSort.priceAsc => ('PRICE', false),
      ProductSort.priceDesc => ('PRICE', true),
      ProductSort.newest =>
        (categoryId != null ? 'CREATED' : 'CREATED_AT', true),
      ProductSort.relevance =>
        (categoryId != null ? 'COLLECTION_DEFAULT' : 'RELEVANCE', false),
    };
    final vars = {
      'after': page > 1 ? _cursors[cacheKey] : null,
      'reverse': reverse,
    };

    late Map<String, dynamic> conn;
    if (categoryId != null) {
      final data = await _query('''
        query(\$id: ID!, \$after: String, \$reverse: Boolean) {
          collection(id: \$id) {
            products(first: 20, after: \$after, sortKey: $sortKey, reverse: \$reverse) {
              pageInfo { hasNextPage endCursor } nodes { $_productFields }
            }
          }
        }''', {...vars, 'id': categoryId});
      conn = data['collection']['products'];
    } else {
      final data = await _query('''
        query(\$q: String, \$after: String, \$reverse: Boolean) {
          products(first: 20, after: \$after, query: \$q,
                   sortKey: ${sortKey == 'RELEVANCE' && (query ?? '').isEmpty ? 'BEST_SELLING' : sortKey},
                   reverse: \$reverse) {
            pageInfo { hasNextPage endCursor } nodes { $_productFields }
          }
        }''', {...vars, 'q': query});
      conn = data['products'];
    }

    final info = conn['pageInfo'];
    _cursors[cacheKey] = info['hasNextPage'] == true ? info['endCursor'] : null;
    return [for (final n in conn['nodes'] as List) _parse(n)];
  }

  @override
  Future<CheckoutResult?> createCheckout(List<CartItem> items,
      {CheckoutContact? contact}) async {
    final data = await _query('''
      mutation(\$lines: [CartLineInput!]!) {
        cartCreate(input: { lines: \$lines }) {
          cart { checkoutUrl }
          userErrors { message }
        }
      }''', {
      'lines': [
        for (final i in items)
          {'merchandiseId': i.variant.id, 'quantity': i.quantity}
      ]
    });
    final url = data['cartCreate']?['cart']?['checkoutUrl'] as String?;
    return url == null ? null : ExternalCheckout(Uri.parse(url));
  }
}
