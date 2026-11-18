import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../state/cart.dart';

/// Cores da barra de baixo. Troque aqui se quiser outro tom.
const _corSelecionada = Color(0xFFC9566A); // rosa forte
const _corNormal = Color(0xFF3A3535); // cinza escuro

/// Barra inferior flutuante: Início, Buscar, Favoritos, Sacola.
class AppShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const AppShell({super.key, required this.shell});

  static const _itens = [
    (Icons.home_outlined, 'Início'),
    (Icons.search, 'Buscar'),
    (Icons.favorite_border, 'Favoritos'),
    (Icons.shopping_bag_outlined, 'Sacola'),
  ];

  @override
  Widget build(BuildContext context) {
    final qtdSacola = context.watch<CartController>().count;

    return Scaffold(
      body: shell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Container(
            height: 74,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 20,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < _itens.length; i++)
                  Expanded(
                    child: _ItemBarra(
                      icone: _itens[i].$1,
                      texto: _itens[i].$2,
                      selecionado: shell.currentIndex == i,
                      contador: i == 3 ? qtdSacola : 0,
                      onTap: () => shell.goBranch(
                        i,
                        initialLocation: i == shell.currentIndex,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemBarra extends StatelessWidget {
  final IconData icone;
  final String texto;
  final bool selecionado;
  final int contador;
  final VoidCallback onTap;

  const _ItemBarra({
    required this.icone,
    required this.texto,
    required this.selecionado,
    required this.contador,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cor = selecionado ? _corSelecionada : _corNormal;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Bolinha que indica a aba ativa
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: selecionado ? _corSelecionada : Colors.transparent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 4),
          Badge(
            isLabelVisible: contador > 0,
            label: Text('$contador'),
            backgroundColor: _corSelecionada,
            child: Icon(icone, size: 26, color: cor),
          ),
          const SizedBox(height: 4),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontSize: 11,
              color: cor,
              fontWeight: selecionado ? FontWeight.w600 : FontWeight.w500,
            ),
            child: Text(texto),
          ),
        ],
      ),
    );
  }
}