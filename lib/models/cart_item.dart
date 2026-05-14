import 'produto.dart';

class CartItem {
  final Produto produto;
  final String tamanho;
  final int quantidade;

  CartItem({
    required this.produto,
    required this.tamanho,
    this.quantidade = 1,
  });

  double get subtotal => produto.preco * quantidade;

  String get chave => '${produto.id}_$tamanho'; // chave única por produto+tamanho

  CartItem copyWith({
    Produto? produto,
    String? tamanho,
    int? quantidade,
  }) {
    return CartItem(
      produto: produto ?? this.produto,
      tamanho: tamanho ?? this.tamanho,
      quantidade: quantidade ?? this.quantidade,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'produto': produto.toMap(),
      'tamanho': tamanho,
      'quantidade': quantidade,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      produto: Produto.fromMap(map['produto'], map['produto']['id']),
      tamanho: map['tamanho'] ?? '',
      quantidade: map['quantidade']?.toInt() ?? 1,
    );
  }
}
