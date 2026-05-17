import 'package:cloud_firestore/cloud_firestore.dart';

class Avaliacao {
  final String id;
  final String userId;
  final String userNome;
  final double nota;
  final String comentario;
  final DateTime dataCriacao;

  const Avaliacao({
    required this.id,
    required this.userId,
    required this.userNome,
    required this.nota,
    required this.comentario,
    required this.dataCriacao,
  });

  factory Avaliacao.fromMap(Map<String, dynamic> map, String id) => Avaliacao(
        id: id,
        userId: map['userId'] as String? ?? '',
        userNome: map['userNome'] as String? ?? 'Usuário',
        nota: (map['nota'] as num?)?.toDouble() ?? 0,
        comentario: map['comentario'] as String? ?? '',
        dataCriacao: map['dataCriacao'] is Timestamp
            ? (map['dataCriacao'] as Timestamp).toDate()
            : DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'userNome': userNome,
        'nota': nota,
        'comentario': comentario,
        'dataCriacao': FieldValue.serverTimestamp(),
      };
}
