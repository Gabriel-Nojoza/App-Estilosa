import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Abre uma página do site dentro do app (ex.: "Minha conta").
class SiteWebViewScreen extends StatefulWidget {
  final String titulo;
  final Uri url;
  const SiteWebViewScreen({super.key, required this.titulo, required this.url});

  @override
  State<SiteWebViewScreen> createState() => _SiteWebViewScreenState();
}

class _SiteWebViewScreenState extends State<SiteWebViewScreen> {
  late final WebViewController _controller;
  int _progresso = 0;
  bool _carregando = true; // cobre a página enquanto o topo do site é escondido

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _progresso = p);
        },
        onPageStarted: (_) {
          if (mounted) setState(() => _carregando = true);
        },
        onPageFinished: (_) async {
          await _limparTela();
          // pequena espera para o site terminar de montar a página
          await Future.delayed(const Duration(milliseconds: 500));
          await _limparTela();
          if (mounted) setState(() => _carregando = false);
        },
      ))
      ..loadRequest(widget.url);
  }

  /// Esconde o topo/rodapé do site, o WhatsApp flutuante e o aviso de cookies.
  Future<void> _limparTela() {
    return _controller.runJavaScript(r'''
      (function () {
        const alvo = /(whats|wa-|wa_|joinchat|ctc-|cookie|consent|lgpd|cky-|cmplz)/i;
        const topoSite = 'header, #masthead, .site-header, footer, #colophon, .site-footer,'
          + ' [class*="announce" i], [class*="topbar" i], [class*="top-bar" i],'
          + ' [class*="footer" i]';
        const conteudo = 'main, #main, .site-main, .woocommerce, #content, .entry-content';

        function limpar() {
          // 1) Topo e rodapé do site (dentro do app quem manda é o topo do app).
          //    Nunca esconde algo que tenha o conteúdo da página dentro.
          document.querySelectorAll(topoSite).forEach(function (el) {
            if (el === document.body || el === document.documentElement) return;
            if (el.querySelector(conteudo)) return;
            el.style.setProperty('display', 'none', 'important');
          });
          // 2) Botão flutuante de WhatsApp e aviso de cookies
          document.querySelectorAll('body *').forEach(function (el) {
            const id = (el.id || '') + ' ' + (typeof el.className === 'string' ? el.className : '');
            if (!alvo.test(id)) return;
            const pos = getComputedStyle(el).position;
            if (pos === 'fixed' || pos === 'sticky') el.style.setProperty('display', 'none', 'important');
          });
        }
        limpar();
        setTimeout(limpar, 800);
        setTimeout(limpar, 2500);
      })();
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Botão "voltar" do Android volta a página do site antes de fechar a tela
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          _controller.goBack();
        } else if (context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.titulo),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
          bottom: _progresso < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(2),
                  child: LinearProgressIndicator(value: _progresso / 100, minHeight: 2),
                )
              : null,
        ),
        body: Stack(children: [
          WebViewWidget(controller: _controller),
          if (_carregando)
            const ColoredBox(
              color: Colors.white,
              child: Center(child: CircularProgressIndicator()),
            ),
        ]),
      ),
    );
  }
}