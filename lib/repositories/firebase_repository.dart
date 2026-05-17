import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/avaliacao.dart';
import '../models/banner_ad.dart';
import '../models/banner_model.dart';
import '../models/pedido.dart';
import '../models/produto.dart';
import '../models/usuario.dart';
import '../models/endereco.dart';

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

  /// Cadastra um novo usuário no Firebase Auth e cria seu documento no Firestore.
  Future<UserCredential> signUp({
    required String email,
    required String password,
    required String nome,
    required String telefone,
    required String role,
  }) async {
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (userCredential.user != null) {
      final user = AppUser(
        id: userCredential.user!.uid,
        nome: nome,
        email: email,
        telefone: telefone,
        role: role,
      );

      await _firestore.collection('users').doc(user.id).set(user.toMap());
    }

    return userCredential;
  }

  /// Busca os dados completos do usuário no Firestore (incluindo a role).
  Future<AppUser?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return AppUser.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  /// Encerra a sessão ativa do usuário atual no dispositivo.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Atualiza campos específicos do perfil do usuário no Firestore (cria se não existir).
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(uid).set(data, SetOptions(merge: true));
  }

  // ==========================================
  // ENDEREÇOS
  // ==========================================

  /// Adiciona um novo endereço à subcoleção do usuário.
  Future<void> addEndereco(String uid, Endereco endereco) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('enderecos')
        .add(endereco.toMap());
  }

  /// Atualiza um endereço existente na subcoleção do usuário.
  Future<void> updateEndereco(String uid, Endereco endereco) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('enderecos')
        .doc(endereco.id)
        .update(endereco.toMap());
  }

  /// Remove um endereço da subcoleção do usuário.
  Future<void> deleteEndereco(String uid, String enderecoId) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('enderecos')
        .doc(enderecoId)
        .delete();
  }

  /// Retorna um Stream em tempo real da lista de endereços do usuário.
  Stream<List<Endereco>> getUserEnderecos(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('enderecos')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Endereco.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  // ==========================================
  // PEDIDOS
  // ==========================================

  /// Cria um pedido no Firestore e desconta o estoque de cada item atomicamente.
  /// Valida a disponibilidade de estoque antes de criar o pedido.
  Future<String> criarPedido(Pedido pedido) async {
    // 1. Valida e desconta estoque atomicamente (antes de criar o pedido)
    await _firestore.runTransaction((transaction) async {
      for (final item in pedido.itens) {
        final produtoRef = _firestore.collection('produtos').doc(item.produtoId);
        final snap = await transaction.get(produtoRef);
        if (!snap.exists) continue;

        final estoqueRaw = Map<String, dynamic>.from(
          (snap.data()?['estoqueTamanhos'] as Map<String, dynamic>?) ?? {},
        );
        final estoqueAtual = (estoqueRaw[item.tamanho] as num?)?.toInt() ?? 0;

        if (estoqueAtual < item.quantidade) {
          throw Exception(
            'Estoque insuficiente para "${item.produtoNome}" (${item.tamanho}). '
            'Disponível: $estoqueAtual, solicitado: ${item.quantidade}.',
          );
        }

        estoqueRaw[item.tamanho] = estoqueAtual - item.quantidade;
        transaction.update(produtoRef, {'estoqueTamanhos': estoqueRaw});
      }
    });

    // 2. Cria o pedido somente após confirmar que o estoque foi descontado
    final docRef = await _firestore.collection('pedidos').add(pedido.toMap());
    return docRef.id;
  }

  /// Stream de pedidos do usuário logado, ordenados do mais recente para o mais antigo.
  Stream<List<Pedido>> getUserPedidos(String userId) {
    return _firestore
        .collection('pedidos')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final pedidos = snap.docs
          .map((doc) => Pedido.fromMap(doc.data(), doc.id))
          .toList();
      // Ordenação manual para evitar erro de índice composto no Firebase
      pedidos.sort((a, b) => b.dataCriacao.compareTo(a.dataCriacao));
      return pedidos;
    });
  }

  /// Stream de TODOS os pedidos (admin), ordenados do mais recente para o mais antigo.
  Stream<List<Pedido>> getTodosPedidos() {
    return _firestore
        .collection('pedidos')
        .orderBy('dataCriacao', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => Pedido.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Atualiza o status de um pedido (uso do admin).
  Future<void> atualizarStatusPedido(String pedidoId, String novoStatus) async {
    await _firestore.collection('pedidos').doc(pedidoId).update({'status': novoStatus});
  }

  /// Cancela um pedido do cliente e restaura o estoque de cada item atomicamente.
  Future<void> cancelarPedido(Pedido pedido) async {
    await _firestore.runTransaction((transaction) async {
      for (final item in pedido.itens) {
        final produtoRef = _firestore.collection('produtos').doc(item.produtoId);
        final snap = await transaction.get(produtoRef);
        if (!snap.exists) continue;

        final estoqueRaw = Map<String, dynamic>.from(
          (snap.data()?['estoqueTamanhos'] as Map<String, dynamic>?) ?? {},
        );
        final estoqueAtual = (estoqueRaw[item.tamanho] as num?)?.toInt() ?? 0;
        estoqueRaw[item.tamanho] = estoqueAtual + item.quantidade;
        transaction.update(produtoRef, {'estoqueTamanhos': estoqueRaw});
      }

      final pedidoRef = _firestore.collection('pedidos').doc(pedido.id);
      transaction.update(pedidoRef, {'status': 'cancelado'});
    });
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
      composicao: produto.composicao,
      guiaMedidas: produto.guiaMedidas,
      estoqueTamanhos: produto.estoqueTamanhos,
      preco: produto.preco,
      imagemUrl: imageUrl,
      dataCadastro: produto.dataCadastro,
      genero: produto.genero,
      publico: produto.publico,
    );

    final map = newProduto.toMap();
    // Substitui dataCadastro e seta dataAtualizacao com o timestamp real do servidor
    map['dataCadastro'] = FieldValue.serverTimestamp();
    map['dataAtualizacao'] = FieldValue.serverTimestamp();
    await _firestore.collection('produtos').add(map);
  }

  /// Modifica partes específicas (data) de um documento existente.
  /// Se o administrador escolheu uma imagem nova, faz o upload e anexa a nova URL ao dicionário de dados.
  Future<void> updateProduto(String id, Map<String, dynamic> data, File? newImage) async {
    if (newImage != null) {
      final oldImageUrl = data['imagemUrl'] as String?;
      final String newImageUrl = await uploadImage(newImage);
      data['imagemUrl'] = newImageUrl;

      if (oldImageUrl != null && oldImageUrl.isNotEmpty) {
        try {
          final Reference ref = _storage.refFromURL(oldImageUrl);
          await ref.delete();
        } catch (e) {
          // Ignorar erro se a imagem não existir mais
        }
      }
    }
    // Registra automaticamente o horário da última modificação
    data['dataAtualizacao'] = FieldValue.serverTimestamp();
    await _firestore.collection('produtos').doc(id).update(data);
  }

  /// Apaga um produto da coleção do Firestore.
  /// Opcionalmente, varre o Firebase Storage e deleta o arquivo de imagem associado, economizando espaço.
  Future<void> deleteProduto(String id, String? imageUrl) async {
    await _firestore.collection('produtos').doc(id).delete();
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final Reference ref = _storage.refFromURL(imageUrl);
        await ref.delete();
      } catch (e) {
        // Silencioso — imagem pode já ter sido removida do Storage.
      }
    }
  }

  // ==========================================
  // CUPONS
  // ==========================================

  Future<Map<String, dynamic>?> getCupon(String codigo) async {
    final doc =
        await _firestore.collection('cupons').doc(codigo.toUpperCase()).get();
    if (doc.exists && doc.data() != null) return doc.data();
    return null;
  }

  Stream<List<Map<String, dynamic>>> getCupons() {
    return _firestore.collection('cupons').snapshots().map(
          (snap) => snap.docs
              .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
              .toList(),
        );
  }

  Future<void> criarCupom({
    required String codigo,
    required double desconto,
    required String descricao,
  }) async {
    await _firestore.collection('cupons').doc(codigo.toUpperCase()).set({
      'codigo': codigo.toUpperCase(),
      'desconto': desconto,
      'descricao': descricao,
      'ativo': true,
      'dataCriacao': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletarCupom(String codigo) async {
    await _firestore.collection('cupons').doc(codigo).delete();
  }

  Future<void> toggleCupomAtivo(String codigo, bool ativo) async {
    await _firestore.collection('cupons').doc(codigo).update({'ativo': ativo});
  }

  // ==========================================
  // AVALIAÇÕES
  // ==========================================

  Stream<List<Avaliacao>> getAvaliacoes(String produtoId) {
    return _firestore
        .collection('produtos')
        .doc(produtoId)
        .collection('avaliacoes')
        .orderBy('dataCriacao', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Avaliacao.fromMap(d.data(), d.id)).toList());
  }

  Future<void> adicionarAvaliacao(
      String produtoId, Avaliacao avaliacao) async {
    final col = _firestore
        .collection('produtos')
        .doc(produtoId)
        .collection('avaliacoes');

    final existing =
        await col.where('userId', isEqualTo: avaliacao.userId).get();
    if (existing.docs.isNotEmpty) {
      await col.doc(existing.docs.first.id).update(avaliacao.toMap());
    } else {
      await col.add(avaliacao.toMap());
    }
  }

  Future<void> deleteAvaliacao(String produtoId, String avaliacaoId) async {
    await _firestore
        .collection('produtos')
        .doc(produtoId)
        .collection('avaliacoes')
        .doc(avaliacaoId)
        .delete();
  }

  // ==========================================
  // NOTIFICAÇÕES (FCM)
  // ==========================================

  // ==========================================
  // BANNERS PROMOCIONAIS
  // ==========================================

  Stream<List<BannerPromo>> getBanners() {
    return _firestore
        .collection('banners')
        .orderBy('ordem')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => BannerPromo.fromMap(d.data(), d.id))
            .where((b) => b.ativo)
            .toList());
  }

  Future<void> criarBanner(BannerPromo banner) async {
    await _firestore.collection('banners').add(banner.toMap());
  }

  Future<void> atualizarBanner(BannerPromo banner) async {
    await _firestore.collection('banners').doc(banner.id).update(banner.toMap());
  }

  Future<void> deletarBanner(String id) async {
    await _firestore.collection('banners').doc(id).delete();
  }

  // ==========================================
  // BANNER ADS (imagem + ação de navegação)
  // ==========================================

  Stream<List<BannerAd>> getBannerAds() {
    return _firestore
        .collection('banner_ads')
        .where('isActive', isEqualTo: true)
        .orderBy('ordem')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => BannerAd.fromMap(d.data(), d.id))
            .toList());
  }

  Future<String> uploadBannerAdImage(File imageFile) async {
    final fileName = const Uuid().v4();
    final ref = _storage.ref().child('banners/$fileName.jpg');
    final snapshot = await ref.putFile(imageFile);
    return snapshot.ref.getDownloadURL();
  }

  Future<void> criarBannerAd(BannerAd banner) async {
    await _firestore.collection('banner_ads').add(banner.toMap());
  }

  Future<void> atualizarBannerAd(BannerAd banner) async {
    await _firestore
        .collection('banner_ads')
        .doc(banner.id)
        .update(banner.toMap());
  }

  Future<void> deletarBannerAd(String id, String? imageUrl) async {
    await _firestore.collection('banner_ads').doc(id).delete();
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        await _storage.refFromURL(imageUrl).delete();
      } catch (_) {}
    }
  }

  // ==========================================
  // NOTIFICAÇÕES (FCM)
  // ==========================================

  /// Salva o token FCM do dispositivo no documento do usuário para envio direcionado.
  Future<void> salvarTokenFcm(String userId, String token) async {
    await _firestore.collection('users').doc(userId).update({
      'fcmToken': token,
      'fcmTokenAt': FieldValue.serverTimestamp(),
    });
  }
}
