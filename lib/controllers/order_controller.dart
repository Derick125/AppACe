import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pedido.dart';
import '../repositories/firebase_repository.dart';
import 'auth_controller.dart';

/// Stream de pedidos do usuário cliente logado, atualizado em tempo real via Firestore.
final userPedidosProvider = StreamProvider.autoDispose<List<Pedido>>((ref) {
  final repo = ref.watch(firebaseRepositoryProvider);
  final userAsync = ref.watch(currentUserProvider);

  final user = userAsync.value;
  if (user == null) return Stream.value([]);
  
  return repo.getUserPedidos(user.id);
});

/// Stream de todos os pedidos da loja — exclusivo para o administrador.
final todosPedidosProvider = StreamProvider.autoDispose<List<Pedido>>((ref) {
  final repo = ref.watch(firebaseRepositoryProvider);
  return repo.getTodosPedidos();
});
