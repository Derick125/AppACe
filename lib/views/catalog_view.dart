import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/product_controller.dart';
import '../providers/catalog_filter_provider.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import 'widgets/app_drawer.dart';
import 'widgets/banner_carousel.dart';
import 'widgets/product_card.dart';
import 'widgets/product_search_delegate.dart';

const _categoriasDisponiveis = [
  'Todos', 'Blusas', 'Calças', 'Shorts', 'Sapatos', 'Conjuntos', 'Acessórios', 'Outros'
];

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
              color: AppColors.background,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: AppColors.border, width: 2),
            ),
            child: const Icon(LucideIcons.shirt, size: 48, color: Colors.grey),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Catálogo a ser atualizado', style: AppTextStyles.headlineLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Novas peças chegarão em breve. Volte mais tarde!',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xxl),
          OutlinedButton(
            onPressed: () => ref.invalidate(produtosProvider),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.black,
              side: const BorderSide(color: AppColors.black),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
            ),
            child: Text('Recarregar Página', style: AppTextStyles.labelLarge),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final produtosAsyncValue = ref.watch(produtosProvider);
    final hPad = context.hPadding;

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(LucideIcons.menu, color: AppColors.black),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text('William Modas', style: AppTextStyles.headlineLarge),
        actions: [
          Builder(
            builder: (ctx) {
              final isAdmin   = ref.watch(currentUserProvider).value?.isAdmin ?? false;
              final cartCount = ref.watch(cartTotalItemsProvider);
              final produtos  = ref.watch(produtosProvider).valueOrNull ?? [];

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.search, color: AppColors.black),
                    onPressed: () => showSearch(
                      context: ctx,
                      delegate: ProductSearchDelegate(produtos),
                    ),
                  ),
                  if (!isAdmin)
                    IconButton(
                      onPressed: onGoToCart,
                      icon: Badge(
                        isLabelVisible: cartCount > 0,
                        backgroundColor: AppColors.black,
                        label: Text(
                          cartCount > 9 ? '9+' : '$cartCount',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        child: const Icon(LucideIcons.shoppingCart, color: AppColors.black),
                      ),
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
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Catálogo', style: AppTextStyles.displayLarge),
                const SizedBox(height: 4),
                Text(
                  'Explore nossas mais recentes coleções de moda premium.',
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const BannerCarousel(),
          const SizedBox(height: AppSpacing.base),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: hPad),
              itemCount: _categoriasDisponiveis.length,
              itemBuilder: (context, i) {
                final cat        = _categoriasDisponiveis[i];
                final isSelected = ref.watch(selectedCategoryProvider) == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: FilterChip(
                    label: Text(
                      cat,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (_) => ref.read(selectedCategoryProvider.notifier).state = cat,
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.black,
                    checkmarkColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      side: BorderSide(color: isSelected ? AppColors.black : AppColors.border),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          Expanded(
            child: produtosAsyncValue.when(
              data: (produtos) {
                final cat = ref.watch(selectedCategoryProvider);
                final filtrados = cat == 'Todos'
                    ? produtos
                    : produtos.where((p) => p.categoria == cat).toList();

                if (filtrados.isEmpty) return _buildEmptyState(ref);

                return LayoutBuilder(
                  builder: (ctx, constraints) {
                    final width = constraints.maxWidth;
                    final cols = width >= AppBreakpoints.desktop
                        ? 4
                        : width >= AppBreakpoints.tablet
                            ? 3
                            : 2;

                    return GridView.builder(
                      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: AppSpacing.sm),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        childAspectRatio: 0.58,
                        crossAxisSpacing: AppSpacing.base,
                        mainAxisSpacing: AppSpacing.base,
                      ),
                      itemCount: filtrados.length,
                      itemBuilder: (_, i) => ProductCard(produto: filtrados[i]),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.black)),
              error: (e, _) => Center(
                child: Text('Erro ao carregar produtos', style: AppTextStyles.bodyMedium),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

