import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider que gerencia o índice da aba ativa no [MainLayout].
/// Centralizar isso permite que qualquer tela (como Detalhes do Produto) 
/// possa mudar a aba ativa globalmente.
final navigationProvider = StateProvider<int>((ref) => 0);

/// Extensão para facilitar a troca de abas com nomes semânticos.
extension NavigationX on WidgetRef {
  void goToCatalog() => read(navigationProvider.notifier).state = 0;
  void goToCart() => read(navigationProvider.notifier).state = 1;
  void goToAccount() => read(navigationProvider.notifier).state = 2;
  void goToManagement() => read(navigationProvider.notifier).state = 2; // Admin tab
}
