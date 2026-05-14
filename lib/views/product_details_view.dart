import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/navigation_controller.dart';
import '../controllers/product_controller.dart';
import '../models/produto.dart';
import 'management_view.dart';

class ProductDetailsView extends ConsumerStatefulWidget {
  final Produto produto;

  const ProductDetailsView({super.key, required this.produto});

  @override
  ConsumerState<ProductDetailsView> createState() => _ProductDetailsViewState();
}

class _ProductDetailsViewState extends ConsumerState<ProductDetailsView> {
  String? _tamanhoSelecionado;

  void _comprarAgora(BuildContext context, Produto produto) {
    if (_tamanhoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecione um tamanho antes de comprar.')),
      );
      return;
    }

    final sucesso = ref.read(cartProvider.notifier).addItem(produto, _tamanhoSelecionado!);
    if (!sucesso) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Desculpe, não há mais estoque disponível para este tamanho.'),
          backgroundColor: Color(0xFFC62828),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    
    // Volta para o catálogo e muda a aba para o carrinho (índice 1)
    Navigator.pop(context);
    ref.read(navigationProvider.notifier).state = 1;
  }

  void _mostrarDialogCarrinho(BuildContext context, Produto produto) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            const Icon(LucideIcons.shoppingBag, color: Color(0xFF1A1A1A), size: 64),
            const SizedBox(height: 24),
            const Text(
              'Item Adicionado!',
              style: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              '${produto.nome} foi para o seu carrinho.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368)),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx); // fecha dialog
                  Navigator.pop(context); // fecha produto
                  ref.read(navigationProvider.notifier).state = 1; // vai pro carrinho
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A1A1A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text(
                  'Ir para o Carrinho',
                  style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF1A1A1A)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  'Continuar Comprando',
                  style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSizeChip(String label, int estoque) {
    final bool isActive = _tamanhoSelecionado == label;
    final bool isAvailable = estoque > 0;

    return GestureDetector(
      onTap: isAvailable
          ? () {
              setState(() {
                _tamanhoSelecionado = label;
              });
            }
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive
                ? Colors.black
                : isAvailable
                    ? Colors.grey.shade300
                    : Colors.grey.shade200,
            width: isActive ? 2.0 : 1.0,
          ),
          color: isActive
              ? Colors.black
              : isAvailable
                  ? Colors.white
                  : Colors.grey.shade100,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: isActive
                ? Colors.white
                : isAvailable
                    ? Colors.black87
                    : Colors.grey.shade400,
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAFD),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: Colors.black87),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final produtosAsync = ref.watch(produtosProvider);

    // Fecha a tela de forma segura se o produto for excluído (fora do build)
    ref.listen(produtosProvider, (_, next) {
      next.whenData((lista) {
        final aindaExiste = lista.any((item) => item.id == widget.produto.id);
        if (!aindaExiste && context.mounted) {
          Navigator.of(context).pop();
        }
      });
    });

    final produtoAtualizado = produtosAsync.maybeWhen(
      data: (lista) => lista.firstWhere(
        (item) => item.id == widget.produto.id,
        orElse: () => widget.produto,
      ),
      orElse: () => widget.produto,
    );
    final p = produtoAtualizado;
    final tamanhos = p.estoqueTamanhos.entries.toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'William Modas',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.black,
          ),
        ),
        actions: [
          Builder(
            builder: (context) {
              final isAdmin = ref.watch(currentUserProvider).value?.isAdmin ?? false;

              if (isAdmin) {
                // Admin: botão de editar o produto
                return IconButton(
                  icon: const Icon(LucideIcons.pencil, color: Colors.black),
                  tooltip: 'Editar Produto',
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: const Color(0xFFF7FAFD),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                      ),
                      builder: (_) => ProductFormSheet(produto: widget.produto),
                    );
                  },
                );
              }

              // Cliente: botão do carrinho com badge
              final cartCount = ref.watch(cartTotalItemsProvider);
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.shoppingCart, color: Colors.black),
                    onPressed: () {
                      ref.read(navigationProvider.notifier).state = 1; // Vai para aba carrinho
                      Navigator.pop(context); // Fecha a tela de detalhes
                    },
                  ),
                  if (cartCount > 0)
                    Positioned(
                      top: 8,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Color(0xFF1A1A1A),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          cartCount > 9 ? '9+' : '$cartCount',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],

      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  child: Hero(
                    tag: 'product_image_${p.id}',
                    child: p.imagemUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: p.imagemUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey.shade200,
                              child: const Center(child: CircularProgressIndicator()),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                            ),
                          )
                        : Container(
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.image, size: 100, color: Colors.grey),
                          ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'NEW ARRIVAL',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF5F6368),
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        'R\$ ${p.preco.toStringAsFixed(2).replaceAll('.', ',')}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.nome,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(6)),
                        child: Text(p.genero, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF5F6368))),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(6)),
                        child: Text(p.publico, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF5F6368))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Detalhes / Descrição
                  const Text(
                    'DESCRIÇÃO',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.descricao,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      height: 1.5,
                      color: Color(0xFF5F6368),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Composição
                  if (p.composicao.isNotEmpty) ...[
                    const Text(
                      'COMPOSIÇÃO',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      p.composicao,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: Color(0xFF5F6368),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Guia de Medidas
                  if (p.guiaMedidas.isNotEmpty) ...[
                    const Text(
                      'TABELA DE TAMANHOS',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Text(
                        p.guiaMedidas,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          height: 1.5,
                          color: Color(0xFF5F6368),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  const Text(
                    'SELECIONE O TAMANHO',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (tamanhos.isEmpty)
                    const Text('Tamanhos não configurados.', style: TextStyle(fontFamily: 'Inter', color: Colors.red))
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: tamanhos.map((entry) {
                        return _buildSizeChip(entry.key, entry.value);
                      }).toList(),
                    ),
                    
                  if (_tamanhoSelecionado != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(LucideIcons.packageCheck, size: 16, color: Color(0xFF25D366)),
                        const SizedBox(width: 6),
                        Text(
                          'Estoque disponível: ${p.estoqueTamanhos[_tamanhoSelecionado]}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF25D366),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 32),
                  Row(
                    children: [
                      _buildFeatureCard(LucideIcons.truck, 'FRETE GRÁTIS\nEntrega em todo o Brasil'),
                      const SizedBox(width: 12),
                      _buildFeatureCard(LucideIcons.award, 'QUALIDADE PREMIUM\n100% Garantido'),
                    ],
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context, p),
    );
  }

  Widget _buildBottomBar(BuildContext context, Produto p) {
    final isAdmin = ref.watch(currentUserProvider).value?.isAdmin ?? false;

    // Administradores não vêm botões de compra
    if (isAdmin) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF7FAFD),
            border: Border(top: BorderSide(color: Colors.grey.shade200)),
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                // Botão: Adicionar ao Carrinho
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _tamanhoSelecionado == null
                        ? null
                        : () {
                            final sucesso = ref.read(cartProvider.notifier).addItem(p, _tamanhoSelecionado!);
                            
                            if (!sucesso) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Desculpe, não há mais estoque disponível para este tamanho.'),
                                  backgroundColor: Color(0xFFC62828),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }

                            _mostrarDialogCarrinho(context, p);
                          },
                    icon: const Icon(LucideIcons.shoppingBag, size: 18),
                    label: const Text('Carrinho', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1A1A1A),
                      side: const BorderSide(color: Color(0xFF1A1A1A), width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      disabledForegroundColor: Colors.grey.shade400,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Botão: Comprar Agora
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _tamanhoSelecionado == null ? null : () => _comprarAgora(context, p),
                    icon: const Icon(LucideIcons.creditCard, color: Colors.white, size: 18),
                    label: const Text(
                      'Comprar Agora',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A1A1A),
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade500,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
