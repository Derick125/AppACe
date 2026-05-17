import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/order_controller.dart';
import '../../models/pedido.dart';
import '../../repositories/firebase_repository.dart';
import '../../utils/app_theme.dart';
import '../widgets/status_badge.dart';
import 'order_details_view.dart';

class OrdersView extends ConsumerWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final isAdmin   = userAsync.value?.isAdmin ?? false;
    final pedidosAsync = ref.watch(isAdmin ? todosPedidosProvider : userPedidosProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isAdmin ? 'Gestão de Pedidos' : 'Meus Pedidos',
          style: AppTextStyles.headlineLarge,
        ),
      ),
      body: pedidosAsync.when(
        data: (pedidos) {
          if (pedidos.isEmpty) return _buildEmpty(context, isAdmin);

          final sorted = [...pedidos]..sort((a, b) => b.dataCriacao.compareTo(a.dataCriacao));

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.xl),
                itemCount: sorted.length,
                itemBuilder: (_, i) => _PedidoCard(pedido: sorted[i], isAdmin: isAdmin),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.black)),
        error: (err, st) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.wifiOff, size: 48, color: Colors.grey),
                const SizedBox(height: AppSpacing.base),
                Text(
                  'Não foi possível carregar os pedidos.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Verifique sua conexão e tente novamente.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, bool isAdmin) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 2),
              ),
              child: Icon(
                isAdmin ? LucideIcons.clipboardList : LucideIcons.packageOpen,
                size: 48,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              isAdmin ? 'Nenhum pedido recebido' : 'Nenhum pedido ainda',
              style: AppTextStyles.headlineLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              isAdmin
                  ? 'Os pedidos realizados pelos clientes aparecerão aqui assim que houver vendas.'
                  : 'Você ainda não fez nenhuma compra. Explore o catálogo para ver as novidades.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: AppSpacing.xxl),
            if (!isAdmin)
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.black,
                  side: const BorderSide(color: AppColors.black),
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                ),
                child: Text('Ir ao Catálogo', style: AppTextStyles.labelLarge),
              ),
          ],
        ),
      ),
    );
  }
}

class _PedidoCard extends ConsumerStatefulWidget {
  final Pedido pedido;
  final bool isAdmin;
  const _PedidoCard({required this.pedido, required this.isAdmin});

  @override
  ConsumerState<_PedidoCard> createState() => _PedidoCardState();
}

class _PedidoCardState extends ConsumerState<_PedidoCard> {
  bool _cancelando = false;

  Future<void> _cancelarPedido() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        title: const Column(
          children: [
            Icon(LucideIcons.alertTriangle, color: AppColors.error, size: 32),
            SizedBox(height: AppSpacing.base),
            Text('Cancelar Pedido?', style: AppTextStyles.headlineMedium),
          ],
        ),
        content: Text(
          'Tem certeza que deseja cancelar este pedido? O estoque será restaurado automaticamente.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar', style: AppTextStyles.titleMedium),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
            ),
            child: Text(
              'Cancelar pedido',
              style: AppTextStyles.titleMedium.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _cancelando = true);
    try {
      await ref.read(firebaseRepositoryProvider).cancelarPedido(widget.pedido);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao cancelar pedido: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pedido = widget.pedido;
    final isAdmin = widget.isAdmin;
    final dataFormatada = DateFormat('dd/MM/yyyy · HH:mm').format(pedido.dataCriacao);
    final color = StatusInfo.colorOf(pedido.status);
    final icon  = StatusInfo.iconOf(pedido.status);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailsView(pedido: pedido)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.06),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 18, color: color),
                      const SizedBox(width: AppSpacing.sm),
                      Text(pedido.statusLabel, style: AppTextStyles.labelLarge.copyWith(color: color)),
                    ],
                  ),
                  Text(dataFormatada, style: AppTextStyles.labelSmall),
                ],
              ),
            ),

            if (isAdmin)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
                child: Row(
                  children: [
                    const Icon(LucideIcons.user, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Cliente: ${pedido.userNome.isNotEmpty ? pedido.userNome : 'Desconhecido'}',
                        style: AppTextStyles.labelLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...pedido.itens.take(2).map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Row(
                      children: [
                        Container(
                          width: 48, height: 60,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: AppRadius.smAll,
                          ),
                          child: item.imagemUrl.isNotEmpty
                              ? CachedNetworkImage(imageUrl: item.imagemUrl, fit: BoxFit.cover)
                              : const Icon(LucideIcons.image, color: Colors.grey, size: 18),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.produtoNome,
                                style: AppTextStyles.labelLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tam: ${item.tamanho}  ·  Qtd: ${item.quantidade}',
                                style: AppTextStyles.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
                  if (pedido.itens.length > 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Text(
                        '+ ${pedido.itens.length - 2} ${pedido.itens.length - 2 == 1 ? 'outro item' : 'outros itens'}',
                        style: AppTextStyles.bodySmall.copyWith(fontStyle: FontStyle.italic),
                      ),
                    ),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total do Pedido', style: AppTextStyles.titleMedium),
                      Text(
                        formatPrice(pedido.total),
                        style: AppTextStyles.titleLarge,
                      ),
                    ],
                  ),

                  // Botão cancelar — visível apenas para cliente, pedido pendente
                  if (!isAdmin && pedido.status == 'pendente') ...[
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _cancelando ? null : _cancelarPedido,
                        icon: _cancelando
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppColors.error),
                              )
                            : const Icon(LucideIcons.x,
                                size: 16, color: AppColors.error),
                        label: Text(
                          _cancelando ? 'Cancelando...' : 'Cancelar Pedido',
                          style: AppTextStyles.labelLarge
                              .copyWith(color: AppColors.error),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFFFFE0E0), width: 1),
                          shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.smAll),
                          padding: const EdgeInsets.symmetric(vertical: 10),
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
