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
import 'checkout_webview_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _checkingOut = false;

  Future<void> _checkout() async {
    final repo = context.read<StoreRepository>();
    final cart = context.read<CartController>();
    final messenger = ScaffoldMessenger.of(context);

    CheckoutContact? contact;
    if (repo.needsContactForCheckout) {
      contact = await showModalBottomSheet<CheckoutContact>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const _ContactSheet(),
      );
      if (contact == null) return;
    }

    setState(() => _checkingOut = true);
    try {
      final result = await repo.createCheckout(cart.items, contact: contact);
      if (!mounted) return;
      // Pagamento, frete e nota fiscal ficam no checkout da própria loja.
      switch (result) {
        case ExternalCheckout(:final url):
          await launchUrl(url, mode: LaunchMode.inAppBrowserView);
        case WebViewCheckout checkout:
          await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => CheckoutWebViewScreen(checkout: checkout),
          ));
        case null:
          await _checkoutWhatsapp(cart);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text('$e'),
        action: SnackBarAction(
            label: 'WHATSAPP', onPressed: () => _checkoutWhatsapp(cart)),
      ));
    } finally {
      if (mounted) setState(() => _checkingOut = false);
    }
  }

  Future<void> _checkoutWhatsapp(CartController cart) => launchUrl(
        Uri.parse('https://wa.me/${AppConfig.whatsapp}'
            '?text=${Uri.encodeComponent(cart.whatsappMessage())}'),
        mode: LaunchMode.externalApplication,
      );

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();

    return Scaffold(
      appBar: AppBar(title: Text('SACOLA${cart.isEmpty ? '' : ' (${cart.count})'}')),
      body: cart.isEmpty
          ? EmptyView(
              icon: Icons.shopping_bag_outlined,
              title: 'Sua sacola está vazia',
              subtitle: 'Que tal dar uma olhada nas novidades?',
              action: FilledButton(
                  onPressed: () => context.go('/catalogo'),
                  child: const Text('VER PRODUTOS')),
            )
          : Column(children: [
              if (AppConfig.freeShippingFrom > 0) _FreeShippingBar(cart: cart),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: cart.items.length,
                  separatorBuilder: (_, __) => const Divider(height: 32),
                  itemBuilder: (_, i) => _CartLine(item: cart.items[i]),
                ),
              ),
              _Summary(
                cart: cart,
                loading: _checkingOut,
                onCheckout: _checkout,
              ),
            ]),
    );
  }
}

class _FreeShippingBar extends StatelessWidget {
  final CartController cart;
  const _FreeShippingBar({required this.cart});

  @override
  Widget build(BuildContext context) {
    final missing = cart.missingForFreeShipping;
    final progress = (cart.subtotal / AppConfig.freeShippingFrom).clamp(0.0, 1.0);
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          missing > 0
              ? 'Faltam ${brl(missing)} para FRETE GRÁTIS'
              : 'Você ganhou FRETE GRÁTIS!',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress,
          minHeight: 4,
          color: AppColors.accent,
          backgroundColor: const Color(0xFFEDE9E4),
        ),
      ]),
    );
  }
}

class _CartLine extends StatelessWidget {
  final CartItem item;
  const _CartLine({required this.item});

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartController>();
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GestureDetector(
        onTap: () =>
            context.push('/produto/${Uri.encodeComponent(item.product.id)}'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
              width: 84, height: 112, child: NetImage(item.product.images.firstOrNull)),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.product.name,
              style: const TextStyle(fontWeight: FontWeight.w500)),
          if (item.variant.label.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(item.variant.label,
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ],
          const SizedBox(height: 8),
          Text(brl(item.total), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            _QtyButton(
                icon: Icons.remove,
                onTap: () => cart.setQuantity(item, item.quantity - 1)),
            SizedBox(
                width: 36,
                child: Text('${item.quantity}', textAlign: TextAlign.center)),
            _QtyButton(
                icon: Icons.add,
                onTap: item.quantity < item.variant.stock
                    ? () => cart.setQuantity(item, item.quantity + 1)
                    : null),
            const Spacer(),
            IconButton(
              tooltip: 'Remover',
              onPressed: () => cart.remove(item),
              icon: const Icon(Icons.delete_outline, color: AppColors.muted),
            ),
          ]),
        ]),
      ),
    ]);
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _QtyButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFDDD8D2)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(icon, size: 16, color: onTap == null ? AppColors.muted : null),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final CartController cart;
  final bool loading;
  final VoidCallback onCheckout;
  const _Summary(
      {required this.cart, required this.loading, required this.onCheckout});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 12)],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Text('Subtotal', style: TextStyle(color: AppColors.muted)),
            const Spacer(),
            Text(brl(cart.subtotal),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Frete e cupom calculados no checkout',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: loading ? null : onCheckout,
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('FINALIZAR COMPRA'),
          ),
        ]),
      ),
    );
  }
}

class _ContactSheet extends StatefulWidget {
  const _ContactSheet();

  @override
  State<_ContactSheet> createState() => _ContactSheetState();
}

class _ContactSheetState extends State<_ContactSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Seus dados',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Para gerar seu pedido na loja',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 20),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nome completo'),
            validator: (v) =>
                (v ?? '').trim().contains(' ') ? null : 'Informe nome e sobrenome',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'E-mail'),
            validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v ?? '')
                ? null
                : 'E-mail inválido',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'WhatsApp (com DDD)'),
            validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length >= 10
                ? null
                : 'Telefone inválido',
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.pop(
                context,
                CheckoutContact(
                  name: _name.text.trim(),
                  email: _email.text.trim(),
                  phone: _phone.text.replaceAll(RegExp(r'\D'), ''),
                ),
              );
            },
            child: const Text('CONTINUAR PARA PAGAMENTO'),
          ),
        ]),
      ),
    );
  }
}
