import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'app_theme.dart';

/// Exibe SnackBars padronizados (sucesso, erro, info, carrinho, status de pedido).
class AppAlerts {
  static SnackBar _buildSnackBar({
    required String message,
    required Color color,
    required IconData icon,
    SnackBarAction? action,
  }) {
    return SnackBar(
      content: Row(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontFamily: 'Inter', color: Colors.white),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
      margin: const EdgeInsets.all(AppSpacing.base),
      duration: const Duration(seconds: 3),
      action: action,
    );
  }

  static void showCartAdded(
    BuildContext context,
    String productName, {
    VoidCallback? onViewCart,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      _buildSnackBar(
        message: '$productName adicionado ao carrinho!',
        color: AppColors.success,
        icon: LucideIcons.shoppingCart,
        action: onViewCart != null
            ? SnackBarAction(
                label: 'Ver carrinho',
                textColor: Colors.white,
                onPressed: onViewCart,
              )
            : null,
      ),
    );
  }

  static void showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      _buildSnackBar(message: message, color: AppColors.success, icon: LucideIcons.checkCircle),
    );
  }

  static void showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      _buildSnackBar(message: message, color: AppColors.error, icon: LucideIcons.alertCircle),
    );
  }

  static void showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      _buildSnackBar(message: message, color: AppColors.black, icon: LucideIcons.info),
    );
  }

  static void showStatusUpdate(
    BuildContext context,
    String label,
    Color color,
    IconData icon,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      _buildSnackBar(
        message: 'Status atualizado: $label',
        color: color,
        icon: icon,
      ),
    );
  }
}
