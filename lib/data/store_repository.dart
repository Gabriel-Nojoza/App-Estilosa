import '../core/config.dart';
import '../models/models.dart';
import 'mock_repository.dart';
import 'nuvemshop_repository.dart';
import 'shopify_repository.dart';
import 'woocommerce_repository.dart';

/// Contrato que toda plataforma de e-commerce precisa cumprir.
/// As telas só conhecem esta interface, então trocar de Nuvemshop para
/// Shopify (ou outra) é só criar um novo adaptador.
abstract class StoreRepository {
  Future<List<Category>> getCategories();

  Future<List<Product>> getProducts({
    String? categoryId,
    String? query,
    ProductSort sort = ProductSort.relevance,
    int page = 1,
  });

  Future<List<Product>> getFeatured();

  Future<Product?> getProduct(String id);

  /// Prepara o checkout da própria loja (pagamento, frete e nota ficam por
  /// conta da plataforma). Retorna null se a plataforma não suportar, e aí o
  /// app oferece o fechamento pelo WhatsApp.
  Future<CheckoutResult?> createCheckout(List<CartItem> items,
      {CheckoutContact? contact});

  /// Se true, o app pede nome/e-mail antes de gerar o checkout.
  bool get needsContactForCheckout => false;

  static StoreRepository create() => switch (AppConfig.platform) {
        StorePlatform.woocommerce => WooCommerceRepository(),
        StorePlatform.shopify => ShopifyRepository(),
        StorePlatform.nuvemshop => NuvemshopRepository(),
        StorePlatform.mock => MockRepository(),
      };
}

sealed class CheckoutResult {
  const CheckoutResult();
}

/// A plataforma devolve um link pronto de pagamento (Shopify, Nuvemshop).
class ExternalCheckout extends CheckoutResult {
  final Uri url;
  const ExternalCheckout(this.url);
}

/// O app abre o site num navegador interno, monta o carrinho visitando
/// [prepareUrls] e então vai para [checkoutUrl] (WooCommerce).
class WebViewCheckout extends CheckoutResult {
  final List<Uri> prepareUrls;
  final Uri checkoutUrl;
  const WebViewCheckout({required this.prepareUrls, required this.checkoutUrl});
}

class StoreException implements Exception {
  final String message;
  StoreException(this.message);
  @override
  String toString() => message;
}
