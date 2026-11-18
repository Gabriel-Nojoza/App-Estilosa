import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';
import '../models/models.dart';

class CartController extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get count => _items.fold(0, (s, i) => s + i.quantity);
  double get subtotal => _items.fold(0, (s, i) => s + i.total);
  bool get isEmpty => _items.isEmpty;

  double get missingForFreeShipping {
    if (AppConfig.freeShippingFrom <= 0) return 0;
    final missing = AppConfig.freeShippingFrom - subtotal;
    return missing > 0 ? missing : 0;
  }

  void add(Product product, Variant variant, {int quantity = 1}) {
    final existing = _items.where((i) => i.key == variant.id).firstOrNull;
    if (existing != null) {
      existing.quantity += quantity;
    } else {
      _items.add(CartItem(product: product, variant: variant, quantity: quantity));
    }
    notifyListeners();
  }

  void setQuantity(CartItem item, int quantity) {
    if (quantity <= 0) {
      _items.remove(item);
    } else {
      item.quantity = quantity;
    }
    notifyListeners();
  }

  void remove(CartItem item) {
    _items.remove(item);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }

  /// Texto do pedido para fechar pelo WhatsApp.
  String whatsappMessage() {
    final b = StringBuffer('Olá! Quero fazer este pedido pelo app:\n\n');
    for (final i in _items) {
      b.writeln('• ${i.quantity}x ${i.product.name}'
          '${i.variant.label.isEmpty ? '' : ' (${i.variant.label})'}'
          ' – R\$ ${i.total.toStringAsFixed(2).replaceAll('.', ',')}');
    }
    b.write('\nSubtotal: R\$ ${subtotal.toStringAsFixed(2).replaceAll('.', ',')}');
    return b.toString();
  }
}

class FavoritesController extends ChangeNotifier {
  static const _key = 'favorites';
  final Set<String> _ids = {};
  SharedPreferences? _prefs;

  Set<String> get ids => Set.unmodifiable(_ids);
  bool isFavorite(String id) => _ids.contains(id);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    _ids.addAll(_prefs!.getStringList(_key) ?? []);
    notifyListeners();
  }

  void toggle(String id) {
    _ids.contains(id) ? _ids.remove(id) : _ids.add(id);
    _prefs?.setStringList(_key, _ids.toList());
    notifyListeners();
  }
}
