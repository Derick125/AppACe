import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'shared_prefs_provider.dart';

const _kThemeDarkKey = 'theme_is_dark';

/// Gerencia o tema (claro/escuro) do app, persistindo a preferência
/// via SharedPreferences para sobreviver a reinicializações.
class ThemeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final isDark =
        ref.read(sharedPreferencesProvider).getBool(_kThemeDarkKey) ?? false;
    return isDark ? ThemeMode.dark : ThemeMode.light;
  }

  /// Alterna entre tema claro e escuro e salva a preferência localmente.
  void toggle() {
    final goingDark = state != ThemeMode.dark;
    state = goingDark ? ThemeMode.dark : ThemeMode.light;
    ref.read(sharedPreferencesProvider).setBool(_kThemeDarkKey, goingDark);
  }
}

final themeModeProvider =
    NotifierProvider<ThemeNotifier, ThemeMode>(ThemeNotifier.new);
