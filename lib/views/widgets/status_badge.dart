import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../utils/app_theme.dart';

/// Centraliza o mapeamento status → cor / ícone / label.
/// Elimina a duplicação que existia em orders_view, order_details_view e main_layout.
class StatusInfo {
  static Color colorOf(String status) => AppColors.orderStatus(status);

  static IconData iconOf(String status) {
    switch (status) {
      case 'confirmado': return LucideIcons.checkCircle;
      case 'em_preparo': return LucideIcons.scissors;
      case 'enviado':    return LucideIcons.truck;
      case 'entregue':   return LucideIcons.packageCheck;
      case 'cancelado':  return LucideIcons.xCircle;
      default:           return LucideIcons.clock;
    }
  }

  static String labelOf(String status) {
    switch (status) {
      case 'confirmado': return 'Confirmado';
      case 'em_preparo': return 'Em Preparo';
      case 'enviado':    return 'Enviado';
      case 'entregue':   return 'Entregue';
      case 'cancelado':  return 'Cancelado';
      default:           return 'Aguardando';
    }
  }
}

/// Badge de status de pedido, com modo compacto (chip) e expandido (card).
class StatusBadge extends StatelessWidget {
  final String status;

  /// Modo compacto: chip inline (cor de fundo + ícone + texto).
  /// Modo expandido: card com ícone grande centralizado.
  final bool compact;

  const StatusBadge({super.key, required this.status, this.compact = true});

  @override
  Widget build(BuildContext context) {
    final color = StatusInfo.colorOf(status);
    final icon  = StatusInfo.iconOf(status);
    final label = StatusInfo.labelOf(status);

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs + 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: AppRadius.smAll,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.labelLarge.copyWith(color: color, fontSize: 12),
            ),
          ],
        ),
      );
    }

    // Versão expandida (usada em cards de lista)
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.sm),
        Text(label, style: AppTextStyles.titleMedium.copyWith(color: color, fontSize: 13)),
      ],
    );
  }
}
