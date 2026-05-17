import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/navigation_controller.dart';
import '../controllers/product_controller.dart';
import '../models/avaliacao.dart';
import '../models/produto.dart';
import '../repositories/firebase_repository.dart';
import '../utils/app_alerts.dart';
import '../utils/app_theme.dart';
import 'management_view.dart';

/// Tela de detalhes de um produto: galeria, descrição, tamanhos e ações de compra.
class ProductDetailsView extends ConsumerStatefulWidget {
  final Produto produto;
  const ProductDetailsView({super.key, required this.produto});

  @override
  ConsumerState<ProductDetailsView> createState() => _ProductDetailsViewState();
}

class _ProductDetailsViewState extends ConsumerState<ProductDetailsView> {
  String? _tamanhoSelecionado;

  /// Adiciona ao carrinho e navega direto para a aba do carrinho ("Comprar Agora").
  void _comprarAgora(BuildContext context, Produto produto) {
    if (_tamanhoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecione um tamanho antes de comprar.')),
      );
      return;
    }

    final sucesso = ref.read(cartProvider.notifier).addItem(produto, _tamanhoSelecionado!);
    if (!sucesso) {
      AppAlerts.showError(context, 'Sem estoque disponível para este tamanho.');
      return;
    }

    Navigator.pop(context);
    ref.read(navigationProvider.notifier).state = 1;
  }

  /// Chip de seleção de tamanho — desabilitado quando o tamanho está esgotado.
  Widget _buildSizeChip(String label, int estoque) {
    final isActive    = _tamanhoSelecionado == label;
    final isAvailable = estoque > 0;

    return GestureDetector(
      onTap: isAvailable ? () => setState(() => _tamanhoSelecionado = label) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: AppRadius.smAll,
          border: Border.all(
            color: isActive
                ? AppColors.black
                : isAvailable
                    ? AppColors.border
                    : AppColors.border,
            width: isActive ? 2.0 : 1.0,
          ),
          color: isActive
              ? AppColors.black
              : isAvailable
                  ? AppColors.surface
                  : AppColors.background,
        ),
        child: Text(
          label,
          style: AppTextStyles.titleMedium.copyWith(
            color: isActive
                ? Colors.white
                : isAvailable
                    ? AppColors.textPrimary
                    : AppColors.textDisabled,
          ),
        ),
      ),
    );
  }

  /// Card de atributo de produto (ex: "Frete Grátis", "Qualidade Premium").
  Widget _buildFeatureCard(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.base),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppRadius.smAll,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: AppColors.textPrimary),
            const SizedBox(height: AppSpacing.sm),
            Text(
              label,
              style: AppTextStyles.labelLarge.copyWith(color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final produtosAsync = ref.watch(produtosProvider);

    // Fecha a view automaticamente se o produto for removido do catálogo pelo admin
    ref.listen(produtosProvider, (_, next) {
      next.whenData((lista) {
        if (!lista.any((item) => item.id == widget.produto.id) && context.mounted) {
          Navigator.of(context).pop();
        }
      });
    });

    // Usa sempre a versão mais atualizada do produto vinda do stream
    final p = produtosAsync.maybeWhen(
      data: (lista) => lista.firstWhere(
        (item) => item.id == widget.produto.id,
        orElse: () => widget.produto,
      ),
      orElse: () => widget.produto,
    );
    final tamanhos = p.estoqueTamanhos.entries.toList();

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('William Modas', style: AppTextStyles.headlineMedium),
        actions: [
          Builder(builder: (ctx) {
            final isAdmin   = ref.watch(currentUserProvider).value?.isAdmin ?? false;
            final cartCount = ref.watch(cartTotalItemsProvider);

            if (isAdmin) {
              return IconButton(
                icon: const Icon(LucideIcons.pencil, color: AppColors.black),
                tooltip: 'Editar Produto',
                onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: AppColors.background,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  builder: (_) => ProductFormSheet(produto: widget.produto),
                ),
              );
            }

            return IconButton(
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
              onPressed: () {
                ref.read(navigationProvider.notifier).state = 1;
                Navigator.pop(context);
              },
            );
          }),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Imagem principal em proporção 3:4
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(AppRadius.xl),
                          bottomRight: Radius.circular(AppRadius.xl),
                        ),
                      ),
                      child: Hero(
                        tag: 'product_image_${p.id}',
                        child: p.imagemUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: p.imagemUrl,
                                fit: BoxFit.cover,
                                memCacheWidth: 800,
                                memCacheHeight: 800,
                                placeholder: (context, url) => Container(
                                  color: AppColors.border,
                                  child: const Center(child: CircularProgressIndicator(color: AppColors.black)),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  color: AppColors.border,
                                  child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                                ),
                              )
                            : Container(
                                color: AppColors.border,
                                child: const Icon(Icons.image, size: 100, color: Colors.grey),
                              ),
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('NEW ARRIVAL', style: AppTextStyles.caption),
                          Text(formatPrice(p.preco), style: AppTextStyles.headlineMedium),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(p.nome, style: AppTextStyles.headlineLarge),
                      const SizedBox(height: AppSpacing.md),

                      // Tags de gênero e público-alvo
                      Row(
                        children: [
                          _TagChip(p.genero),
                          const SizedBox(width: AppSpacing.sm),
                          _TagChip(p.publico),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      Text('DESCRIÇÃO', style: AppTextStyles.caption),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        p.descricao,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      if (p.composicao.isNotEmpty) ...[
                        Text('COMPOSIÇÃO', style: AppTextStyles.caption),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          p.composicao,
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                      ],

                      if (p.guiaMedidas.isNotEmpty) ...[
                        Text('TABELA DE TAMANHOS', style: AppTextStyles.caption),
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadius.smAll,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            p.guiaMedidas,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                      ],

                      Text('SELECIONE O TAMANHO', style: AppTextStyles.caption),
                      const SizedBox(height: AppSpacing.md),
                      if (tamanhos.isEmpty)
                        Text(
                          'Tamanhos não configurados.',
                          style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
                        )
                      else
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: tamanhos
                              .map((e) => _buildSizeChip(e.key, e.value))
                              .toList(),
                        ),

                      if (_tamanhoSelecionado != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            const Icon(LucideIcons.packageCheck, size: 16, color: AppColors.whatsapp),
                            const SizedBox(width: 6),
                            Text(
                              'Estoque disponível: ${p.estoqueTamanhos[_tamanhoSelecionado]}',
                              style: AppTextStyles.labelLarge.copyWith(color: AppColors.whatsapp),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: AppSpacing.xxl),
                      Row(
                        children: [
                          _buildFeatureCard(LucideIcons.truck, 'FRETE GRÁTIS\nEntrega em todo o Brasil'),
                          const SizedBox(width: AppSpacing.md),
                          _buildFeatureCard(LucideIcons.award, 'QUALIDADE PREMIUM\n100% Garantido'),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      _ReviewsSection(produtoId: p.id),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: SizedBox(
              width: MediaQuery.of(context).size.width > 800
                  ? 800
                  : MediaQuery.of(context).size.width,
              child: _buildBottomBar(context, p),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, Produto p) {
    final isAdmin = ref.watch(currentUserProvider).value?.isAdmin ?? false;

    if (isAdmin) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.base, AppSpacing.md, AppSpacing.base, AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _tamanhoSelecionado == null
                    ? null
                    : () {
                        final sucesso = ref
                            .read(cartProvider.notifier)
                            .addItem(p, _tamanhoSelecionado!);

                        if (!sucesso) {
                          AppAlerts.showError(
                              context, 'Sem estoque disponível para este tamanho.');
                          return;
                        }

                        AppAlerts.showCartAdded(
                          context,
                          p.nome,
                          onViewCart: () {
                            Navigator.pop(context);
                            ref.read(navigationProvider.notifier).state = 1;
                          },
                        );
                      },
                icon: const Icon(LucideIcons.shoppingBag, size: 18),
                label: Text(
                  'Adicionar no carrinho',
                  style: AppTextStyles.labelLarge,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.black,
                  side: const BorderSide(color: AppColors.black, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                  disabledForegroundColor: AppColors.textDisabled,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed:
                    _tamanhoSelecionado == null ? null : () => _comprarAgora(context, p),
                icon: const Icon(LucideIcons.creditCard, size: 18),
                label: Text(
                  'Comprar Agora',
                  style: AppTextStyles.titleMedium.copyWith(color: Colors.white),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.border,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chip visual para exibir atributos de produto como gênero e público-alvo.
class _TagChip extends StatelessWidget {
  final String label;
  const _TagChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Seção de Avaliações
// ─────────────────────────────────────────────────────────────

class _ReviewsSection extends ConsumerWidget {
  final String produtoId;
  const _ReviewsSection({required this.produtoId});

  void _showReviewDialog(
      BuildContext context, WidgetRef ref, String userId, String userNome) {
    double nota = 5;
    final comentarioC = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          title: const Text('Avaliar Produto',
              style: AppTextStyles.headlineMedium),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RatingBar.builder(
                initialRating: nota,
                minRating: 1,
                allowHalfRating: true,
                itemCount: 5,
                itemSize: 40,
                glow: false,
                itemBuilder: (context, index) =>
                    const Icon(Icons.star_rounded, color: Colors.amber),
                onRatingUpdate: (r) => setS(() => nota = r),
              ),
              const SizedBox(height: AppSpacing.base),
              TextField(
                controller: comentarioC,
                maxLines: 3,
                maxLength: 200,
                decoration: InputDecoration(
                  hintText: 'Deixe um comentário (opcional)',
                  hintStyle: AppTextStyles.bodySmall,
                  border: OutlineInputBorder(borderRadius: AppRadius.smAll),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.smAll,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.smAll,
                    borderSide:
                        const BorderSide(color: AppColors.black, width: 2),
                  ),
                  contentPadding: const EdgeInsets.all(AppSpacing.base),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final avaliacao = Avaliacao(
                  id: '',
                  userId: userId,
                  userNome: userNome,
                  nota: nota,
                  comentario: comentarioC.text.trim(),
                  dataCriacao: DateTime.now(),
                );
                try {
                  await ref
                      .read(firebaseRepositoryProvider)
                      .adicionarAvaliacao(produtoId, avaliacao);
                } catch (_) {
                  if (context.mounted) {
                    AppAlerts.showError(
                      context,
                      'Não foi possível publicar a avaliação. Tente novamente.',
                    );
                  }
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.black,
                shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
              ),
              child: const Text('Publicar'),
            ),
          ],
        ),
      ),
    ).then((_) => comentarioC.dispose());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;

    return StreamBuilder<List<Avaliacao>>(
      stream: ref.watch(firebaseRepositoryProvider).getAvaliacoes(produtoId),
      builder: (context, snapshot) {
        final avaliacoes = snapshot.data ?? [];
        final media = avaliacoes.isEmpty
            ? 0.0
            : avaliacoes.map((a) => a.nota).reduce((a, b) => a + b) /
                avaliacoes.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header da seção ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('AVALIAÇÕES', style: AppTextStyles.caption),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        if (avaliacoes.isNotEmpty)
                          RatingBarIndicator(
                            rating: media,
                            itemBuilder: (_, _) =>
                                const Icon(Icons.star_rounded, color: Colors.amber),
                            itemCount: 5,
                            itemSize: 18,
                          ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          avaliacoes.isEmpty
                              ? 'Sem avaliações ainda'
                              : '${media.toStringAsFixed(1)} · ${avaliacoes.length} avaliação${avaliacoes.length != 1 ? 'ões' : ''}',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                if (user?.isClient == true)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _showReviewDialog(context, ref, user!.id, user.nome),
                    icon: const Icon(Icons.star_outline, size: 16),
                    label: const Text('Avaliar',
                        style: AppTextStyles.labelLarge),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.black,
                      side: const BorderSide(color: AppColors.black),
                      shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.smAll),
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs),
                    ),
                  ),
              ],
            ),

            // ── Lista de avaliações ──
            if (avaliacoes.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.base),
              ...avaliacoes.take(5).map((a) => _ReviewCard(avaliacao: a)),
            ] else ...[
              const SizedBox(height: AppSpacing.base),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.base),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppRadius.smAll,
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Seja o primeiro a avaliar este produto!',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Avaliacao avaliacao;
  const _ReviewCard({required this.avaliacao});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(avaliacao.userNome, style: AppTextStyles.titleMedium),
              RatingBarIndicator(
                rating: avaliacao.nota,
                itemBuilder: (context, index) =>
                    const Icon(Icons.star_rounded, color: Colors.amber),
                itemCount: 5,
                itemSize: 14,
              ),
            ],
          ),
          if (avaliacao.comentario.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              avaliacao.comentario,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textSecondary, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}
