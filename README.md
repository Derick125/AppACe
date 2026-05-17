# William Modas — App de Vendas

Aplicativo Flutter para gestão e venda de roupas, com catálogo em tempo real, carrinho de compras, sistema de pedidos, painel administrativo e notificações push.

---

## Tecnologias

| Camada | Tecnologia |
|---|---|
| Framework | Flutter (Dart 3) |
| State management | Riverpod 2.5 (`StreamProvider`, `AsyncNotifier`, `Notifier`) |
| Backend / Auth | Firebase Auth + Cloud Firestore + Firebase Storage |
| Push notifications | Firebase Cloud Messaging (FCM) |
| Segurança local | `flutter_secure_storage` + `encrypt` (AES-256 CBC) |
| UI / Ícones | `lucide_icons`, `cached_network_image`, `shimmer`, `carousel_slider_plus` |
| Persistência local | `shared_preferences` (carrinho e favoritos) |
| Utilitários | `intl`, `image_picker`, `url_launcher`, `uuid` |

---

## Arquitetura

```
lib/
├── main.dart                    # Entry point — Firebase init, ProviderScope
├── firebase_options.dart        # Configuração gerada pelo FlutterFire CLI
│
├── models/                      # Entidades de domínio puras
│   ├── usuario.dart             # AppUser (role: client | admin)
│   ├── produto.dart             # Produto (estoque por tamanho, badges novo/atualizado)
│   ├── pedido.dart              # Pedido + PedidoItem (ciclo de status)
│   ├── cart_item.dart           # Item do carrinho local
│   ├── endereco.dart            # Endereço de entrega
│   ├── avaliacao.dart           # Avaliação de produto (nota + comentário)
│   ├── banner_model.dart        # Banner promocional em gradiente
│   └── banner_ad.dart           # Banner de imagem com ação de navegação
│
├── repositories/
│   └── firebase_repository.dart # Toda comunicação com Firebase (Auth, Firestore, Storage)
│
├── controllers/                 # Lógica de negócio (AsyncNotifier / StateProvider)
│   ├── auth_controller.dart
│   ├── product_controller.dart
│   ├── order_controller.dart
│   ├── cart_controller.dart     # Carrinho persistido via SharedPreferences
│   ├── address_controller.dart
│   └── navigation_controller.dart
│
├── providers/                   # Providers derivados e de estado simples
│   ├── theme_provider.dart      # Tema claro/escuro (persiste entre sessões)
│   ├── favorites_provider.dart  # Favoritos locais (Set<String> de IDs)
│   ├── coupon_provider.dart     # Validação e aplicação de cupons
│   ├── catalog_filter_provider.dart
│   ├── banners_provider.dart
│   ├── banner_ads_provider.dart
│   └── shared_prefs_provider.dart
│
├── services/
│   ├── notification_service.dart   # FCM — permissões, tópicos, foreground/background
│   ├── encryption_service.dart     # AES-256 CBC para dados sensíveis
│   └── secure_storage_service.dart # Keychain/EncryptedSharedPreferences
│
├── utils/
│   ├── app_theme.dart           # Design tokens (AppColors, AppSpacing, AppRadius, AppTextStyles)
│   ├── app_alerts.dart          # SnackBars padronizados
│   ├── constants.dart           # WhatsApp da loja, código de cadastro admin
│   ├── responsive.dart          # Breakpoints e helpers de layout responsivo
│   └── shipping_calculator.dart # Tabela de frete por bairro
│
├── views/                       # Telas (UI)
│   ├── splash_view.dart
│   ├── login_view.dart
│   ├── register_view.dart
│   ├── main_layout.dart         # Bottom navigation (Catálogo / Carrinho / Conta)
│   ├── catalog_view.dart
│   ├── product_details_view.dart
│   ├── cart_view.dart
│   ├── wishlist_view.dart
│   ├── account_view.dart
│   ├── management_view.dart     # Painel admin (Produtos, Pedidos, Dashboard, Cupons, Banners)
│   ├── account_sections/        # Pedidos do cliente, endereços, ajuda, sobre
│   └── widgets/                 # Componentes reutilizáveis
│       ├── product_card.dart
│       ├── status_badge.dart
│       ├── banner_carousel.dart
│       ├── app_drawer.dart
│       └── product_search_delegate.dart
│
└── tools/
    └── seed_data.dart           # Popula o Firestore com dados de teste (apenas dev)
```

---

## Funcionalidades

### Cliente
- Catálogo com filtro por categoria, gênero e busca em tempo real
- Detalhes do produto com galeria, avaliações e seleção de tamanho
- Carrinho persistido localmente (sobrevive ao fechamento do app)
- Favoritos locais
- Checkout com seleção de endereço, forma de pagamento e cupom de desconto
- Cálculo de frete automático por bairro
- Histórico de pedidos com rastreamento de status
- Notificações push (FCM) para promoções

### Administrador
- Acesso via código de cadastro exclusivo (`STITCH2026`)
- CRUD completo de produtos com upload de imagens
- Gerenciamento de pedidos com atualização de status em tempo real
- Dashboard com filtros de período (hoje / 7 dias / 30 dias / total):
  - Grid de 4 métricas: pedidos, faturamento líquido, ticket médio, frete arrecadado
  - Distribuição de pedidos por status
  - Distribuição por forma de pagamento (PIX, crédito, débito, dinheiro)
  - Top 5 produtos mais vendidos com thumbnail, receita e quantidade
  - Últimos pedidos
- Gerenciamento de cupons (criar, ativar/desativar, excluir)
- Gerenciamento de banners (imagem com ação ou gradiente promocional)

---

## Como rodar

### Pré-requisitos
- Flutter SDK >= 3.10
- Projeto Firebase configurado (Auth, Firestore, Storage, FCM)
- Arquivo `lib/firebase_options.dart` gerado pelo FlutterFire CLI

### Passos

```bash
# 1. Clone o repositório
git clone <url-do-repositorio>

# 2. Instale as dependências
flutter pub get

# 3. Execute
flutter run
```

### Variáveis de ambiente (opcional)

A chave de criptografia AES-256 pode ser fornecida em tempo de compilação:

```bash
flutter run --dart-define=ENCRYPTION_KEY=SuaChaveDe32Caracteres!!
```

Se não fornecida, usa a chave padrão de desenvolvimento definida em `encryption_service.dart`.

---

## Estrutura do Firestore

| Coleção | Descrição |
|---|---|
| `users/{uid}` | Perfil do usuário (nome, email, role, telefone, fcmToken) |
| `users/{uid}/enderecos` | Endereços de entrega do usuário |
| `produtos` | Catálogo (nome, preço, estoqueTamanhos, categoria, etc.) |
| `produtos/{id}/avaliacoes` | Avaliações por produto (1 por usuário) |
| `pedidos` | Todos os pedidos (itens, total, status, metodoPagamento) |
| `cupons` | Cupons de desconto (código, desconto%, ativo) |
| `banners` | Banners em gradiente ordenados por campo `ordem` |
| `banner_ads` | Banners de imagem com ação de navegação |
