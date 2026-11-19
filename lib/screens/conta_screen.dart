import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import 'site_webview_screen.dart';

/// Tela "Conta": Minha conta, privacidade, sobre o app e excluir conta.
/// (A Apple exige "Excluir minha conta" e "Política de privacidade" no app.)
class ContaScreen extends StatelessWidget {
  const ContaScreen({super.key});

  static const versao = '1.0.0';
  static const rosa = Color(0xFFC9566A);
  static final privacidadeUrl =
      Uri.parse('${AppConfig.storeUrl}/politica-de-privacidade/');

  void _abrirSite(BuildContext context, String titulo, Uri url) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SiteWebViewScreen(titulo: titulo, url: url),
    ));
  }

  Future<void> _excluirConta(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir minha conta'),
        content: const Text(
          'Sua conta e seus dados pessoais serão apagados da loja. '
          'Pedidos já feitos ficam guardados apenas pelo tempo exigido por lei '
          '(notas fiscais).\n\n'
          'Vamos abrir o WhatsApp com o pedido de exclusão já escrito. '
          'É só enviar a mensagem que a loja confirma a exclusão.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    final texto = Uri.encodeComponent(
      'Olá! Quero EXCLUIR minha conta da loja ${AppConfig.storeName} '
      '(app e site) e meus dados pessoais.\n'
      'E-mail da conta: ',
    );
    await launchUrl(
      Uri.parse('https://wa.me/${AppConfig.whatsapp}?text=$texto'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('CONTA',
            style: TextStyle(fontSize: 15, letterSpacing: 2)),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _Item(
            icone: Icons.person_outline,
            titulo: 'Minha conta',
            subtitulo: 'Entrar, cadastro e meus pedidos',
            onTap: () => _abrirSite(context, 'MINHA CONTA',
                Uri.parse('${AppConfig.storeUrl}/minha-conta/')),
          ),
          _Item(
            icone: Icons.privacy_tip_outlined,
            titulo: 'Política de privacidade',
            onTap: () =>
                _abrirSite(context, 'PRIVACIDADE', privacidadeUrl),
          ),
          _Item(
            icone: Icons.info_outline,
            titulo: 'Sobre o app',
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Estilosa Moda Íntima',
              applicationVersion: 'Versão $versao',
              applicationLegalese:
                  'Atacado direto da fábrica.\n${AppConfig.storeUrl}\n\n'
                  'Desenvolvido por Fortech.',
            ),
          ),
          const Divider(height: 32),
          _Item(
            icone: Icons.delete_outline,
            titulo: 'Excluir minha conta',
            cor: Colors.red,
            onTap: () => _excluirConta(context),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text('Versão $versao',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String? subtitulo;
  final Color? cor;
  final VoidCallback onTap;

  const _Item({
    required this.icone,
    required this.titulo,
    this.subtitulo,
    this.cor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = cor ?? ContaScreen.rosa;
    return ListTile(
      leading: Icon(icone, color: c),
      title: Text(titulo,
          style: TextStyle(color: cor, fontWeight: FontWeight.w500)),
      subtitle: subtitulo == null ? null : Text(subtitulo!),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }
}