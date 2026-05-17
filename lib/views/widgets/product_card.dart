import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/produto.dart';
import '../../controllers/auth_controller.dart';
import '../../providers/favorites_provider.dart';
import '../../utils/app_theme.dart';
import 'package:williammodasshop/views/product_details_view.dart';

class ProductCard extends ConsumerWidget {
  final Produto produto;
  final bool isSearch;

  const ProductCard({super.key, required this.produto, this.isSearch = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(currentUserProvider).value?.isAdmin ?? false;
    final tamanhosDisponiveis = produto.estoqueTamanhos.entries
        .where((e) => e.value > 0)
        .map((e) => e.key)
        .toList();
    final esgotado = tamanhosDisponiveis.isEmpty;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProductDetailsView(produto: produto)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
                    child: Hero(
                      tag: isSearch
                          ? 'search_product_image_${produto.id}'
                          : 'product_image_${produto.id}',
                      child: produto.imagemUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: produto.imagemUrl,
                              fit: BoxFit.cover,
                              memCacheWidth: 400,
                              memCacheHeight: 400,
                              placeholder: (context, url) => Container(
                                color: AppColors.border,
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.black,
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: AppColors.border,
                                child: const Icon(Icons.image_not_supported, color: Colors.grey),
                              ),
                            )
                          : Container(
                              color: AppColors.border,
                              child: const Icon(Icons.image, size: 40, color: Colors.grey),
                            ),
                    ),
                  ),
                  Builder(builder: (ctx) {
                    final foiAtualizado = produto.dataAtualizacao != null &&
                        DateTime.now().difference(produto.dataAtualizacao!).inDays <= 2 &&
                        !produto.isNovo;

                    if (!produto.isNovo && !foiAtualizado) return const SizedBox.shrink();

                    return Positioned(
                      top: AppSpacing.sm,
                      left: AppSpacing.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
                        decoration: BoxDecoration(
                          color: foiAtualizado ? AppColors.info : AppColors.black,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          foiAtualizado ? 'ATUALIZADO' : 'NOVO',
                          style: AppTextStyles.caption.copyWith(color: Colors.white),
                        ),
                      ),
                    );
                  }),
                  if (!isAdmin)
                    Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: _FavoriteButton(produtoId: produto.id),
                    ),
                  if (esgotado)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.4),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Text('Esgotado', style: AppTextStyles.labelLarge.copyWith(color: AppColors.error)),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produto.nome,
                    style: AppTextStyles.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  if (!esgotado)
                    Text(
                      tamanhosDisponiveis.join(' · '),
                      style: AppTextStyles.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    formatPrice(produto.preco),
                    style: AppTextStyles.titleLarge.copyWith(fontSize: 15),
                  ),
                  if (!isAdmin) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: esgotado ? null : () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ProductDetailsView(produto: produto)),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.black,
                          disabledBackgroundColor: AppColors.border,
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                          shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                          textStyle: AppTextStyles.labelLarge,
                        ),
                        child: Text(
                          esgotado ? 'Esgotado' : 'Adicionar',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: esgotado ? AppColors.textSecondary : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteButton extends ConsumerWidget {
  final String produtoId;
  const _FavoriteButton({required this.produtoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(favoritesProvider).contains(produtoId);
    return GestureDetector(
      onTap: () => ref.read(favoritesProvider.notifier).toggle(produtoId),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
            ),
          ],
        ),
        child: Icon(
          isFav ? Icons.favorite : Icons.favorite_border,
          size: 18,
          color: isFav ? AppColors.error : AppColors.textSecondary,
        ),
      ),
    );
  }
}
