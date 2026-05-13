import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/firebase_repository.dart';

final authStateProvider = StreamProvider((ref) {
  final repository = ref.watch(firebaseRepositoryProvider);
  return repository.authStateChanges;
});

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(() {
  return AuthController();
});

class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // Estado inicial nulo
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.signIn(email, password);
    });
  }

  Future<void> logout() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.signOut();
    });
  }
}
