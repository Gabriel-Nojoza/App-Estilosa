import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../core/html.dart';
import '../models/models.dart';
import 'store_repository.dart';

/// Adaptador para WooCommerce usando a Store API pública
/// ({site}/wp-json/wc/store/v1). Não precisa de chave: é a mesma API que o
/// próprio site usa para mostrar produtos.
class WooCommerceRepository extends StoreRepository {
  final _client = http.Client();

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${AppConfig.storeUrl}/wp-json/wc/store/v1$path')
          .replace(queryParameters: query);

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final res = await _client.get(_uri(path, query),
        headers: {'Accept': 'application/json'});
    if (res.statusCode == 404) return null;
    // Woo responde 400 quando a página pedida passa do total.
    if (res.statusCode == 400 && (query?['page'] ?? '1') != '1') return [];
    if (res.statusCode != 200) {
      throw StoreException('Erro ${res.statusCode} ao falar com a loja');
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  static double _money(dynamic value, int minorUnit) {
    final n = int.tryParse('$value');
    if (n == null) return 0;
    return n / _pow10(minorUnit);
  }

  static int _pow10(int e) => List.filled(e, 10).fold(1, (a, b) => a * b);

  static const _sizeOrder = [
    'PP', 'P', 'M', 'G', 'GG', 'XG', 'XGG', 'EG', 'EGG', 'G1', 'G2', 'G3', 'G4',
    'U', 'ÚNICO', 'UNICO',
  ];

  static int _sizeRank(String? s) {
    if (s == null) return 0;
    final up = s.toUpperCase().trim();
    final i = _sizeOrder.indexOf(up);
    if (i >= 0) return i;
    final n = int.tryParse(up); // numeração 36, 38, 40...
    return n != null ? 100 + n : 1000;
  }

  static bool _isSize(String name) {
    final n = name.toLowerCase();
    return n.contains('tamanho') || n == 'size' || n.contains('numera');
  }

  static bool _isColor(String name) {
    final n = name.toLowerCase();
    return n == 'cor' || n.contains('cores') || n == 'color';
  }

  Product _parse(Map<String, dynamic> p) {
    final prices = p['prices'] as Map<String, dynamic>? ?? {};
    final minor = (prices['currency_minor_unit'] as num?)?.toInt() ?? 2;
    final price = _money(prices['price'], minor);
    final regular = _money(prices['regular_price'], minor);
    final compare = p['on_sale'] == true && regular > price ? regular : null;
    final inStock = p['is_in_stock'] != false && p['is_purchasable'] != false;
    final stock = inStock ? 999 : 0;

    // slug do termo -> nome bonito (ex.: "gg" -> "GG", "multicores" -> "Multicores")
    final termNames = <String, Map<String, String>>{};
    for (final a in (p['attributes'] as List? ?? [])) {
      final name = '${a['name']}'.toLowerCase();
      termNames[name] = {
        for (final t in (a['terms'] as List? ?? []))
          '${t['slug']}': decodeEntities('${t['name']}'),
      };
    }

    final variations = p['variations'] as List? ?? [];
    final variants = <Variant>[];
    if (variations.isEmpty) {
      variants.add(Variant(
        id: '${p['id']}',
        price: price,
        compareAtPrice: compare,
        stock: stock,
      ));
    } else {
      for (final v in variations) {
        String? size, color;
        for (final a in (v['attributes'] as List? ?? [])) {
          final name = '${a['name']}';
          final slug = '${a['value']}';
          final label = termNames[name.toLowerCase()]?[slug] ?? slug;
          if (_isSize(name)) {
            size = label;
          } else if (_isColor(name)) {
            color = label;
          }
        }
        variants.add(Variant(
          id: '${v['id']}',
          size: size,
          color: color,
          // A listagem não traz preço por variação; usa o do produto.
          price: price,
          compareAtPrice: compare,
          stock: stock,
        ));
      }
      variants.sort((a, b) => _sizeRank(a.size).compareTo(_sizeRank(b.size)));
    }

    return Product(
      id: '${p['id']}',
      name: decodeEntities('${p['name']}'),
      description: htmlToText('${p['description'] ?? ''}'),
      images: [
        for (final i in (p['images'] as List? ?? [])) '${i['src']}',
      ],
      variants: variants,
      categoryIds: [for (final c in (p['categories'] as List? ?? [])) '${c['id']}'],
      url: p['permalink'],
    );
  }

  @override
  Future<List<Category>> getCategories() async {
    final data = await _get('/products/categories', {'per_page': '100'}) as List? ?? [];
    return [
      for (final c in data)
        if ((c['parent'] ?? 0) == 0 &&
            (c['count'] ?? 1) > 0 &&
            c['slug'] != 'sem-categoria' &&
            c['slug'] != 'uncategorized')
          Category(
            id: '${c['id']}',
            name: decodeEntities('${c['name']}'),
            imageUrl: c['image'] is Map ? c['image']['src'] : null,
          ),
    ];
  }

  @override
  Future<List<Product>> getFeatured() => getProducts(sort: ProductSort.newest);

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
    final (orderby, order) = switch (sort) {
      ProductSort.priceAsc => ('price', 'asc'),
      ProductSort.priceDesc => ('price', 'desc'),
      ProductSort.newest => ('date', 'desc'),
      ProductSort.relevance =>
        (query?.trim().isNotEmpty ?? false) ? ('relevance', 'desc') : ('popularity', 'desc'),
    };
    final data = await _get('/products', {
      if (categoryId != null) 'category': categoryId,
      if (query?.trim().isNotEmpty ?? false) 'search': query!.trim(),
      'orderby': orderby,
      'order': order,
      'page': '$page',
      'per_page': '20',
    });
    return [for (final p in (data as List? ?? [])) _parse(p)];
  }

  /// Checkout: o app abre o site num navegador interno, coloca os itens no
  /// carrinho (mesmo link "?add-to-cart=" que o site usa) e vai direto para a
  /// página de finalizar compra. Frete, cupom e pagamento são os do site.
  @override
  Future<CheckoutResult?> createCheckout(List<CartItem> items,
      {CheckoutContact? contact}) async {
    final base = AppConfig.storeUrl;
    return WebViewCheckout(
      prepareUrls: [
        for (final i in items)
          Uri.parse('$base/?add-to-cart=${i.variant.id}&quantity=${i.quantity}'),
      ],
      checkoutUrl: Uri.parse('$base${AppConfig.wooCheckoutPath}'),
    );
  }
}
