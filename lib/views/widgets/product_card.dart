import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/produto.dart';
import '../../controllers/auth_controller.dart';
import 'package:williammodasshop/views/product_details_view.dart';

class ProductCard extends ConsumerWidget {
  final Produto produto;
  final bool isSearch;

  const ProductCard({super.key, required this.produto, this.isSearch = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(currentUserProvider).value?.isAdmin ?? false;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailsView(produto: produto),
          ),
        );
      },
      child: Container(
        color: Colors.transparent, // para o detector funcionar em toda a área
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.grey.shade200,
                    ),
                    child: Hero(
                      tag: isSearch ? 'search_product_image_${produto.id}' : 'product_image_${produto.id}',
                      child: produto.imagemUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: produto.imagemUrl,
                              fit: BoxFit.cover,
                              memCacheWidth: 400,
                              memCacheHeight: 400,
                              placeholder: (context, url) => const Center(
                                child: CircularProgressIndicator(color: Colors.black87),
                              ),
                              errorWidget: (context, url, error) =>
                                  const Icon(Icons.image_not_supported, color: Colors.grey),
                            )
                          : const Icon(Icons.image, size: 50, color: Colors.grey),
                    ),
                  ),
                  // Badge dinâmico: NOVO (7 dias) ou ATUALIZADO (2 dias)
                  Builder(builder: (ctx) {
                    final foiAtualizado = produto.dataAtualizacao != null &&
                        DateTime.now().difference(produto.dataAtualizacao!).inDays <= 2 &&
                        !produto.isNovo; // Não mostrar os dois ao mesmo tempo

                    if (!produto.isNovo && !foiAtualizado) return const SizedBox.shrink();

                    return Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: foiAtualizado ? const Color(0xFF1565C0) : Colors.black,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          foiAtualizado ? 'ATUALIZADO' : 'NOVO',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              produto.nome,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Builder(builder: (context) {
                    final tamanhosDisponiveis = produto.estoqueTamanhos.entries
                        .where((e) => e.value > 0)
                        .map((e) => e.key)
                        .toList();
                    final texto = tamanhosDisponiveis.isEmpty
                        ? 'Esgotado'
                        : 'Disponível: ${tamanhosDisponiveis.join(' · ')}';
                    return Text(
                      texto,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        color: tamanhosDisponiveis.isEmpty
                            ? const Color(0xFFC62828)
                            : const Color(0xFF5F6368),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    );
                  }),
                ),
                const SizedBox(width: 8),
                Text(
                  'R\$ ${produto.preco.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
            if (!isAdmin) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProductDetailsView(produto: produto),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    side: const BorderSide(color: Colors.black, width: 1),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  child: const Text('Adicionar ao carrinho'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
