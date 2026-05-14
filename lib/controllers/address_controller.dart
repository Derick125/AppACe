import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/endereco.dart';
import '../repositories/firebase_repository.dart';
import 'auth_controller.dart';

/// Provider que fornece o fluxo (Stream) em tempo real dos endereços do usuário atual.
final userAddressesProvider = StreamProvider.autoDispose<List<Endereco>>((ref) {
  final firebaseRepo = ref.watch(firebaseRepositoryProvider);
  final userAsync = ref.watch(currentUserProvider);

  return userAsync.when(
    data: (user) {
      if (user == null) return Stream.value([]);
      return firebaseRepo.getUserEnderecos(user.id);
    },
    loading: () => Stream.value([]),
    error: (err, stack) => Stream.value([]),
  );
});
