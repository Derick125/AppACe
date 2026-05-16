import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cart_item.dart';
import '../models/produto.dart';
import '../providers/shared_prefs_provider.dart';

const _cartStorageKey = 'local_cart_data';

/// Gerencia o estado do carrinho de compras, persistido localmente via SharedPreferences.
///
/// O estado é um `Map<String, CartItem>` onde a chave é `"${produtoId}_${tamanho}"`,
/// garantindo que o mesmo produto em tamanhos diferentes ocupe entradas separadas.
class CartNotifier extends Notifier<Map<String, CartItem>> {
  @override
  Map<String, CartItem> build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final savedData = prefs.getString(_cartStorageKey);
    
    if (savedData != null && savedData.isNotEmpty) {
      try {
        final decoded = json.decode(savedData) as Map<String, dynamic>;
        final Map<String, CartItem> loadedCart = {};
        decoded.forEach((key, value) {
          loadedCart[key] = CartItem.fromMap(value as Map<String, dynamic>);
        });
        return loadedCart;
      } catch (e) {
        // Se houver erro de parsing (ex: modelo de produto mudou drasticamente), começa limpo
        return {};
      }
    }
    return {};
  }

  void _saveToPrefs() {
    final prefs = ref.read(sharedPreferencesProvider);
    final mapToSave = state.map((key, value) => MapEntry(key, value.toMap()));
    prefs.setString(_cartStorageKey, json.encode(mapToSave));
  }

  /// Adiciona um produto ao carrinho. Se já existir com o mesmo tamanho, incrementa a quantidade.
  /// Retorna false se o estoque limite for atingido, impedindo a adição.
  bool addItem(Produto produto, String tamanho) {
    final chave = '${produto.id}_$tamanho';
    final estadoAtual = Map<String, CartItem>.from(state);
    final estoqueMaximo = produto.estoqueTamanhos[tamanho] ?? 0;

    if (estadoAtual.containsKey(chave)) {
      final qtdAtual = estadoAtual[chave]!.quantidade;
      if (qtdAtual + 1 > estoqueMaximo) {
        return false; // Não há estoque suficiente
      }
      estadoAtual[chave] = estadoAtual[chave]!.copyWith(quantidade: qtdAtual + 1);
    } else {
      if (estoqueMaximo < 1) return false;
      estadoAtual[chave] = CartItem(produto: produto, tamanho: tamanho);
    }
    state = estadoAtual;
    _saveToPrefs();
    return true;
  }

  /// Remove completamente um item do carrinho.
  void removeItem(String chave) {
    final estadoAtual = Map<String, CartItem>.from(state);
    estadoAtual.remove(chave);
    state = estadoAtual;
    _saveToPrefs();
  }

  /// Incrementa a quantidade de um item, respeitando o limite de estoque.
  void incrementQuantity(String chave) {
    final estadoAtual = Map<String, CartItem>.from(state);
    if (estadoAtual.containsKey(chave)) {
      final item = estadoAtual[chave]!;
      final estoqueMaximo = item.produto.estoqueTamanhos[item.tamanho] ?? 0;
      
      if (item.quantidade + 1 <= estoqueMaximo) {
        estadoAtual[chave] = item.copyWith(quantidade: item.quantidade + 1);
        state = estadoAtual;
        _saveToPrefs();
      }
    }
  }

  /// Decrementa a quantidade. Se chegar em 0, remove o item.
  void decrementQuantity(String chave) {
    final estadoAtual = Map<String, CartItem>.from(state);
    if (estadoAtual.containsKey(chave)) {
      if (estadoAtual[chave]!.quantidade <= 1) {
        estadoAtual.remove(chave);
      } else {
        estadoAtual[chave] = estadoAtual[chave]!.copyWith(
          quantidade: estadoAtual[chave]!.quantidade - 1,
        );
      }
      state = estadoAtual;
      _saveToPrefs();
    }
  }

  /// Esvazia o carrinho por inteiro.
  void clearCart() {
    state = {};
    _saveToPrefs();
  }

  /// Calcula o total de itens (somando as quantidades).
  int get totalItens =>
      state.values.fold(0, (sum, item) => sum + item.quantidade);

  /// Calcula o valor total do carrinho.
  double get totalValor =>
      state.values.fold(0.0, (sum, item) => sum + item.subtotal);
}

final cartProvider = NotifierProvider<CartNotifier, Map<String, CartItem>>(() {
  return CartNotifier();
});

/// Provider derivado para facilitar a leitura do total de itens (ex: badge no ícone)
final cartTotalItemsProvider = Provider<int>((ref) {
  return ref.watch(cartProvider.notifier).totalItens;
});

final cartTotalValueProvider = Provider<double>((ref) {
  return ref.watch(cartProvider.notifier).totalValor;
});
