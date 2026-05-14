import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pedido.dart';
import '../repositories/firebase_repository.dart';
import 'auth_controller.dart';

/// Provider de pedidos do usuário logado (cliente)
final userPedidosProvider = StreamProvider.autoDispose<List<Pedido>>((ref) {
  final repo = ref.watch(firebaseRepositoryProvider);
  final userAsync = ref.watch(currentUserProvider);

  final user = userAsync.value;
  if (user == null) return Stream.value([]);
  
  return repo.getUserPedidos(user.id);
});

/// Provider de TODOS os pedidos (admin)
final todosPedidosProvider = StreamProvider.autoDispose<List<Pedido>>((ref) {
  final repo = ref.watch(firebaseRepositoryProvider);
  return repo.getTodosPedidos();
});
