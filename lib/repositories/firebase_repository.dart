import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/produto.dart';

/// Provider global que injeta a dependência do repositório do Firebase.
/// Concentra as instâncias do Auth, Firestore e Storage em um único local.
final firebaseRepositoryProvider = Provider<FirebaseRepository>((ref) {
  return FirebaseRepository(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
    storage: FirebaseStorage.instance,
  );
});

/// Classe responsável por centralizar TODAS as comunicações diretas com os serviços do Firebase.
/// Ela atua como uma camada de abstração (Repository Pattern) entre a lógica do app e o backend.
class FirebaseRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  FirebaseRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required FirebaseStorage storage,
  })  : _auth = auth,
        _firestore = firestore,
        _storage = storage;

  // ==========================================
  // AUTENTICAÇÃO (Auth)
  // ==========================================

  /// Retorna um fluxo (Stream) em tempo real contendo o usuário logado (ou null caso deslogado).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Retorna os dados do usuário atualmente autenticado no momento exato da chamada.
  User? get currentUser => _auth.currentUser;

  /// Efetua o login no Firebase Auth utilizando e-mail e senha informados.
  Future<UserCredential> signIn(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Encerra a sessão ativa do usuário atual no dispositivo.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ==========================================
  // BANCO DE DADOS & ARMAZENAMENTO (Produtos)
  // ==========================================

  /// Recupera o catálogo de produtos inteiro, ordenado sempre do mais recente para o mais antigo.
  /// Mapeia o retorno cru do Firestore automaticamente para a classe [Produto].
  Stream<List<Produto>> getProdutos() {
    return _firestore
        .collection('produtos')
        .orderBy('dataCadastro', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Produto.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Faz o upload físico de uma imagem para o Firebase Storage.
  /// Gera um nome de arquivo seguro usando UUID para evitar sobrescrever imagens com nomes iguais.
  Future<String> uploadImage(File imageFile) async {
    final String fileName = const Uuid().v4();
    final Reference ref = _storage.ref().child('produtos/$fileName.jpg');
    final UploadTask uploadTask = ref.putFile(imageFile);
    final TaskSnapshot snapshot = await uploadTask;
    // Retorna a URL pública gerada pelo Storage para visualização da imagem.
    return await snapshot.ref.getDownloadURL();
  }

  /// Adiciona um novo documento na coleção 'produtos' do Firestore.
  /// Se houver uma foto física ([imageFile]), fará o upload primeiro para descobrir a URL pública.
  Future<void> addProduto(Produto produto, File? imageFile) async {
    String imageUrl = produto.imagemUrl;
    if (imageFile != null) {
      imageUrl = await uploadImage(imageFile);
    }
    
    final newProduto = Produto(
      id: produto.id,
      nome: produto.nome,
      descricao: produto.descricao,
      tamanho: produto.tamanho,
      preco: produto.preco,
      imagemUrl: imageUrl,
      dataCadastro: produto.dataCadastro,
    );

    await _firestore.collection('produtos').add(newProduto.toMap());
  }

  /// Modifica partes específicas (data) de um documento existente.
  /// Se o administrador escolheu uma imagem nova, faz o upload e anexa a nova URL ao dicionário de dados.
  Future<void> updateProduto(String id, Map<String, dynamic> data, File? newImage) async {
    if (newImage != null) {
      final String newImageUrl = await uploadImage(newImage);
      data['imagemUrl'] = newImageUrl;
    }
    await _firestore.collection('produtos').doc(id).update(data);
  }

  /// Apaga um produto da coleção do Firestore.
  /// Opcionalmente, varre o Firebase Storage e deleta o arquivo de imagem associado, economizando espaço.
  Future<void> deleteProduto(String id, String? imageUrl) async {
    // 1. Remove do banco de dados de texto
    await _firestore.collection('produtos').doc(id).delete();
    
    // 2. Remove o arquivo pesado do Storage (se a URL existir e for válida)
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final Reference ref = _storage.refFromURL(imageUrl);
        await ref.delete();
      } catch (e) {
        // Ignorar o erro silenciosamente caso a imagem já tenha sido excluída manualmente do Storage.
      }
    }
  }
}
