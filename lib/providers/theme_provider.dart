import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'shared_prefs_provider.dart';

const _kThemeDarkKey = 'theme_is_dark';

class ThemeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final isDark =
        ref.read(sharedPreferencesProvider).getBool(_kThemeDarkKey) ?? false;
    return isDark ? ThemeMode.dark : ThemeMode.light;
  }

  void toggle() {
    final goingDark = state != ThemeMode.dark;
    state = goingDark ? ThemeMode.dark : ThemeMode.light;
    ref.read(sharedPreferencesProvider).setBool(_kThemeDarkKey, goingDark);
  }
}

final themeModeProvider =
    NotifierProvider<ThemeNotifier, ThemeMode>(ThemeNotifier.new);
