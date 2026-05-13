import 'package:cloud_firestore/cloud_firestore.dart';

class Produto {
  final String id;
  final String nome;
  final String descricao;
  final String tamanho;
  final double preco;
  final String imagemUrl;
  final DateTime dataCadastro;

  Produto({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.tamanho,
    required this.preco,
    required this.imagemUrl,
    required this.dataCadastro,
  });

  factory Produto.fromMap(Map<String, dynamic> map, String documentId) {
    return Produto(
      id: documentId,
      nome: map['nome'] ?? '',
      descricao: map['descricao'] ?? '',
      tamanho: map['tamanho'] ?? '',
      preco: (map['preco'] ?? 0.0).toDouble(),
      imagemUrl: map['imagemUrl'] ?? '',
      dataCadastro: map['dataCadastro'] != null
          ? (map['dataCadastro'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nome': nome,
      'descricao': descricao,
      'tamanho': tamanho,
      'preco': preco,
      'imagemUrl': imagemUrl,
      'dataCadastro': dataCadastro,
    };
  }
}
