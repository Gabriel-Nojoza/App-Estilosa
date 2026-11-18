import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/store_repository.dart';
import '../models/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final Map<String, Product> _cache = {};
  bool _loading = false;

  Future<void> _fetchMissing(Set<String> ids) async {
    final missing = ids.where((id) => !_cache.containsKey(id)).toList();
    if (missing.isEmpty || _loading) return;
    setState(() => _loading = true);
    final repo = context.read<StoreRepository>();
    final results = await Future.wait(
        missing.map((id) => repo.getProduct(id).catchError((_) => null)));
    if (!mounted) return;
    setState(() {
      for (final p in results.whereType<Product>()) {
        _cache[p.id] = p;
      }
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ids = context.watch<FavoritesController>().ids;
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchMissing(ids));
    final products = [for (final id in ids) if (_cache[id] != null) _cache[id]!];

    return Scaffold(
      appBar: AppBar(title: const Text('FAVORITOS')),
      body: ids.isEmpty
          ? EmptyView(
              icon: Icons.favorite_border,
              title: 'Nenhum favorito ainda',
              subtitle: 'Toque no coração das peças que você amar.',
              action: FilledButton(
                  onPressed: () => context.go('/catalogo'),
                  child: const Text('EXPLORAR PRODUTOS')),
            )
          : products.isEmpty && _loading
              ? const Center(child: CircularProgressIndicator())
              : ProductGrid(products: products),
    );
  }
}
