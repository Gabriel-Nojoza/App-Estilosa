import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/store_repository.dart';
import '../models/models.dart';
import '../widgets/common.dart';

/// Catálogo com busca, filtro por categoria, ordenação e paginação infinita.
class CatalogScreen extends StatefulWidget {
  final String? categoryId;
  final String? title;
  const CatalogScreen({super.key, this.categoryId, this.title});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  List<Category> _categories = [];
  String? _categoryId;
  ProductSort _sort = ProductSort.relevance;

  final List<Product> _products = [];
  int _page = 1;
  bool _loading = false;
  bool _hasMore = true;
  Object? _error;
  int _generation = 0; // descarta respostas antigas quando o filtro muda

  StoreRepository get _repo => context.read<StoreRepository>();

  @override
  void initState() {
    super.initState();
    _categoryId = widget.categoryId;
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        _loadMore();
      }
    });
    _repo.getCategories().then((c) {
      if (mounted) setState(() => _categories = c);
    }).catchError((_) {});
    _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _generation++;
      _loading = false;
      _products.clear();
      _page = 1;
      _hasMore = true;
      _error = null;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() => _loading = true);
    final gen = _generation;
    final requestedPage = _page;
    try {
      final items = await _repo.getProducts(
        categoryId: _categoryId,
        query: _search.text,
        sort: _sort,
        page: requestedPage,
      );
      if (!mounted || gen != _generation) return;
      setState(() {
        _products.addAll(items);
        _hasMore = items.isNotEmpty;
        _page++;
      });
    } catch (e) {
      if (mounted && gen == _generation) setState(() => _error = e);
    } finally {
      if (mounted && gen == _generation) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String _) {
    setState(() {}); // atualiza o botão de limpar
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _reload);
  }

  void _pickSort() async {
    const labels = {
      ProductSort.relevance: 'Relevância',
      ProductSort.newest: 'Mais recentes',
      ProductSort.priceAsc: 'Menor preço',
      ProductSort.priceDesc: 'Maior preço',
    };
    final picked = await showModalBottomSheet<ProductSort>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Ordenar por', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          for (final e in labels.entries)
            ListTile(
              title: Text(e.value),
              trailing: _sort == e.key ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(ctx, e.key),
            ),
        ]),
      ),
    );
    if (picked != null && picked != _sort) {
      _sort = picked;
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text((widget.title ?? 'Buscar').toUpperCase()),
        actions: [
          IconButton(
              tooltip: 'Ordenar', onPressed: _pickSort, icon: const Icon(Icons.sort)),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _search,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar produtos',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        _reload();
                      },
                    ),
            ),
          ),
        ),
        if (_categories.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _chip('Tudo', null),
                for (final c in _categories) _chip(c.name, c.id),
              ],
            ),
          ),
        Expanded(child: _buildBody()),
      ]),
    );
  }

  Widget _chip(String label, String? id) {
    final selected = _categoryId == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.brand,
        labelStyle: TextStyle(color: selected ? Colors.white : AppColors.brand),
        onSelected: (_) {
          if (selected) return;
          setState(() => _categoryId = id);
          _reload();
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null && _products.isEmpty) {
      return ErrorView(error: _error!, onRetry: _reload);
    }
    if (_products.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_products.isEmpty) {
      return const EmptyView(
        icon: Icons.search_off,
        title: 'Nenhum produto encontrado',
        subtitle: 'Tente outra palavra ou categoria.',
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ProductGrid(products: _products, controller: _scroll),
    );
  }
}
