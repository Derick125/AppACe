import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/product_controller.dart';
import '../repositories/firebase_repository.dart';
import '../models/produto.dart';
import 'widgets/product_card.dart';

/// Tela principal do aplicativo (Catálogo/Vitrine).
/// 
/// Esta tela escuta o [produtosProvider] para exibir em tempo real todos
/// os produtos armazenados no Firestore. Exibe um [GridView] de [ProductCard]s.
/// Possui também um gerador automático de dados para testes na ausência de produtos.
class CatalogView extends ConsumerWidget {
  const CatalogView({super.key});

  Widget _buildEmptyState(WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAFD),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200, width: 2),
            ),
            child: const Icon(LucideIcons.shirt, size: 48, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          const Text(
            'Catálogo a ser atualizado',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Novas peças chegarão em breve. Volte mais\ntarde!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: Color(0xFF5F6368),
            ),
          ),
          const SizedBox(height: 32),
          OutlinedButton(
            onPressed: () {
              ref.invalidate(produtosProvider);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.black,
              side: const BorderSide(color: Colors.black, width: 1),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Recarregar Página',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () async {
              final repository = ref.read(firebaseRepositoryProvider);
              final dummyProducts = [
                Produto(
                  id: '',
                  nome: 'Oversized Blazer Premium',
                  descricao: 'Blazer alfaiataria premium com caimento oversized. Perfeito para looks modernos e sofisticados.',
                  tamanho: 'M',
                  preco: 459.90,
                  imagemUrl: 'https://images.unsplash.com/photo-1591047139829-d91aecb6caea?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80',
                  dataCadastro: DateTime.now(),
                ),
                Produto(
                  id: '',
                  nome: 'Linen Shirt Classic',
                  descricao: 'Camisa 100% linho puro. Respirável e elegante para dias mais quentes.',
                  tamanho: 'G',
                  preco: 289.90,
                  imagemUrl: 'https://images.unsplash.com/photo-1596755094514-f87e32f85e2c?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80',
                  dataCadastro: DateTime.now(),
                ),
                Produto(
                  id: '',
                  nome: 'Minimalist T-Shirt',
                  descricao: 'Camiseta de algodão egípcio com toque macio e corte reto minimalista.',
                  tamanho: 'P',
                  preco: 129.90,
                  imagemUrl: 'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80',
                  dataCadastro: DateTime.now(),
                ),
                Produto(
                  id: '',
                  nome: 'Silk Evening Dress',
                  descricao: 'Vestido de seda pura com fenda lateral. O clássico indispensável para eventos.',
                  tamanho: 'M',
                  preco: 899.90,
                  imagemUrl: 'https://images.unsplash.com/photo-1566160983987-11116b4122d2?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80',
                  dataCadastro: DateTime.now(),
                ),
              ];
              for (var p in dummyProducts) {
                await repository.addProduto(p, null);
              }
            },
            icon: const Icon(LucideIcons.database, color: Colors.grey),
            label: const Text(
              'Gerar Dados de Teste',
              style: TextStyle(fontFamily: 'Inter', color: Colors.grey),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final produtosAsyncValue = ref.watch(produtosProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(LucideIcons.menu, color: Colors.black),
          onPressed: () {},
        ),
        title: const Text(
          'William Modas',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.shoppingBag, color: Colors.black),
            onPressed: () {},
          )
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Catalog',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Explore our latest premium fashion collections.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: Color(0xFF5F6368),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: produtosAsyncValue.when(
              data: (produtos) {
                if (produtos.isEmpty) {
                  return _buildEmptyState(ref);
                }
                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.58,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: produtos.length,
                  itemBuilder: (context, index) {
                    return ProductCard(produto: produtos[index]);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: Colors.black)),
              error: (error, stack) => Center(child: Text('Erro: $error')),
            ),
          ),
        ],
      ),
    );
  }
}
