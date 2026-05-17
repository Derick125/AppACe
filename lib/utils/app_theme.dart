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

// =============================================================
//  Extensão de contexto para cores adaptativas (Dark / Light)
// =============================================================

extension AppThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get cardColor =>
      isDark ? const Color(0xFF1C1C1E) : AppColors.surface;

  Color get scaffoldColor =>
      isDark ? const Color(0xFF0D0D0D) : AppColors.background;

  Color get borderColor =>
      isDark ? const Color(0xFF2C2C2E) : AppColors.border;

  Color get textPrimaryColor =>
      isDark ? Colors.white : AppColors.textPrimary;

  Color get textSecondaryColor =>
      isDark ? const Color(0xFF8E8E93) : AppColors.textSecondary;
}

// =============================================================
//  ThemeData centralizado — Light & Dark
// =============================================================

class AppThemeData {
  AppThemeData._();

  static const _font = 'Inter';

  static ThemeData light() => ThemeData(
        fontFamily: _font,
        brightness: Brightness.light,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.black,
          primary: AppColors.black,
          surface: AppColors.surface,
          brightness: Brightness.light,
        ).copyWith(
          onSurface: AppColors.textPrimary,
          outline: AppColors.border,
        ),
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.black,
          iconTheme: IconThemeData(color: AppColors.black),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.black,
          unselectedItemColor: AppColors.textSecondary,
          elevation: 0,
        ),
        navigationRailTheme: NavigationRailThemeData(
          backgroundColor: AppColors.surface,
          selectedIconTheme: const IconThemeData(color: AppColors.black),
          unselectedIconTheme: IconThemeData(color: AppColors.textSecondary),
        ),
        drawerTheme:
            const DrawerThemeData(backgroundColor: AppColors.background),
        dividerColor: AppColors.border,
        textTheme: const TextTheme(
          displayLarge: AppTextStyles.displayLarge,
          displayMedium: AppTextStyles.displayMedium,
          headlineLarge: AppTextStyles.headlineLarge,
          headlineMedium: AppTextStyles.headlineMedium,
          titleLarge: AppTextStyles.titleLarge,
          titleMedium: AppTextStyles.titleMedium,
          bodyLarge: AppTextStyles.bodyLarge,
          bodyMedium: AppTextStyles.bodyMedium,
          bodySmall: AppTextStyles.bodySmall,
          labelLarge: AppTextStyles.labelLarge,
          labelSmall: AppTextStyles.labelSmall,
        ),
      );

  static ThemeData dark() {
    const darkBg = Color(0xFF0D0D0D);
    const darkSurface = Color(0xFF1C1C1E);
    const darkBorder = Color(0xFF2C2C2E);
    const darkText = Colors.white;
    const darkTextSec = Color(0xFF8E8E93);

    return ThemeData(
      fontFamily: _font,
      brightness: Brightness.dark,
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.white,
        primary: Colors.white,
        surface: darkSurface,
        brightness: Brightness.dark,
      ).copyWith(
        onSurface: darkText,
        secondaryContainer: darkBg,
        outline: darkBorder,
      ),
      scaffoldBackgroundColor: darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: darkText,
        iconTheme: IconThemeData(color: darkText),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: darkText,
        unselectedItemColor: darkTextSec,
        elevation: 0,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: darkSurface,
        selectedIconTheme: IconThemeData(color: darkText),
        unselectedIconTheme: IconThemeData(color: darkTextSec),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: darkBg),
      dividerColor: darkBorder,
      cardColor: darkSurface,
      textTheme: TextTheme(
        displayLarge:
            AppTextStyles.displayLarge.copyWith(color: darkText),
        displayMedium:
            AppTextStyles.displayMedium.copyWith(color: darkText),
        headlineLarge:
            AppTextStyles.headlineLarge.copyWith(color: darkText),
        headlineMedium:
            AppTextStyles.headlineMedium.copyWith(color: darkText),
        titleLarge: AppTextStyles.titleLarge.copyWith(color: darkText),
        titleMedium: AppTextStyles.titleMedium.copyWith(color: darkText),
        bodyLarge: AppTextStyles.bodyLarge.copyWith(color: darkText),
        bodyMedium: AppTextStyles.bodyMedium.copyWith(color: darkText),
        bodySmall:
            AppTextStyles.bodySmall.copyWith(color: darkTextSec),
        labelLarge: AppTextStyles.labelLarge.copyWith(color: darkText),
        labelSmall:
            AppTextStyles.labelSmall.copyWith(color: darkTextSec),
      ),
    );
  }
}
