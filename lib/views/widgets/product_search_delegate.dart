import 'package:flutter/material.dart';
import '../../models/produto.dart';
import 'product_card.dart';

class ProductSearchDelegate extends SearchDelegate<Produto?> {
  final List<Produto> produtos;

  ProductSearchDelegate(this.produtos)
      : super(
          searchFieldLabel: 'Buscar roupas...',
          searchFieldStyle: const TextStyle(fontFamily: 'Inter', fontSize: 16),
        );

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF7FAFD),
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          color: Colors.black,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: TextStyle(fontFamily: 'Inter', color: Colors.grey),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear, color: Colors.black),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back, color: Colors.black),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildBody();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildBody();
  }

  Widget _buildBody() {
    final lowerQuery = query.toLowerCase().trim();
    
    final results = produtos.where((p) {
      if (lowerQuery.isEmpty) return true;
      return p.nome.toLowerCase().contains(lowerQuery) ||
             p.descricao.toLowerCase().contains(lowerQuery) ||
             p.categoria.toLowerCase().contains(lowerQuery) ||
             p.genero.toLowerCase().contains(lowerQuery) ||
             p.publico.toLowerCase().contains(lowerQuery);
    }).toList();

    if (results.isEmpty) {
      return Container(
        color: const Color(0xFFF7FAFD),
        child: Center(
          child: Text(
            'Nenhum produto encontrado para "$query".',
            style: const TextStyle(fontFamily: 'Inter', fontSize: 16, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Container(
      color: const Color(0xFFF7FAFD),
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          childAspectRatio: 0.58,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: results.length,
        itemBuilder: (context, index) {
          return ProductCard(produto: results[index], isSearch: true);
        },
      ),
    );
  }
}
