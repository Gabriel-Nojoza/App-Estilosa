import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../data/store_repository.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import '../widgets/whatsapp_vendedoras.dart';
import 'site_webview_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<(List<Category>, List<Product>)> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final repo = context.read<StoreRepository>();
    _future = Future.wait([repo.getCategories(), repo.getFeatured()])
        .then((r) => (r[0] as List<Category>, r[1] as List<Product>));
  }

  void _openCategory(Category c) => context.go(
      Uri(path: '/catalogo', queryParameters: {'categoria': c.id, 'titulo': c.name})
          .toString());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppConfig.storeName.toUpperCase(),
            style: const TextStyle(letterSpacing: 4, fontWeight: FontWeight.w700)),
        actions: [
          // Minha conta (abre a página de conta do site)
          IconButton(
            tooltip: 'Minha conta',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.accent.withOpacity(.12),
            ),
            icon: const Icon(Icons.person_outline, color: AppColors.accent, size: 24),
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (_) => SiteWebViewScreen(
                  titulo: 'MINHA CONTA',
                  url: Uri.parse('${AppConfig.storeUrl}/minha-conta/'),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // WhatsApp da loja
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Falar no WhatsApp',
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF25D366).withOpacity(.12),
              ),
              icon: FaIcon(FontAwesomeIcons.whatsapp,
                  color: Color(0xFF1EBE5A), size: 22),
              onPressed: () => abrirWhatsApp(context),
            ),
          ),
        ],
      ),
      body: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(
                error: snap.error!, onRetry: () => setState(_load));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (categories, featured) = snap.data!;
          return RefreshIndicator(
            onRefresh: () async {
              setState(_load);
              await _future;
            },
            child: ListView(
              children: [
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: GestureDetector(
                    onTap: () => context.go('/catalogo'),
                    child: const AbsorbPointer(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'O que você procura?',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                  ),
                ),
                // Selo "Atacado direto da fábrica" (antes era a faixa rosa)
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.accent),
                      SizedBox(width: 6),
                      Text(AppConfig.announcement,
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
                _Banner(onTap: () => context.go('/catalogo')),
                if (categories.isNotEmpty) ...[
                  const _SectionTitle('Categorias'),
                  SizedBox(
                    height: 112,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (_, i) {
                        final c = categories[i];
                        return GestureDetector(
                          onTap: () => _openCategory(c),
                          child: SizedBox(
                            width: 76,
                            child: Column(children: [
                              ClipOval(
                                child: SizedBox(
                                    width: 72, height: 72, child: NetImage(c.imageUrl)),
                              ),
                              const SizedBox(height: 8),
                              Text(c.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12)),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                _SectionTitle('Novidades',
                    action: TextButton(
                        onPressed: () => context.go('/catalogo'),
                        child: const Text('Ver tudo'))),
                ProductGrid(products: featured.take(8).toList(), shrinkWrap: true),
                const _ContactFooter(),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final VoidCallback onTap;
  const _Banner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        height: 180,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(6)),
        child: Stack(fit: StackFit.expand, children: [
          // Troque pela imagem da campanha atual (ou busque de um CMS/n8n).
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.blush, AppColors.accent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('LINGERIE FEITA PARA\nQUEM AMA CONFORTO',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2)),
                SizedBox(height: 4),
                Text('Confira a nova coleção',
                    style: TextStyle(color: Colors.white, fontSize: 13)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final Widget? action;
  const _SectionTitle(this.title, {this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 8, 12),
      child: Row(children: [
        Text(title.toUpperCase(),
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
        const Spacer(),
        if (action != null) action!,
      ]),
    );
  }
}

class _ContactFooter extends StatelessWidget {
  const _ContactFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Column(children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.accent.withOpacity(.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.support_agent, color: AppColors.accent, size: 26),
        ),
        const SizedBox(height: 12),
        const Text('Precisa de ajuda?',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Tire dúvidas sobre tamanhos, pedidos e compras no atacado',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4)),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(
            child: _BotaoRede(
              icone: FontAwesomeIcons.whatsapp,
              texto: 'WhatsApp',
              cores: const [Color(0xFF25D366), Color(0xFF1EBE5A)],
              onTap: () => abrirWhatsApp(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _BotaoRede(
              icone: FontAwesomeIcons.instagram,
              texto: 'Instagram',
              cores: const [Color(0xFFF58529), Color(0xFFDD2A7B), Color(0xFF8134AF)],
              onTap: () => launchUrl(Uri.parse(AppConfig.instagram),
                  mode: LaunchMode.externalApplication),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _BotaoRede extends StatelessWidget {
  final FaIconData icone;
  final String texto;
  final List<Color> cores;
  final VoidCallback onTap;

  const _BotaoRede({
    required this.icone,
    required this.texto,
    required this.cores,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: cores),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(icone, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(texto,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}