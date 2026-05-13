import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/produto.dart';
import '../repositories/firebase_repository.dart';

/// Provider que fornece uma lista (Stream) atualizada em tempo real dos produtos no catálogo.
final produtosProvider = StreamProvider<List<Produto>>((ref) {
  final repository = ref.watch(firebaseRepositoryProvider);
  return repository.getProdutos();
});

/// Provider do tipo [AsyncNotifier] responsável pelas ações de criar, editar e excluir produtos.
final productControllerProvider = AsyncNotifierProvider<ProductController, void>(() {
  return ProductController();
});

/// Controlador (Notifier) da lógica de negócios de Produtos (Catálogo).
class ProductController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // Estado inicial vazio. Esse controlador serve apenas para executar
    // ações pontuais de escrita no banco de dados e observar loading/erros.
  }

  /// Cadastra um novo produto no Firestore e, se fornecida, faz o upload da imagem no Storage.
  Future<void> addProduto(Produto produto, File? image) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.addProduto(produto, image);
    });
  }

  /// Atualiza os dados de um produto existente. Se uma [newImage] for fornecida,
  /// ela substituirá a antiga no Storage.
  Future<void> updateProduto(String id, Map<String, dynamic> data, File? newImage) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.updateProduto(id, data, newImage);
    });
  }

  /// Exclui um produto do Firestore e sua respectiva imagem do Firebase Storage.
  Future<void> deleteProduto(String id, String? imageUrl) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(firebaseRepositoryProvider);
      await repository.deleteProduto(id, imageUrl);
    });
  }
}
