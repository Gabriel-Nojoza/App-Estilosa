import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/theme.dart';

const _verdeWhats = Color(0xFF25D366);

/// Abre a lista de vendedoras para a cliente escolher com quem falar no
/// WhatsApp. [mensagem] já vem escrita na conversa.
Future<void> abrirWhatsApp(BuildContext context, {String? mensagem}) {
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // "puxador" do topo
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0DAD5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Fale com uma vendedora',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Escolha com quem você quer conversar no WhatsApp',
                style: TextStyle(fontSize: 13, color: AppColors.muted)),
            const SizedBox(height: 16),
            for (final v in AppConfig.vendedoras)
              _ItemVendedora(
                vendedora: v,
                onTap: () {
                  Navigator.pop(ctx);
                  final texto = Uri.encodeComponent(mensagem ?? AppConfig.mensagemWhatsapp);
                  launchUrl(
                    Uri.parse('https://wa.me/${v.whatsapp}?text=$texto'),
                    mode: LaunchMode.externalApplication,
                  );
                },
              ),
          ],
        ),
      ),
    ),
  );
}

class _ItemVendedora extends StatelessWidget {
  final Vendedora vendedora;
  final VoidCallback onTap;
  const _ItemVendedora({required this.vendedora, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFFF7F5F3),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: _verdeWhats,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vendedora.nome,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(vendedora.local,
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ),
        ),
      ),
    );
  }
}