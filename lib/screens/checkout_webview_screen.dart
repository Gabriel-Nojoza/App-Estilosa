import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/webview.dart';

import '../core/config.dart';
import '../data/store_repository.dart';

/// Abre o checkout do próprio site dentro do app. Antes, coloca os itens da
/// sacola no carrinho do site e, ao terminar, mostra a página de pagamento.
class CheckoutWebViewScreen extends StatefulWidget {
  final WebViewCheckout checkout;
  const CheckoutWebViewScreen({super.key, required this.checkout});

  @override
  State<CheckoutWebViewScreen> createState() => _CheckoutWebViewScreenState();
}

class _CheckoutWebViewScreenState extends State<CheckoutWebViewScreen> {
  late final WebViewController _controller;
  bool _preparing = true;
  bool _started = false;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    _controller = criarWebView()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('AppBridge', onMessageReceived: (msg) {
        if (msg.message == 'cart-ready') {
          _controller.loadRequest(widget.checkout.checkoutUrl);
        }
      })
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
        onPageStarted: (_) {
          // a cada página nova do checkout, cobre até limpar o topo do site
          if (_started && mounted) setState(() => _preparing = true);
        },
        onPageFinished: (url) async {
          if (!_started) {
            _started = true;
            _fillCart();
          } else {
            await _limparTela();
            await Future.delayed(const Duration(milliseconds: 500));
            await _limparTela();
            if (mounted) setState(() => _preparing = false);
          }
        },
      ));
    _start();
  }

  Future<void> _start() async {
    // Não apagamos os cookies: assim a cliente continua logada (Minha conta).
    // O carrinho antigo é esvaziado em _fillCart antes de colocar os itens.
    // utm_* = o pedido aparece no painel com origem "app_estilosa"
    await _controller.loadRequest(Uri.parse('${AppConfig.storeUrl}/'
        '?utm_source=app_estilosa&utm_medium=app&utm_campaign=app'));
  }

  /// Esvazia o carrinho do site, visita cada link "?add-to-cart=" em
  /// sequência (mesma sessão/cookie) e avisa o app quando terminar.
  void _fillCart() {
    final urls = jsonEncode(
        widget.checkout.prepareUrls.map((u) => u.toString()).toList());
    _controller.runJavaScript('''
      (async () => {
        // 1) Esvazia o carrinho que tiver ficado de uma compra anterior
        try {
          const r = await fetch('/wp-json/wc/store/v1/cart', { credentials: 'include' });
          const nonce = r.headers.get('Nonce') || r.headers.get('X-WC-Store-API-Nonce');
          await fetch('/wp-json/wc/store/v1/cart/items', {
            method: 'DELETE',
            credentials: 'include',
            headers: nonce ? { 'Nonce': nonce } : {},
          });
        } catch (e) {}
        // 2) Coloca os itens da sacola do app
        for (const u of $urls) {
          try { await fetch(u, { credentials: 'include' }); } catch (e) {}
        }
        AppBridge.postMessage('cart-ready');
      })();
    ''');
  }

  /// Esconde, só dentro do app, o topo/rodapé do site, o botão flutuante de
  /// WhatsApp e o aviso de cookies (ficavam por cima do botão "Continuar").
  Future<void> _limparTela() {
    return _controller.runJavaScript(r'''
      (function () {
        const alvo = /(whats|wa-|wa_|joinchat|ctc-|cookie|consent|lgpd|cky-|cmplz)/i;
        const topoSite = 'header, #masthead, .site-header, footer, #colophon, .site-footer,'
          + ' [class*="announce" i], [class*="topbar" i], [class*="top-bar" i],'
          + ' [class*="footer" i]';
        const conteudo = 'main, #main, .site-main, .woocommerce, #content, .entry-content';

        function limpar() {
          // 1) Topo e rodapé do site. Nunca esconde algo com o conteúdo/formulário dentro.
          document.querySelectorAll(topoSite).forEach(function (el) {
            if (el === document.body || el === document.documentElement) return;
            if (el.closest('form')) return; // nada dentro do formulário de compra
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
          document.querySelectorAll('a[href*="wa.me"], a[href*="api.whatsapp"]').forEach(function (a) {
            let el = a;
            for (let i = 0; i < 4 && el; i++, el = el.parentElement) {
              if (getComputedStyle(el).position === 'fixed') {
                el.style.setProperty('display', 'none', 'important');
                break;
              }
            }
          });
        }
        limpar();
        setTimeout(limpar, 800);
        setTimeout(limpar, 2500);
        let espera;
        new MutationObserver(function () {
          clearTimeout(espera);
          espera = setTimeout(limpar, 400);
        }).observe(document.body, { childList: true, subtree: true });
      })();
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FINALIZAR COMPRA'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(value: _progress / 100, minHeight: 2),
              )
            : null,
      ),
      body: Stack(children: [
        WebViewWidget(controller: _controller),
        if (_preparing)
          const ColoredBox(
            color: Colors.white,
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Preparando seu pedido...'),
              ]),
            ),
          ),
      ]),
    );
  }
}