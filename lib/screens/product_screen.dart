import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../data/store_repository.dart';
import '../models/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import '../widgets/whatsapp_vendedoras.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ProductScreen extends StatefulWidget {
  final String productId;
  const ProductScreen({super.key, required this.productId});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late Future<Product?> _future;
  String? _color;
  int _imageIndex = 0;

  /// Quantidade escolhida por variação (id da variação -> quantidade).
  /// Permite várias peças de vários tamanhos (e cores) de uma vez.
  final Map<String, int> _qtd = {};

  int _qtdDe(Variant v) => _qtd[v.id] ?? 0;

  void _mudarQtd(Variant v, int delta) {
    setState(() {
      final nova = (_qtdDe(v) + delta).clamp(0, 999).toInt();
      if (nova == 0) {
        _qtd.remove(v.id);
      } else {
        _qtd[v.id] = nova;
      }
    });
  }

  int get _totalPecas => _qtd.values.fold(0, (a, b) => a + b);

  double _totalValor(Product p) {
    var total = 0.0;
    for (final v in p.variants) {
      total += v.price * _qtdDe(v);
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<StoreRepository>().getProduct(widget.productId).then((p) {
      if (p != null) {
        // Pré-seleciona a primeira cor que tenha estoque.
        _color = p.colors
                .where((c) => p.variants.any((v) => v.color == c && v.available))
                .firstOrNull ??
            p.colors.firstOrNull;
      }
      return p;
    });
  }

  void _addToCart(Product p) {
    if (_totalPecas == 0) return;

    final cart = context.read<CartController>();
    final escolhidos = <String>[];
    for (final v in p.variants) {
      final q = _qtdDe(v);
      if (q > 0) {
        cart.add(p, v, quantity: q);
        escolhidos.add('${v.label.isEmpty ? 'Peça' : v.label} ×$q');
      }
    }
    final total = _totalPecas;
    setState(() => _qtd.clear());

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.white,
      elevation: 8,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(12),
      duration: const Duration(seconds: 3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Row(children: [
        // Foto do produto
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 48,
            height: 60,
            child: NetImage(p.images.firstOrNull),
          ),
        ),
        const SizedBox(width: 12),
        // Textos
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(children: [
                Icon(Icons.check_circle, size: 16, color: Color(0xFF2E9E5B)),
                SizedBox(width: 4),
                Text('Adicionado à sacola',
                    style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF2E9E5B),
                        fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 4),
              Text('$total ${total == 1 ? 'peça' : 'peças'} · ${p.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.brand,
                      fontWeight: FontWeight.w600)),
              Text(escolhidos.join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Botão "Ver sacola"
        FilledButton(
          onPressed: () {
            messenger.hideCurrentSnackBar();
            router.go('/sacola');
          },
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFC9566A),
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          child: const Text('Ver sacola',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
              appBar: AppBar(),
              body: ErrorView(error: snap.error!, onRetry: () => setState(_load)));
        }
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
              appBar: AppBar(),
              body: const Center(child: CircularProgressIndicator()));
        }
        final p = snap.data;
        if (p == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(
                icon: Icons.inventory_2_outlined, title: 'Produto indisponível'),
          );
        }
        return _buildProduct(p);
      },
    );
  }

  Widget _buildProduct(Product p) {
    final fav = context.watch<FavoritesController>();
    final price = p.price;
    final compare = p.compareAtPrice;
    final soldOut = p.variants.every((v) => !v.available);
    final totalPecas = _totalPecas;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => fav.toggle(p.id),
            icon: Icon(fav.isFavorite(p.id) ? Icons.favorite : Icons.favorite_border,
                color: fav.isFavorite(p.id) ? AppColors.sale : null),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          AspectRatio(
            aspectRatio: 3 / 4,
            child: Stack(children: [
              PageView.builder(
                itemCount: p.images.isEmpty ? 1 : p.images.length,
                onPageChanged: (i) => setState(() => _imageIndex = i),
                itemBuilder: (_, i) =>
                    NetImage(p.images.isEmpty ? null : p.images[i]),
              ),
              if (p.images.length > 1)
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < p.images.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _imageIndex ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white
                                .withOpacity(i == _imageIndex ? 1 : .6),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                PriceTag(price: price, compareAt: compare, fontSize: 20),
                if (p.colors.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('Cor: ${_color ?? ''}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in p.colors)
                      _OptionChip(
                        label: c,
                        selected: _color == c,
                        enabled: p.variants.any((v) => v.color == c && v.available),
                        onTap: () => setState(() => _color = c),
                      ),
                  ]),
                ],
                const SizedBox(height: 24),
                Text(p.sizes.isNotEmpty ? 'Tamanhos e quantidades' : 'Quantidade',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                if (p.sizes.isNotEmpty)
                  const Text('Escolha quantas peças quer de cada tamanho',
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFEDE7E2)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(children: [
                    for (final tam in (p.sizes.isEmpty ? <String?>[null] : p.sizes))
                      _LinhaTamanho(
                        tamanho: tam,
                        variante: p.findVariant(size: tam, color: _color),
                        quantidade: (() {
                          final v = p.findVariant(size: tam, color: _color);
                          return v == null ? 0 : _qtdDe(v);
                        })(),
                        onMenos: (v) => _mudarQtd(v, -1),
                        onMais: (v) => _mudarQtd(v, 1),
                        ultima: tam == (p.sizes.isEmpty ? null : p.sizes.last),
                      ),
                  ]),
                ),
                if (totalPecas > 0) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    Text('$totalPecas ${totalPecas == 1 ? 'peça' : 'peças'} selecionada${totalPecas == 1 ? '' : 's'}',
                        style: const TextStyle(color: AppColors.muted)),
                    const Spacer(),
                    Text(brl(_totalValor(p)),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  ]),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: soldOut || totalPecas == 0 ? null : () => _addToCart(p),
                  child: Text(soldOut
                      ? 'ESGOTADO'
                      : totalPecas == 0
                          ? 'ESCOLHA AS QUANTIDADES'
                          : 'ADICIONAR $totalPecas ${totalPecas == 1 ? 'PEÇA' : 'PEÇAS'} À SACOLA'),
                ),
                const SizedBox(height: 10),
                                OutlinedButton.icon(
                  onPressed: () => abrirWhatsApp(context,
                      mensagem: 'Olá! Vi no app da Fábrica Estilosa e tenho uma '
                          'dúvida sobre: ${p.name}'),
                  icon: FaIcon(FontAwesomeIcons.whatsapp, size: 18),
                  label: const Text('Tirar dúvida no WhatsApp'),
                ),
                const SizedBox(height: 28),
                const Text('DESCRIÇÃO',
                    style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                const SizedBox(height: 10),
                Text(p.description,
                    style: const TextStyle(height: 1.5, color: Color(0xFF444444))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  const _OptionChip(
      {required this.label,
      required this.selected,
      required this.enabled,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Container(
        constraints: const BoxConstraints(minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.brand : Colors.white,
          border: Border.all(
              color: selected ? AppColors.brand : const Color(0xFFDDD8D2)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected
                ? Colors.white
                : enabled
                    ? AppColors.brand
                    : const Color(0xFFBBBBBB),
            decoration: enabled ? null : TextDecoration.lineThrough,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Uma linha da grade: tamanho, preço e botões − quantidade +.
class _LinhaTamanho extends StatelessWidget {
  final String? tamanho;
  final Variant? variante;
  final int quantidade;
  final void Function(Variant) onMenos;
  final void Function(Variant) onMais;
  final bool ultima;

  const _LinhaTamanho({
    required this.tamanho,
    required this.variante,
    required this.quantidade,
    required this.onMenos,
    required this.onMais,
    required this.ultima,
  });

  @override
  Widget build(BuildContext context) {
    final v = variante;
    final disponivel = v?.available ?? false;
    final ativo = quantidade > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: ativo ? const Color(0xFFC9566A).withOpacity(.06) : null,
        border: ultima
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFEDE7E2))),
      ),
      child: Row(children: [
        if (tamanho != null)
          Container(
            width: 44,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ativo ? const Color(0xFFC9566A) : Colors.white,
              border: Border.all(
                  color: ativo ? const Color(0xFFC9566A) : const Color(0xFFDDD8D2)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              tamanho!,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: !disponivel
                    ? const Color(0xFFBBBBBB)
                    : ativo
                        ? Colors.white
                        : AppColors.brand,
                decoration: disponivel ? null : TextDecoration.lineThrough,
              ),
            ),
          ),
        if (tamanho != null) const SizedBox(width: 12),
        Expanded(
          child: Text(
            disponivel && v != null ? brl(v.price) : 'Esgotado',
            style: TextStyle(
              fontSize: 13,
              color: disponivel ? AppColors.muted : const Color(0xFFBBBBBB),
            ),
          ),
        ),
        if (disponivel && v != null)
          Row(children: [
            _BotaoQtd(
              icone: Icons.remove,
              onTap: quantidade > 0 ? () => onMenos(v) : null,
            ),
            SizedBox(
              width: 36,
              child: Text('$quantidade',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ativo ? const Color(0xFFC9566A) : AppColors.muted,
                  )),
            ),
            _BotaoQtd(icone: Icons.add, onTap: () => onMais(v), destaque: true),
          ]),
      ]),
    );
  }
}

class _BotaoQtd extends StatelessWidget {
  final IconData icone;
  final VoidCallback? onTap;
  final bool destaque;
  const _BotaoQtd({required this.icone, this.onTap, this.destaque = false});

  @override
  Widget build(BuildContext context) {
    final ativo = onTap != null;
    return Material(
      color: destaque && ativo ? const Color(0xFFC9566A) : Colors.white,
      shape: CircleBorder(
        side: BorderSide(
          color: destaque && ativo ? const Color(0xFFC9566A) : const Color(0xFFDDD8D2),
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icone,
            size: 18,
            color: destaque && ativo
                ? Colors.white
                : ativo
                    ? AppColors.brand
                    : const Color(0xFFCCCCCC),
          ),
        ),
      ),
    );
  }
}