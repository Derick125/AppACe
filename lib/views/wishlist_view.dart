import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/product_controller.dart';
import '../providers/favorites_provider.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import 'widgets/product_card.dart';

class WishlistView extends ConsumerWidget {
  const WishlistView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    final produtosAsync = ref.watch(produtosProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Lista de Desejos', style: AppTextStyles.headlineLarge),
      ),
      body: produtosAsync.when(
        data: (produtos) {
          final favoritados =
              produtos.where((p) => favorites.contains(p.id)).toList();

          if (favorites.isEmpty || favoritados.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border, width: 2),
                    ),
                    child: const Icon(Icons.favorite_border,
                        size: 52, color: AppColors.textDisabled),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const Text('Nenhum favorito ainda',
                      style: AppTextStyles.headlineLarge),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Toque no coração nos produtos\npara salvá-los aqui.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(LucideIcons.layoutGrid, size: 18),
                    label: const Text('Explorar Catálogo',
                        style: AppTextStyles.titleMedium),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.black,
                      side: const BorderSide(color: AppColors.black),
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xxl,
                          vertical: AppSpacing.base - 2),
                      shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.mdAll),
                    ),
                  ),
                ],
              ),
            );
          }

          return LayoutBuilder(
            builder: (ctx, constraints) {
              final cols = constraints.maxWidth >= AppBreakpoints.tablet ? 3 : 2;
              return GridView.builder(
                padding: EdgeInsets.symmetric(
                    horizontal: context.hPadding, vertical: AppSpacing.base),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  childAspectRatio: 0.58,
                  crossAxisSpacing: AppSpacing.base,
                  mainAxisSpacing: AppSpacing.base,
                ),
                itemCount: favoritados.length,
                itemBuilder: (_, i) => ProductCard(produto: favoritados[i]),
              );
            },
          );
        },
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.black)),
        error: (e, _) =>
            Center(child: Text('Erro ao carregar: $e')),
      ),
    );
  }
}
