import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo que representa um Produto no catálogo da loja.
///
/// Contém todas as informações necessárias para exibição, desde o preço
/// até a URL da imagem armazenada no Firebase Storage.
class Produto {
  /// Identificador único do produto no Firestore.
  final String id;
  
  /// Nome de exibição do produto (Ex: 'Camisa Polo').
  final String nome;
  
  /// Descrição detalhada sobre o produto, tecidos e caimento.
  final String descricao;
  
  /// Tamanho disponível (Ex: 'P', 'M', 'G', 'GG').
  final String tamanho;
  
  /// Preço do produto em formato decimal.
  final double preco;
  
  /// Link público da imagem hospedada no Firebase Storage.
  final String imagemUrl;
  
  /// Data exata em que o produto foi cadastrado no sistema.
  final DateTime dataCadastro;

  /// Construtor padrão exigindo todas as propriedades.
  Produto({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.tamanho,
    required this.preco,
    required this.imagemUrl,
    required this.dataCadastro,
  });

  /// Método fábrica (Factory) para converter um documento do Firestore em um objeto [Produto].
  ///
  /// [map] é o dicionário de dados (JSON) retornado do banco de dados.
  /// [documentId] é o ID do documento fornecido pelo Firebase, injetado separadamente.
  factory Produto.fromMap(Map<String, dynamic> map, String documentId) {
    return Produto(
      id: documentId,
      nome: map['nome'] ?? '',
      descricao: map['descricao'] ?? '',
      tamanho: map['tamanho'] ?? '',
      // Converte garantindo formato decimal, fallback para 0.0 se for nulo
      preco: (map['preco'] ?? 0.0).toDouble(),
      imagemUrl: map['imagemUrl'] ?? '',
      // Se a data existir e for um Timestamp do Firebase, converte para DateTime nativo do Dart.
      dataCadastro: map['dataCadastro'] != null
          ? (map['dataCadastro'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Converte o objeto [Produto] em um dicionário (Map) para ser salvo no Firestore.
  /// 
  /// Nota: O `id` não é serializado pois é a chave do documento e não um campo interno dele.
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
