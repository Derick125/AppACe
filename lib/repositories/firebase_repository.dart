import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/produto.dart';

final firebaseRepositoryProvider = Provider<FirebaseRepository>((ref) {
  return FirebaseRepository(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
    storage: FirebaseStorage.instance,
  );
});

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

  // --- Auth ---

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signIn(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // --- Firestore / Storage (Produtos) ---

  Stream<List<Produto>> getProdutos() {
    return _firestore
        .collection('produtos')
        .orderBy('dataCadastro', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Produto.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<String> uploadImage(File imageFile) async {
    final String fileName = const Uuid().v4();
    final Reference ref = _storage.ref().child('produtos/$fileName.jpg');
    final UploadTask uploadTask = ref.putFile(imageFile);
    final TaskSnapshot snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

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

  Future<void> updateProduto(String id, Map<String, dynamic> data, File? newImage) async {
    if (newImage != null) {
      final String newImageUrl = await uploadImage(newImage);
      data['imagemUrl'] = newImageUrl;
    }
    await _firestore.collection('produtos').doc(id).update(data);
  }

  Future<void> deleteProduto(String id, String? imageUrl) async {
    await _firestore.collection('produtos').doc(id).delete();
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final Reference ref = _storage.refFromURL(imageUrl);
        await ref.delete();
      } catch (e) {
        // Ignorar erro se a imagem já não existir no storage
      }
    }
  }
}
