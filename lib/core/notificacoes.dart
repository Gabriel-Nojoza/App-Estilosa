import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../firebase_options.dart';

/// Chamado quando chega notificação com o app fechado ou em segundo plano.
/// (Precisa ficar fora da classe.)
@pragma('vm:entry-point')
Future<void> _recebidaEmSegundoPlano(RemoteMessage mensagem) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// Notificações (Firebase Cloud Messaging).
///
/// Todo celular com o app entra no tópico "todos". No painel do Firebase:
/// Messaging > Nova campanha > Notificações > Destino: Tópico "todos".
/// Em "Opções adicionais > Dados personalizados", a chave `link` abre uma
/// tela do app ao tocar na notificação, por exemplo:
///   /produto/1524            -> um produto (id do produto no site)
///   /catalogo?categoria=27   -> uma categoria (id da categoria no site)
///   /catalogo                -> catálogo completo
class Notificacoes {
  static const topico = 'todos';

  /// Usado para mostrar o aviso quando a notificação chega com o app aberto.
  static final mensageiroKey = GlobalKey<ScaffoldMessengerState>();

  /// true quando o Firebase ligou certo.
  static bool _ativo = false;

  /// Liga o Firebase. Chamar no main(), antes do runApp().
  /// Se der erro ou demorar, o app abre mesmo assim (sem notificações).
  static Future<void> iniciar() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
          .timeout(const Duration(seconds: 5));
      FirebaseMessaging.onBackgroundMessage(_recebidaEmSegundoPlano);
      _ativo = true;
    } catch (e) {
      debugPrint('Firebase não iniciou: $e');
    }
  }

  /// Pede permissão, entra no tópico e trata os toques nas notificações.
  /// Chamar depois que o app já abriu.
  static Future<void> configurar(GoRouter router) async {
    if (!_ativo) return; // Firebase não ligou: segue sem notificações

    try {
      final fm = FirebaseMessaging.instance;

      await fm.requestPermission(alert: true, badge: true, sound: true);

      try {
        await fm.subscribeToTopic(topico);
      } catch (_) {
        // No iPhone isso só funciona depois que a conta Apple estiver configurada.
      }

      // App estava fechado e foi aberto tocando na notificação
      final inicial = await fm.getInitialMessage();
      if (inicial != null) _abrir(router, inicial);

      // App estava em segundo plano e foi aberto tocando na notificação
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _abrir(router, m));

      // App aberto na tela: mostra um aviso dentro do app
      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n == null) return;
        final temLink = (m.data['link'] as String?)?.startsWith('/') ?? false;
        mensageiroKey.currentState?.showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text([n.title, n.body].whereType<String>().join('\n')),
          action: temLink
              ? SnackBarAction(label: 'VER', onPressed: () => _abrir(router, m))
              : null,
        ));
      });
    } catch (e) {
      debugPrint('Notificações não configuradas: $e');
    }
  }

  static void _abrir(GoRouter router, RemoteMessage m) {
    final link = m.data['link'];
    if (link is! String || !link.startsWith('/')) return;
    // Produto abre por cima (com botão voltar); o resto troca de aba.
    if (link.startsWith('/produto/')) {
      router.push(link);
    } else {
      router.go(link);
    }
  }
}