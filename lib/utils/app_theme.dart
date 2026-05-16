import 'package:flutter/material.dart';

// =============================================================
//  Design tokens centralizados — William Modas Shop
//  Substitui as 271+ instâncias de cores e estilos hardcoded.
// =============================================================

class AppColors {
  AppColors._();

  // Base
  static const Color black      = Color(0xFF1A1A1A);
  static const Color background = Color(0xFFF7FAFD);
  static const Color surface    = Colors.white;
  static const Color border     = Color(0xFFE8E8E8);

  // Texto
  static const Color textPrimary   = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF5F6368);
  static const Color textDisabled  = Color(0xFFB0B8C1);

  // Semânticas
  static const Color success = Color(0xFF2E7D32);
  static const Color error   = Color(0xFFC62828);
  static const Color warning = Color(0xFFE65100);
  static const Color info    = Color(0xFF1565C0);
  static const Color sent    = Color(0xFF4527A0);

  // Funcionais
  static const Color whatsapp = Color(0xFF25D366);

  // Status de pedido
  /// Retorna a cor semântica associada a um status de pedido.
  static Color orderStatus(String status) {
    switch (status) {
      case 'confirmado': return info;
      case 'em_preparo': return warning;
      case 'enviado':    return sent;
      case 'entregue':   return success;
      case 'cancelado':  return error;
      default:           return textSecondary;
    }
  }
}

class AppSpacing {
  AppSpacing._();

  static const double xs    = 4;
  static const double sm    = 8;
  static const double md    = 12;
  static const double base  = 16;
  static const double lg    = 20;
  static const double xl    = 24;
  static const double xxl   = 32;
  static const double xxxl  = 48;
}

class AppRadius {
  AppRadius._();

  static const double sm   = 8;
  static const double md   = 12;
  static const double lg   = 16;
  static const double xl   = 20;
  static const double full = 999;

  static const BorderRadius smAll   = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll   = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll   = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll   = BorderRadius.all(Radius.circular(xl));
}

class AppTextStyles {
  AppTextStyles._();

  static const String _font = 'Inter';

  static const TextStyle displayLarge = TextStyle(
    fontFamily: _font, fontSize: 28, fontWeight: FontWeight.w900,
    color: AppColors.textPrimary, letterSpacing: -0.5,
  );
  static const TextStyle displayMedium = TextStyle(
    fontFamily: _font, fontSize: 24, fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: _font, fontSize: 20, fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: _font, fontSize: 18, fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  static const TextStyle titleLarge = TextStyle(
    fontFamily: _font, fontSize: 16, fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );
  static const TextStyle titleMedium = TextStyle(
    fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: _font, fontSize: 15, color: AppColors.textPrimary,
  );
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: _font, fontSize: 14, color: AppColors.textPrimary,
  );
  static const TextStyle bodySmall = TextStyle(
    fontFamily: _font, fontSize: 13, color: AppColors.textSecondary,
  );
  static const TextStyle labelLarge = TextStyle(
    fontFamily: _font, fontSize: 12, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const TextStyle labelSmall = TextStyle(
    fontFamily: _font, fontSize: 11, color: AppColors.textSecondary,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: _font, fontSize: 10, letterSpacing: 1.2,
    fontWeight: FontWeight.bold, color: AppColors.textSecondary,
  );
}

/// Formata um valor monetário para exibição em reais: ex. "R$ 99,90"
String formatPrice(double value) =>
    'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

/// Retorna uma [InputDecoration] padronizada com o visual do design system.
InputDecoration appInputDecoration(String label, {IconData? icon}) {
  return InputDecoration(
    labelText: label,
    labelStyle: AppTextStyles.bodySmall,
    prefixIcon: icon != null ? Icon(icon, size: 18, color: AppColors.textPrimary) : null,
    border: OutlineInputBorder(
      borderRadius: AppRadius.smAll,
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: AppRadius.smAll,
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: AppRadius.smAll,
      borderSide: const BorderSide(color: AppColors.black, width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.base,
      vertical: AppSpacing.md,
    ),
  );
}
