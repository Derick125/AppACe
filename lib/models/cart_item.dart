import 'produto.dart';

/// Item no carrinho local — agrupa produto, tamanho e quantidade selecionados.
class CartItem {
  final Produto produto;
  final String tamanho;
  final int quantidade;

  CartItem({
    required this.produto,
    required this.tamanho,
    this.quantidade = 1,
  });

  /// Subtotal do item: preço unitário × quantidade.
  double get subtotal => produto.preco * quantidade;

  /// Chave única no mapa do carrinho — garante que o mesmo produto em tamanhos
  /// diferentes ocupe entradas separadas.
  String get chave => '${produto.id}_$tamanho';

  CartItem copyWith({Produto? produto, String? tamanho, int? quantidade}) {
    return CartItem(
      produto: produto ?? this.produto,
      tamanho: tamanho ?? this.tamanho,
      quantidade: quantidade ?? this.quantidade,
    );
  }

  /// Serializa para JSON (SharedPreferences).
  /// O `id` do produto é incluído explicitamente pois [Produto.toMap] não o contém.
  Map<String, dynamic> toMap() => {
        'produto': {
          ...produto.toMap(),
          'id': produto.id,
        },
        'tamanho': tamanho,
        'quantidade': quantidade,
      };

  /// Reconstrói um [CartItem] a partir do JSON persistido.
  factory CartItem.fromMap(Map<String, dynamic> map) => CartItem(
        produto: Produto.fromMap(
          map['produto'] as Map<String, dynamic>,
          map['produto']['id'] as String? ?? '',
        ),
        tamanho: map['tamanho'] as String? ?? '',
        quantidade: (map['quantidade'] as num?)?.toInt() ?? 1,
      );
}
