import '../models/models.dart';
import 'store_repository.dart';

/// Dados de exemplo para rodar o app sem backend.
class MockRepository extends StoreRepository {
  static String _img(String seed) =>
      'https://picsum.photos/seed/fe-$seed/600/800';

  static const _sizes = ['P', 'M', 'G', 'GG'];

  static List<Variant> _variants(String id, double price,
      {double? compare, List<String> colors = const ['Preto', 'Off-white']}) {
    return [
      for (final c in colors)
        for (final s in _sizes)
          Variant(
            id: '$id-$c-$s',
            color: c,
            size: s,
            price: price,
            compareAtPrice: compare,
            stock: (s == 'GG' && c == colors.last) ? 0 : 10,
          ),
    ];
  }

  final _categories = [
    Category(id: 'novidades', name: 'Novidades', imageUrl: _img('cat1')),
    Category(id: 'feminino', name: 'Feminino', imageUrl: _img('cat2')),
    Category(id: 'masculino', name: 'Masculino', imageUrl: _img('cat3')),
    Category(id: 'acessorios', name: 'Acessórios', imageUrl: _img('cat4')),
    Category(id: 'sale', name: 'Sale', imageUrl: _img('cat5')),
  ];

  late final List<Product> _products = [
    _p('1', 'Camiseta Oversized Básica', 89.9, ['novidades', 'masculino'],
        compare: 119.9),
    _p('2', 'Vestido Midi Linho', 219.9, ['novidades', 'feminino'],
        colors: ['Areia', 'Verde Oliva']),
    _p('3', 'Calça Wide Leg Alfaiataria', 189.9, ['feminino']),
    _p('4', 'Camisa Linho Manga Longa', 169.9, ['masculino'],
        colors: ['Branco', 'Azul Claro']),
    _p('5', 'Moletom Cropped', 149.9, ['feminino', 'sale'], compare: 199.9),
    _p('6', 'Bermuda Sarja', 129.9, ['masculino', 'sale'], compare: 159.9),
    _p('7', 'Boné Dad Hat Bordado', 79.9, ['acessorios'], colors: ['Preto']),
    _p('8', 'Jaqueta Jeans Unissex', 259.9, ['novidades', 'masculino', 'feminino'],
        colors: ['Jeans Claro', 'Jeans Escuro']),
    _p('9', 'Top Faixa Canelado', 69.9, ['feminino']),
    _p('10', 'Polo Piquet', 139.9, ['masculino']),
    _p('11', 'Bolsa Tote Canvas', 99.9, ['acessorios'], colors: ['Cru']),
    _p('12', 'Saia Midi Plissada', 179.9, ['feminino', 'sale'], compare: 229.9),
  ];

  Product _p(String id, String name, double price, List<String> cats,
      {double? compare, List<String> colors = const ['Preto', 'Off-white']}) {
    return Product(
      id: id,
      name: name,
      description:
          'Peça versátil da Fábrica Estilosa, com caimento confortável e '
          'acabamento de qualidade. Combine com o que você já tem no armário.\n\n'
          '• Composição: 100% algodão\n• Lavar à mão ou na máquina, ciclo delicado',
      images: [_img('${id}a'), _img('${id}b'), _img('${id}c')],
      variants: _variants(id, price, compare: compare, colors: colors),
      categoryIds: cats,
    );
  }

  Future<T> _delay<T>(T value) =>
      Future.delayed(const Duration(milliseconds: 350), () => value);

  @override
  Future<List<Category>> getCategories() => _delay(_categories);

  @override
  Future<List<Product>> getFeatured() =>
      _delay(_products.where((p) => p.categoryIds.contains('novidades')).toList());

  @override
  Future<Product?> getProduct(String id) =>
      _delay(_products.where((p) => p.id == id).firstOrNull);

  @override
  Future<List<Product>> getProducts({
    String? categoryId,
    String? query,
    ProductSort sort = ProductSort.relevance,
    int page = 1,
  }) {
    if (page > 1) return _delay(<Product>[]);
    var list = _products.where((p) {
      final inCat = categoryId == null || p.categoryIds.contains(categoryId);
      final q = query?.trim().toLowerCase() ?? '';
      return inCat && (q.isEmpty || p.name.toLowerCase().contains(q));
    }).toList();
    switch (sort) {
      case ProductSort.priceAsc:
        list.sort((a, b) => a.price.compareTo(b.price));
      case ProductSort.priceDesc:
        list.sort((a, b) => b.price.compareTo(a.price));
      case ProductSort.newest:
        list = list.reversed.toList();
      case ProductSort.relevance:
        break;
    }
    return _delay(list);
  }

  @override
  Future<CheckoutResult?> createCheckout(List<CartItem> items,
      {CheckoutContact? contact}) async => null;
}
