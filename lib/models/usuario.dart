abstract class Usuario {
  final String id;
  final String nome;
  final String email;

  Usuario({required this.id, required this.nome, required this.email});

  void login();
  void logout();
}

class Cliente extends Usuario {
  final String telefone;

  Cliente({
    required super.id,
    required super.nome,
    required super.email,
    required this.telefone,
  });

  @override
  void login() {
    // Implementação de login para cliente se aplicável
  }

  @override
  void logout() {
    // Implementação de logout para cliente se aplicável
  }

  void visualizarCatalogo() {
    // Implementação
  }

  void verDetalhes() {
    // Implementação
  }

  void solicitarCompra() {
    // Implementação
  }
}

class Administrador extends Usuario {
  final int nivelAcesso;

  Administrador({
    required super.id,
    required super.nome,
    required super.email,
    required this.nivelAcesso,
  });

  @override
  void login() {
    // Implementação de login para admin
  }

  @override
  void logout() {
    // Implementação de logout para admin
  }

  void cadastrarProduto() {
    // Implementação
  }

  void editarProduto() {
    // Implementação
  }

  void removerProduto() {
    // Implementação
  }
}
