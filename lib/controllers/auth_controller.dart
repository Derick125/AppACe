import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/firebase_repository.dart';

/// Provider que escuta continuamente o estado de autenticação do Firebase.
/// Útil para reagir instantaneamente quando o usuário entra ou sai do app.
final authStateProvider = StreamProvider((ref) {
  final repository = ref.watch(firebaseRepositoryProvider);
  return repository.authStateChanges;
});

/// Provider do tipo [AsyncNotifier] responsável por gerenciar ações de login e logout.
final authControllerProvider = AsyncNotifierProvider<AuthController, void>(() {
  return AuthController();
});

/// Controlador (Notifier) que executa a lógica de negócio da Autenticação.
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // Estado inicial vazio, já que este controlador gerencia ações
    // pontuais (login/logout) e não guarda dados do usuário em si.
  }

  /// Realiza o login do usuário com e-mail e senha.
  /// 
  /// Utiliza [AsyncValue.guard] para capturar automaticamente erros de rede 
  /// ou credenciais incorretas e propagar esse estado para a Interface de Usuário.
  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.signIn(email, password);
    });
  }

  /// Desloga o usuário da aplicação e limpa a sessão ativa no Firebase.
  Future<void> logout() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.signOut();
    });
  }
}
