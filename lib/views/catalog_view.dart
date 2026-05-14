import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/product_controller.dart';
import 'widgets/app_drawer.dart';
import 'widgets/product_card.dart';
import 'widgets/product_search_delegate.dart';

final selectedCategoryProvider = StateProvider<String>((ref) => 'Todos');
final _categoriasDisponiveis = ['Todos', 'Blusas', 'Calças', 'Shorts', 'Sapatos', 'Conjuntos', 'Acessórios', 'Outros'];

/// Tela principal do aplicativo (Catálogo/Vitrine).
/// 
/// Esta tela escuta o [produtosProvider] para exibir em tempo real todos
/// os produtos armazenados no Firestore. Exibe um [GridView] de [ProductCard]s.
/// Possui também um gerador automático de dados para testes na ausência de produtos.
class CatalogView extends ConsumerWidget {
  final VoidCallback? onGoToCart;
  const CatalogView({super.key, this.onGoToCart});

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
          /* 
          TextButton.icon(
            onPressed: () async {
              final repository = ref.read(firebaseRepositoryProvider);
              final dummyProducts = [
                // ... dummy data ...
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
          */
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final produtosAsyncValue = ref.watch(produtosProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(LucideIcons.menu, color: Colors.black),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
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
          Builder(
            builder: (context) {
              final isAdmin = ref.watch(currentUserProvider).value?.isAdmin ?? false;
              final cartCount = ref.watch(cartTotalItemsProvider);
              final produtosLista = ref.watch(produtosProvider).valueOrNull ?? [];
              
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.search, color: Colors.black),
                    onPressed: () {
                      showSearch(
                        context: context,
                        delegate: ProductSearchDelegate(produtosLista),
                      );
                    },
                  ),
                  if (!isAdmin)
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(LucideIcons.shoppingCart, color: Colors.black),
                          onPressed: onGoToCart,
                        ),
                        if (cartCount > 0)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                              child: Text(
                                cartCount > 9 ? '9+' : '$cartCount',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Catálogo',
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
              'Explore nossas mais recentes coleções de moda premium.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: Color(0xFF5F6368),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // --- Category Filters ---
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categoriasDisponiveis.length,
              itemBuilder: (context, index) {
                final cat = _categoriasDisponiveis[index];
                final isSelected = ref.watch(selectedCategoryProvider) == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(
                      cat,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (_) => ref.read(selectedCategoryProvider.notifier).state = cat,
                    backgroundColor: Colors.white,
                    selectedColor: Colors.black,
                    checkmarkColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: isSelected ? Colors.black : Colors.grey.shade300),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          // --- Product Grid ---
          Expanded(
            child: produtosAsyncValue.when(
              data: (produtos) {
                final catSelecionada = ref.watch(selectedCategoryProvider);
                final produtosFiltrados = catSelecionada == 'Todos' 
                    ? produtos 
                    : produtos.where((p) => p.categoria == catSelecionada).toList();

                if (produtosFiltrados.isEmpty) {
                  return _buildEmptyState(ref);
                }
                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    childAspectRatio: 0.58,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: produtosFiltrados.length,
                  itemBuilder: (BuildContext context, int index) {
                    return ProductCard(produto: produtosFiltrados[index]);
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
