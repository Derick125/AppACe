import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../controllers/auth_controller.dart';
import '../../models/pedido.dart';
import '../../repositories/firebase_repository.dart';
import '../../utils/app_alerts.dart';
import '../../utils/app_theme.dart';
import '../widgets/status_badge.dart';

class OrderDetailsView extends ConsumerWidget {
  final Pedido pedido;
  const OrderDetailsView({super.key, required this.pedido});

  void _mostrarSeletorDeStatus(BuildContext context, WidgetRef ref, Pedido p) {
    final statuses = [
      ('pendente',   'Aguardando'),
      ('confirmado', 'Confirmado'),
      ('em_preparo', 'Em Preparo'),
      ('enviado',    'Enviado'),
      ('entregue',   'Entregue'),
      ('cancelado',  'Cancelado'),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Alterar Status do Pedido', style: AppTextStyles.titleLarge),
              const SizedBox(height: 4),
              Text('Pedido #${p.id.substring(0, 5).toUpperCase()}', style: AppTextStyles.bodySmall),
              const SizedBox(height: AppSpacing.base),
              ...statuses.map((s) {
                final (value, label) = s;
                final color = StatusInfo.colorOf(value);
                final icon  = StatusInfo.iconOf(value);
                final isSelected = p.status == value;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  title: Text(
                    label,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? color : AppColors.textPrimary,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(LucideIcons.check, color: color, size: 18)
                      : null,
                  onTap: () async {
                    Navigator.pop(ctx);
                    await ref.read(firebaseRepositoryProvider).atualizarStatusPedido(p.id, value);
                    if (context.mounted) {
                      AppAlerts.showStatusUpdate(context, label, color, icon);
                    }
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin     = ref.watch(currentUserProvider).value?.isAdmin ?? false;
    final statusColor = StatusInfo.colorOf(pedido.status);
    final statusIcon  = StatusInfo.iconOf(pedido.status);
    final dataFormatada = DateFormat('dd/MM/yyyy · HH:mm').format(pedido.dataCriacao);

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
          'Pedido #${pedido.id.substring(0, 5).toUpperCase()}',
          style: AppTextStyles.headlineMedium,
        ),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(LucideIcons.refreshCw, color: AppColors.black),
              tooltip: 'Alterar Status',
              onPressed: () => _mostrarSeletorDeStatus(context, ref, pedido),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status card
                GestureDetector(
                  onTap: isAdmin ? () => _mostrarSeletorDeStatus(context, ref, pedido) : null,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: AppRadius.lgAll,
                      border: Border.all(color: statusColor.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                          child: Icon(statusIcon, color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: AppSpacing.base),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pedido.statusLabel,
                                style: AppTextStyles.headlineMedium.copyWith(color: statusColor),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Criado em $dataFormatada',
                                style: AppTextStyles.bodySmall.copyWith(color: statusColor.withValues(alpha: 0.8)),
                              ),
                            ],
                          ),
                        ),
                        if (isAdmin)
                          Icon(LucideIcons.chevronRight, color: statusColor.withValues(alpha: 0.6), size: 20),
                      ],
                    ),
                  ),
                ),

                if (isAdmin) ...[
                  const SizedBox(height: AppSpacing.base),
                  _InfoCard(
                    icon: LucideIcons.user,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pedido.userNome.isNotEmpty ? pedido.userNome : 'Cliente',
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(pedido.userEmail, style: AppTextStyles.bodySmall),
                      ],
                    ),
                  ),
                ],

                if (pedido.enderecoEntrega.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.base),
                  _InfoCard(
                    icon: LucideIcons.mapPin,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Endereço de Entrega', style: AppTextStyles.labelLarge),
                        const SizedBox(height: 4),
                        Text(pedido.enderecoEntrega, style: AppTextStyles.bodySmall),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.xxl),
                Text('ITENS DO PEDIDO', style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.base),
                ...pedido.itens.map((item) => _buildItemTile(item)),

                const Divider(height: 40),
                Text('RESUMO', style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.base),
                _buildPriceRow('Subtotal', pedido.total - pedido.valorFrete),
                _buildPriceRow('Frete', pedido.valorFrete),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total', style: AppTextStyles.headlineLarge),
                    Text(
                      formatPrice(pedido.total),
                      style: AppTextStyles.headlineLarge,
                    ),
                  ],
                ),

                if (pedido.observacoes.isNotEmpty) ...[
                  const Divider(height: 40),
                  Text('OBSERVAÇÕES', style: AppTextStyles.caption),
                  const SizedBox(height: AppSpacing.sm),
                  Text(pedido.observacoes, style: AppTextStyles.bodyMedium),
                ],

                const SizedBox(height: AppSpacing.xxxl),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _mostrarSeletorDeStatus(context, ref, pedido),
              backgroundColor: AppColors.black,
              icon: const Icon(LucideIcons.refreshCw, color: Colors.white, size: 18),
              label: Text('Alterar Status', style: AppTextStyles.labelLarge.copyWith(color: Colors.white)),
            )
          : null,
    );
  }

  Widget _buildItemTile(PedidoItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.base),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 80,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: AppRadius.smAll,
            ),
            child: item.imagemUrl.isNotEmpty
                ? CachedNetworkImage(imageUrl: item.imagemUrl, fit: BoxFit.cover)
                : const Icon(LucideIcons.image, color: Colors.grey),
          ),
          const SizedBox(width: AppSpacing.base),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.produtoNome, style: AppTextStyles.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('Tamanho: ${item.tamanho}  ·  Qtd: ${item.quantidade}', style: AppTextStyles.bodySmall),
                const SizedBox(height: 4),
                Text('${formatPrice(item.precoUnitario)} cada', style: AppTextStyles.bodySmall),
              ],
            ),
          ),
          Text(
            formatPrice(item.subtotal),
            style: AppTextStyles.titleMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, double value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
          Text(
            formatPrice(value),
            style: AppTextStyles.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Widget child;
  const _InfoCard({required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(color: AppColors.background, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: AppColors.textSecondary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: child),
        ],
      ),
    );
  }
}
