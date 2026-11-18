import 'package:flutter/material.dart';

/// Tela de abertura do app: logo "Estilosa Moda Íntima" no centro, fundo
/// branco. Some sozinha depois de [duracao]; se a cliente tocar, pula direto.
class Abertura extends StatefulWidget {
  final Widget child;
  const Abertura({super.key, required this.child});

  static const imagem = AssetImage('assets/images/logo_nome.png');
  static const duracao = Duration(milliseconds: 1800);
  static const corFundo = Colors.white;

  @override
  State<Abertura> createState() => _AberturaState();
}

class _AberturaState extends State<Abertura> {
  bool _visivel = true; // controla o "sumir" suave
  bool _removida = false; // tira a imagem da tela depois que sumiu

  @override
  void initState() {
    super.initState();
    Future.delayed(Abertura.duracao, _esconder);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // carrega a imagem antes, para não "piscar" ao abrir
    precacheImage(Abertura.imagem, context);
  }

  void _esconder() {
    if (mounted && _visivel) setState(() => _visivel = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      widget.child,
      if (!_removida)
        IgnorePointer(
          ignoring: !_visivel,
          child: AnimatedOpacity(
            opacity: _visivel ? 1 : 0,
            duration: const Duration(milliseconds: 500),
            onEnd: () {
              if (!_visivel && mounted) setState(() => _removida = true);
            },
            child: GestureDetector(
              onTap: _esconder,
              child: ColoredBox(
                color: Abertura.corFundo,
                child: Center(
                  child: FractionallySizedBox(
                    widthFactor: 0.75, // logo ocupa 75% da largura da tela
                    child: const Image(image: Abertura.imagem),
                  ),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}