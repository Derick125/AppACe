/// Representa um usuário autenticado da loja.
/// [role] define as permissões: 'client' acessa o app normal;
/// 'admin' acessa o painel de gerenciamento.
class AppUser {
  final String id;
  final String nome;
  final String email;
  final String role; // 'client' ou 'admin'
  final String telefone;

  AppUser({
    required this.id,
    required this.nome,
    required this.email,
    required this.role,
    this.telefone = '',
  });

  bool get isAdmin => role == 'admin';
  bool get isClient => role == 'client';

  Map<String, dynamic> toMap() {
    return {
      'nome': nome,
      'email': email,
      'role': role,
      'telefone': telefone,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map, String documentId) {
    return AppUser(
      id: documentId,
      nome: map['nome'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'client',
      telefone: map['telefone'] ?? '',
    );
  }
}
