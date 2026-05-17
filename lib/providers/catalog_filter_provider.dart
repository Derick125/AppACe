import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Categoria selecionada no filtro do catálogo.
/// Declarado aqui para ser compartilhado entre CatalogView e BannerCarousel.
final selectedCategoryProvider = StateProvider<String>((ref) => 'Todos');
