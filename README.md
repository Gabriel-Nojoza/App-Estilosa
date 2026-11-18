# App Fábrica Estilosa (iOS + Android)

App nativo em Flutter que se conecta à loja que já existe em
fabricaestilosa.com.br (WooCommerce). Produtos, estoque, pagamento e pedidos continuam no
painel atual da loja, então ninguém precisa cadastrar nada de novo.

## O que o MVP tem
- **Início**: banner, categorias, novidades, contato por WhatsApp e Instagram
- **Buscar**: busca, filtro por categoria, ordenação e paginação infinita
- **Produto**: galeria, cor e tamanho (bloqueia o que estiver sem estoque),
  preço com desconto, botão "tirar dúvida no WhatsApp"
- **Favoritos**: ficam salvos no aparelho
- **Sacola**: quantidades, barra de frete grátis e finalização da compra
- **Checkout**: abre a página "Finalizar compra" do próprio site dentro do app,
  com os itens da sacola já no carrinho. Frete, cupom e pagamento são os do site.

## Rodar
```bash
bash setup.sh          # gera android/ e ios/ e aplica as permissões (uma vez só)
flutter run            # já puxa os produtos reais do site (WooCommerce)
flutter run --dart-define=STORE_PLATFORM=mock   # produtos de exemplo, offline
```

O catálogo vem da Store API pública do WooCommerce
(`/wp-json/wc/store/v1/products`): não precisa de chave nem de servidor.
Se a página de checkout do site não for `/finalizar-compra/`, passe
`--dart-define=WOO_CHECKOUT_PATH=/checkout/`.

Limitações conhecidas:
- A listagem pública não traz estoque por variação. O app bloqueia só o produto
  inteiro quando ele está esgotado, e o site barra a variação esgotada no checkout.

## Outras plataformas (se a loja migrar)

**Shopify** (o token de Storefront é público, pode ir no app):
```bash
flutter run --dart-define=STORE_PLATFORM=shopify \
  --dart-define=SHOPIFY_DOMAIN=loja.myshopify.com \
  --dart-define=SHOPIFY_TOKEN=xxxx
```

**Nuvemshop** (o token é de admin, então fica no servidor):
```bash
# na VPS
NUVEMSHOP_STORE_ID=123 NUVEMSHOP_TOKEN=xxx pm2 start server/nuvemshop-proxy.js --name fe-proxy
# nginx: https://api.seudominio.com.br/loja -> localhost:3333/loja

# no app
flutter run --dart-define=STORE_PLATFORM=nuvemshop \
  --dart-define=NUVEMSHOP_PROXY_URL=https://api.seudominio.com.br/loja
```
O token sai de um app criado no Portal de Parceiros da Nuvemshop, com
permissão de leitura de produtos e escrita de pedidos, instalado na loja.

**Outra plataforma** (Tray, Loja Integrada, WooCommerce, VTEX): crie
`lib/data/<plataforma>_repository.dart` estendendo `StoreRepository` e
registre em `StoreRepository.create()`. As telas não mudam.

Ajuste também em `lib/core/config.dart`: WhatsApp, Instagram e o valor
do frete grátis. As cores ficam em `lib/core/theme.dart`.

## Publicar
- Ícone: `assets/images/icon.png` (1024x1024) e `dart run flutter_launcher_icons`
- Android: `flutter build appbundle --dart-define=...` e envie pelo Play Console
  (conta de desenvolvedor: US$ 25, pagamento único)
- iOS: precisa de um Mac com Xcode. `flutter build ipa --dart-define=...` e envie
  pelo Transporter (Apple Developer: US$ 99 por ano). O ideal é a conta ser
  no CNPJ da loja.
- As duas lojas pedem uma URL de política de privacidade.

## Próximos passos sugeridos
- Push notifications (Firebase Cloud Messaging) para lançamentos e carrinho abandonado
- Login do cliente e histórico de pedidos
- Banners editáveis vindos de uma planilha, do n8n ou de um CMS
