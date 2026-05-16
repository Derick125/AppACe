import 'package:flutter/material.dart';

class AppBreakpoints {
  AppBreakpoints._();

  static const double tablet  = 600;
  static const double desktop = 1200;
}

extension ScreenTypeX on BuildContext {
  double get screenWidth  => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;

  bool get isMobile  => screenWidth < AppBreakpoints.tablet;
  bool get isTablet  => screenWidth >= AppBreakpoints.tablet && screenWidth < AppBreakpoints.desktop;
  bool get isDesktop => screenWidth >= AppBreakpoints.desktop;
  bool get isWide    => screenWidth >= AppBreakpoints.tablet;

  /// Retorna o valor correspondente ao tamanho de tela atual.
  T responsive<T>({required T mobile, T? tablet, T? desktop}) {
    if (isDesktop && desktop != null) return desktop;
    if (isWide && tablet != null) return tablet;
    return mobile;
  }

  /// Padding horizontal adaptativo: maior em telas largas.
  double get hPadding => responsive<double>(mobile: 16, tablet: 24, desktop: 32);

  /// Largura máxima do conteúdo centrado.
  double get contentMaxWidth => responsive<double>(mobile: double.infinity, tablet: 800, desktop: 1100);
}

/// Centraliza o conteúdo com largura máxima e padding horizontal responsivos.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? context.contentMaxWidth,
        ),
        child: padding != null
            ? Padding(padding: padding!, child: child)
            : child,
      ),
    );
  }
}
