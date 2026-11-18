import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/notificacoes.dart';
import 'core/theme.dart';
import 'data/store_repository.dart';
import 'screens/cart_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/product_screen.dart';
import 'screens/shell.dart';
import 'state/cart.dart';
import 'widgets/abertura.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Notificacoes.iniciar();
  final favorites = FavoritesController();
  await favorites.load();

  runApp(MultiProvider(
    providers: [
      Provider<StoreRepository>(create: (_) => StoreRepository.create()),
      ChangeNotifierProvider(create: (_) => CartController()),
      ChangeNotifierProvider.value(value: favorites),
    ],
    child: const FabricaEstilosaApp(),
  ));

  // Depois que o app abriu: pede permissão e prepara as notificações
  WidgetsBinding.instance.addPostFrameCallback((_) => Notificacoes.configurar(_router));
}

final _router = GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/catalogo',
            builder: (_, state) => CatalogScreen(
              key: ValueKey(state.uri.toString()),
              categoryId: state.uri.queryParameters['categoria'],
              title: state.uri.queryParameters['titulo'],
            ),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/favoritos', builder: (_, __) => const FavoritesScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/sacola', builder: (_, __) => const CartScreen()),
        ]),
      ],
    ),
    GoRoute(
      path: '/produto/:id',
      builder: (_, state) =>
          ProductScreen(productId: Uri.decodeComponent(state.pathParameters['id']!)),
    ),
  ],
);

class FabricaEstilosaApp extends StatelessWidget {
  const FabricaEstilosaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConfig.storeName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: _router,
      scaffoldMessengerKey: Notificacoes.mensageiroKey,
      // imagem de abertura por cima do app nos primeiros segundos
      builder: (context, child) => Abertura(child: child!),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}