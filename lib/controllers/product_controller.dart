import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/produto.dart';
import '../repositories/firebase_repository.dart';

final produtosProvider = StreamProvider<List<Produto>>((ref) {
  final repository = ref.watch(firebaseRepositoryProvider);
  return repository.getProdutos();
});

final productControllerProvider = AsyncNotifierProvider<ProductController, void>(() {
  return ProductController();
});

class ProductController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // Estado inicial nulo
  }

  Future<void> addProduto(Produto produto, File? image) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.addProduto(produto, image);
    });
  }

  Future<void> updateProduto(String id, Map<String, dynamic> data, File? newImage) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.updateProduto(id, data, newImage);
    });
  }

  Future<void> deleteProduto(String id, String? imageUrl) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.deleteProduto(id, imageUrl);
    });
  }
}
