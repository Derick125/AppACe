import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'shared_prefs_provider.dart';

const _kFavoritesKey = 'user_favorites';

/// Gerencia os favoritos do usuário como um Set de IDs de produtos,
/// persistido localmente via SharedPreferences.
class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final raw = ref.read(sharedPreferencesProvider).getString(_kFavoritesKey);
    if (raw == null) return {};
    return List<String>.from(jsonDecode(raw) as List).toSet();
  }

  /// Adiciona ou remove [produtoId] dos favoritos e persiste a mudança.
  void toggle(String produtoId) {
    final next = Set<String>.from(state);
    if (next.contains(produtoId)) {
      next.remove(produtoId);
    } else {
      next.add(produtoId);
    }
    state = next;
    ref.read(sharedPreferencesProvider).setString(
          _kFavoritesKey,
          jsonEncode(next.toList()),
        );
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesNotifier, Set<String>>(FavoritesNotifier.new);
