import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/usuario.dart';
import '../repositories/firebase_repository.dart';

/// Provider que escuta continuamente o estado de autenticação do Firebase.
/// Útil para reagir instantaneamente quando o usuário entra ou sai do app.
final authStateProvider = StreamProvider<User?>((ref) {
  final repository = ref.watch(firebaseRepositoryProvider);
  return repository.authStateChanges;
});

/// Provider que busca os dados completos do usuário atual no Firestore, incluindo a role.
final currentUserProvider = FutureProvider<AppUser?>((ref) async {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  if (user == null) return null;

  final repository = ref.watch(firebaseRepositoryProvider);
  return await repository.getUser(user.uid);
});

/// Provider do tipo [AsyncNotifier] responsável por gerenciar ações de login, cadastro e logout.
final authControllerProvider = AsyncNotifierProvider<AuthController, void>(() {
  return AuthController();
});

/// Controlador (Notifier) que executa a lógica de negócio da Autenticação.
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // Estado inicial vazio
  }

  /// Realiza o login do usuário com e-mail e senha.
  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.signIn(email, password);
    });
  }

  /// Cadastra um novo usuário e define seu perfil (Admin ou Client).
  Future<void> register({
    required String email,
    required String password,
    required String nome,
    required String telefone,
    required String role,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.signUp(
        email: email,
        password: password,
        nome: nome,
        telefone: telefone,
        role: role,
      );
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
