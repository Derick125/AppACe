import 'package:cloud_firestore/cloud_firestore.dart';

/// Item individual dentro de um pedido — produto, tamanho e quantidade comprados.
class PedidoItem {
  final String produtoId;
  final String produtoNome;
  final String imagemUrl;
  final String tamanho;
  final int quantidade;
  final double precoUnitario;

  PedidoItem({
    required this.produtoId,
    required this.produtoNome,
    required this.imagemUrl,
    required this.tamanho,
    required this.quantidade,
    required this.precoUnitario,
  });

  /// Total do item: preço unitário × quantidade.
  double get subtotal => precoUnitario * quantidade;

  Map<String, dynamic> toMap() => {
        'produtoId': produtoId,
        'produtoNome': produtoNome,
        'imagemUrl': imagemUrl,
        'tamanho': tamanho,
        'quantidade': quantidade,
        'precoUnitario': precoUnitario,
      };

  factory PedidoItem.fromMap(Map<String, dynamic> map) => PedidoItem(
        produtoId: map['produtoId'] ?? '',
        produtoNome: map['produtoNome'] ?? '',
        imagemUrl: map['imagemUrl'] ?? '',
        tamanho: map['tamanho'] ?? '',
        quantidade: (map['quantidade'] as num?)?.toInt() ?? 1,
        precoUnitario: (map['precoUnitario'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Representa um pedido realizado por um cliente.
///
/// O campo [status] segue o ciclo:
/// `pendente` → `confirmado` → `em_preparo` → `enviado` → `entregue`
/// (ou `cancelado` a qualquer momento pelo admin).
class Pedido {
  final String id;
  final String userId;
  final String userNome;
  final String userEmail;
  final List<PedidoItem> itens;

  /// Valor total já incluindo o frete.
  final double total;

  /// Status atual: pendente | confirmado | em_preparo | enviado | entregue | cancelado
  final String status;

  final DateTime dataCriacao;
  final String observacoes;
  final String enderecoEntrega;
  final double valorFrete;

  /// Forma de pagamento: 'pix' | 'credito' | 'debito' | 'dinheiro'
  final String metodoPagamento;

  Pedido({
    required this.id,
    required this.userId,
    required this.userNome,
    required this.userEmail,
    required this.itens,
    required this.total,
    required this.status,
    required this.dataCriacao,
    this.observacoes = '',
    this.enderecoEntrega = '',
    this.valorFrete = 0.0,
    this.metodoPagamento = 'pix',
  });

  /// Rótulo legível do [status] em português para exibição na UI.
  String get statusLabel {
    switch (status) {
      case 'confirmado': return 'Confirmado';
      case 'em_preparo': return 'Em Preparo';
      case 'enviado':    return 'Enviado';
      case 'entregue':   return 'Entregue';
      case 'cancelado':  return 'Cancelado';
      default:           return 'Aguardando';
    }
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'userNome': userNome,
        'userEmail': userEmail,
        'itens': itens.map((i) => i.toMap()).toList(),
        'total': total,
        'status': status,
        'dataCriacao': FieldValue.serverTimestamp(),
        'observacoes': observacoes,
        'enderecoEntrega': enderecoEntrega,
        'valorFrete': valorFrete,
        'metodoPagamento': metodoPagamento,
      };

  factory Pedido.fromMap(Map<String, dynamic> map, String documentId) => Pedido(
        id: documentId,
        userId: map['userId'] ?? '',
        userNome: map['userNome'] ?? '',
        userEmail: map['userEmail'] ?? '',
        itens: (map['itens'] as List<dynamic>? ?? [])
            .map((i) => PedidoItem.fromMap(i as Map<String, dynamic>))
            .toList(),
        total: (map['total'] as num?)?.toDouble() ?? 0.0,
        status: map['status'] ?? 'pendente',
        dataCriacao: (map['dataCriacao'] as Timestamp?)?.toDate() ?? DateTime.now(),
        observacoes: map['observacoes'] ?? '',
        enderecoEntrega: map['enderecoEntrega'] ?? '',
        valorFrete: (map['valorFrete'] as num?)?.toDouble() ?? 0.0,
        metodoPagamento: map['metodoPagamento'] ?? 'pix',
      );
}
