import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo que representa um Produto no catálogo da loja.
class Produto {
  final String id;
  final String nome;
  final String descricao;
  final String composicao;
  final String guiaMedidas;
  final Map<String, int> estoqueTamanhos;
  final double preco;
  final String imagemUrl;
  final DateTime dataCadastro;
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

  /// Retorna true se o produto foi criado nos últimos 7 dias
  bool get isNovo {
    final agora = DateTime.now();
    return agora.difference(dataCadastro).inDays <= 7;
  }

  factory Produto.fromMap(Map<String, dynamic> map, String documentId) {
    Map<String, int> estoque;
    if (map.containsKey('estoqueTamanhos') && map['estoqueTamanhos'] != null) {
      estoque = Map<String, int>.from(map['estoqueTamanhos']);
    } else {
      String tamanhoAntigo = map['tamanho'] ?? 'Único';
      estoque = {tamanhoAntigo: 1};
    }

    return Produto(
      id: documentId,
      nome: map['nome'] ?? '',
      descricao: map['descricao'] ?? '',
      composicao: map['composicao'] ?? '',
      guiaMedidas: map['guiaMedidas'] ?? '',
      estoqueTamanhos: estoque,
      preco: (map['preco'] ?? 0.0).toDouble(),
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

  Map<String, dynamic> toMap() {
    return {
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
}
