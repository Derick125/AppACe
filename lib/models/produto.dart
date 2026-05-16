import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo que representa um Produto no catálogo da loja.
class Produto {
  final String id;
  final String nome;
  final String descricao;
  final String composicao;
  final String guiaMedidas;

  /// Estoque por tamanho: `{ "P": 3, "M": 0, "G": 5 }`.
  /// Valor zero significa esgotado para aquele tamanho.
  final Map<String, int> estoqueTamanhos;

  final double preco;
  final String imagemUrl;
  final DateTime dataCadastro;

  /// Última vez que o produto foi editado pelo admin.
  /// Usado para exibir o badge "ATUALIZADO" no card.
  final DateTime? dataAtualizacao;

  // Categorização
  final String categoria;
  final String genero;
  final String publico;

  Produto({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.composicao,
    required this.guiaMedidas,
    required this.estoqueTamanhos,
    required this.preco,
    required this.imagemUrl,
    required this.dataCadastro,
    this.dataAtualizacao,
    this.categoria = 'Outros',
    this.genero = 'Unissex',
    this.publico = 'Adulto',
  });

  /// Retorna `true` se o produto foi cadastrado nos últimos 7 dias.
  bool get isNovo => DateTime.now().difference(dataCadastro).inDays <= 7;

  factory Produto.fromMap(Map<String, dynamic> map, String documentId) {
    // Compatibilidade com registros antigos que usavam campo 'tamanho' (string única)
    final Map<String, int> estoque;
    if (map.containsKey('estoqueTamanhos') && map['estoqueTamanhos'] != null) {
      estoque = Map<String, int>.from(map['estoqueTamanhos'] as Map);
    } else {
      final tamanhoAntigo = map['tamanho'] as String? ?? 'Único';
      estoque = {tamanhoAntigo: 1};
    }

    return Produto(
      id: documentId,
      nome: map['nome'] ?? '',
      descricao: map['descricao'] ?? '',
      composicao: map['composicao'] ?? '',
      guiaMedidas: map['guiaMedidas'] ?? '',
      estoqueTamanhos: estoque,
      preco: (map['preco'] as num?)?.toDouble() ?? 0.0,
      imagemUrl: map['imagemUrl'] ?? '',
      dataCadastro: map['dataCadastro'] != null
          ? (map['dataCadastro'] as Timestamp).toDate()
          : DateTime.now(),
      categoria: map['categoria'] ?? 'Outros',
      genero: map['genero'] ?? 'Unissex',
      publico: map['publico'] ?? 'Adulto',
      dataAtualizacao: map['dataAtualizacao'] != null
          ? (map['dataAtualizacao'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'nome': nome,
        'descricao': descricao,
        'composicao': composicao,
        'guiaMedidas': guiaMedidas,
        'estoqueTamanhos': estoqueTamanhos,
        'preco': preco,
        'imagemUrl': imagemUrl,
        'dataCadastro': dataCadastro,
        'categoria': categoria,
        'genero': genero,
        'publico': publico,
        'dataAtualizacao': dataAtualizacao,
      };
}
