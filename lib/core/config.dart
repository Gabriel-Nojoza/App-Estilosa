/// Configuração central do app.
///
/// Os valores podem ser passados na build, sem mexer no código:
///   flutter run --dart-define=STORE_PLATFORM=shopify \
///               --dart-define=SHOPIFY_DOMAIN=fabricaestilosa.myshopify.com \
///               --dart-define=SHOPIFY_TOKEN=xxxx
enum StorePlatform { mock, woocommerce, nuvemshop, shopify }

class AppConfig {
  static const storeName = 'Fábrica Estilosa';
  static const storeUrl = 'https://www.fabricaestilosa.com.br';

  /// woocommerce (site atual) | mock (dados de exemplo) | nuvemshop | shopify
  static const _platform =
      String.fromEnvironment('STORE_PLATFORM', defaultValue: 'woocommerce');

  static StorePlatform get platform => switch (_platform) {
        'nuvemshop' => StorePlatform.nuvemshop,
        'shopify' => StorePlatform.shopify,
        'mock' => StorePlatform.mock,
        _ => StorePlatform.woocommerce,
      };

  /// Página "Finalizar compra" do WooCommerce. Em pt-BR o padrão é
  /// /finalizar-compra/ — confira em WooCommerce > Configurações > Avançado.
  static const wooCheckoutPath = String.fromEnvironment('WOO_CHECKOUT_PATH',
      defaultValue: '/finalizar-compra/');

  /// Faixa no topo do app (a mesma do site).
  static const announcement = 'Atacado direto da fábrica';

  // Shopify Storefront API: o token de Storefront é público por design,
  // pode ficar no app.
  static const shopifyDomain = String.fromEnvironment('SHOPIFY_DOMAIN');
  static const shopifyToken = String.fromEnvironment('SHOPIFY_TOKEN');
  static const shopifyApiVersion = '2025-01';

  // Nuvemshop: o token da API é de ADMIN, então NUNCA vai no app.
  // O app fala com o proxy em /server (rodando na sua VPS), que guarda o token.
  static const nuvemshopProxyUrl = String.fromEnvironment(
    'NUVEMSHOP_PROXY_URL',
    defaultValue: 'https://api.seudominio.com.br/loja',
  );

  /// Vendedoras que atendem pelo WhatsApp (só números, com 55 + DDD).
  /// A cliente escolhe com quem falar. Para mudar, edite esta lista.
  static const vendedoras = [
    Vendedora(nome: 'Lara Thames', local: 'Fábrica', whatsapp: '5585997505912'),
    Vendedora(nome: 'Mary Vieira', local: 'Fábrica', whatsapp: '5585991175833'),
    Vendedora(nome: 'Rayane', local: 'Loja B. Gia', whatsapp: '558585890490'),
    Vendedora(nome: 'Erinalva', local: 'Polo José Avelino', whatsapp: '5585989079331'),
  ];

  /// Mensagem que já vem escrita quando a cliente abre o WhatsApp.
  static const mensagemWhatsapp =
      'Olá! Estou entrando em contato pelo app da Fábrica Estilosa.';

  /// WhatsApp principal (o primeiro da lista). Usado só como alternativa.
  static String get whatsapp => vendedoras.first.whatsapp;

  static const instagram = 'https://www.instagram.com/estilosaoficial_/';

  /// Valor mínimo para frete grátis (mostrado na sacola). 0 desativa.
  /// Desativado até a loja confirmar a regra.
  static const freeShippingFrom = 0.0;
}

class Vendedora {
  final String nome;
  final String local;
  final String whatsapp;
  const Vendedora({required this.nome, required this.local, required this.whatsapp});
}