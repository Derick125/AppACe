import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/navigation_controller.dart';
import '../models/cart_item.dart';
import '../models/pedido.dart';
import '../models/endereco.dart';
import '../repositories/firebase_repository.dart';
import '../utils/constants.dart';
import '../utils/shipping_calculator.dart';
import 'account_sections/addresses_view.dart';

class CartView extends ConsumerWidget {
  final VoidCallback? onGoToCatalog;
  final VoidCallback? onBack;
  const CartView({super.key, this.onGoToCatalog, this.onBack});

  Future<void> _finalizarPedido(BuildContext context, WidgetRef ref, Endereco endereco, double frete) async {
    final itens = ref.read(cartProvider).values.toList();
    if (itens.isEmpty) return;

    final user = ref.read(currentUserProvider).value;
    if (user == null) return;

    final total = ref.read(cartProvider.notifier).totalValor;

    // 1. Monta os itens do pedido
    final pedidoItens = itens.map((item) => PedidoItem(
      produtoId: item.produto.id,
      produtoNome: item.produto.nome,
      imagemUrl: item.produto.imagemUrl,
      tamanho: item.tamanho,
      quantidade: item.quantidade,
      precoUnitario: item.produto.preco,
    )).toList();

    // 2. Cria o objeto Pedido
    final pedido = Pedido(
      id: '',
      userId: user.id,
      userNome: user.nome,
      userEmail: user.email,
      itens: pedidoItens,
      total: total + frete, // Soma o frete ao total do pedido
      status: 'pendente',
      dataCriacao: DateTime.now(),
      enderecoEntrega: '${endereco.logradouro}, ${endereco.numero} - ${endereco.bairro}, ${endereco.cidade}-${endereco.estado}',
      valorFrete: frete,
    );

    // 3. Salva no Firestore e desconta estoque (com loading opcional)
    try {
      // Mostra um pequeno overlay de carregamento
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator(color: Colors.white)),
      );
      
      await ref.read(firebaseRepositoryProvider).criarPedido(pedido);
      
      if (context.mounted) Navigator.pop(context); // Remove o loading
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Remove o loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao registrar pedido: $e'), backgroundColor: const Color(0xFFC62828)),
        );
      }
      return;
    }

    // 4. Monta a mensagem para o WhatsApp
    final buffer = StringBuffer();
    buffer.writeln('Olá! Gostaria de finalizar o pedido registrado na loja:');
    buffer.writeln('');
    buffer.writeln('*RESUMO DO PEDIDO:*');
    for (final item in itens) {
      buffer.writeln('• ${item.produto.nome} (${item.tamanho}) x${item.quantidade} (R\$ ${item.produto.preco.toStringAsFixed(2).replaceAll('.', ',')})');
    }
    buffer.writeln('');
    buffer.writeln('*ENDEREÇO DE ENTREGA:*');
    buffer.writeln('${endereco.logradouro}, ${endereco.numero} ${endereco.complemento.isNotEmpty ? '(${endereco.complemento})' : ''}');
    buffer.writeln('Bairro: ${endereco.bairro} - ${endereco.cidade}/${endereco.estado}');
    buffer.writeln('CEP: ${endereco.cep}');
    buffer.writeln('');
    buffer.writeln('*VALORES:*');
    buffer.writeln('Subtotal: R\$ ${total.toStringAsFixed(2).replaceAll('.', ',')}');
    buffer.writeln('Frete: R\$ ${frete.toStringAsFixed(2).replaceAll('.', ',')}');
    buffer.writeln('*Total a Pagar: R\$ ${(total + frete).toStringAsFixed(2).replaceAll('.', ',')}*');
    buffer.writeln('');
    buffer.writeln('Aguardando confirmação e chave PIX para pagamento!');

    final uri = Uri.parse('https://wa.me/${AppConstants.storeWhatsAppNumber}?text=${Uri.encodeComponent(buffer.toString())}');
    
    if (context.mounted) {
      // Limpa o carrinho ANTES de abrir o WhatsApp para quando o usuário voltar estar limpo
      ref.read(cartProvider.notifier).clearCart();
      
      // Mostra diálogo de sucesso antes de redirecionar
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              const Icon(LucideIcons.checkCircle, color: Color(0xFF25D366), size: 64),
              const SizedBox(height: 24),
              const Text(
                'Pedido Confirmado!',
                style: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'Seu pedido foi registrado com sucesso. Agora vamos te levar ao WhatsApp para combinar a entrega e o pagamento.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368)),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                    if (onGoToCatalog != null) {
                      onGoToCatalog!();
                    } else {
                      if (!context.mounted) return;
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    }
                  },
                  icon: const Icon(LucideIcons.messageSquare, color: Colors.white, size: 18),
                  label: const Text(
                    'Avisar no WhatsApp',
                    style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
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
                    if (onGoToCatalog != null) {
                      onGoToCatalog!();
                    } else if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF1A1A1A)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'Voltar ao Catálogo',
                    style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }



  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final itens = cart.values.toList();
    final totalValor = ref.watch(cartTotalValueProvider);
    final totalItens = ref.watch(cartTotalItemsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black),
          onPressed: () {
            if (onBack != null) {
              onBack!();
            } else if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: Column(
          children: [
            const Text(
              'Meu Carrinho',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: Colors.black,
              ),
            ),
            if (totalItens > 0)
              Text(
                '$totalItens ${totalItens == 1 ? 'item' : 'itens'}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: Color(0xFF5F6368),
                ),
              ),
          ],
        ),
        actions: [
          if (itens.isNotEmpty)
            TextButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Limpar Carrinho', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold)),
                    content: const Text('Deseja remover todos os itens do carrinho?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancelar', style: TextStyle(color: Colors.black)),
                      ),
                      TextButton(
                        onPressed: () {
                          ref.read(cartProvider.notifier).clearCart();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Limpar', style: TextStyle(color: Color(0xFFC62828))),
                      ),
                    ],
                  ),
                );
              },
              child: const Text(
                'Limpar',
                style: TextStyle(fontFamily: 'Inter', color: Color(0xFFC62828), fontSize: 14),
              ),
            ),
        ],
      ),
      body: itens.isEmpty
          ? _buildEmptyCart(context, ref)
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(24),
                        itemCount: itens.length,
                        itemBuilder: (context, index) {
                          return _CartItemCard(item: itens[index]);
                        },
                      ),
                    ),
                    _buildOrderSummary(context, ref, totalValor),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildEmptyCart(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200, width: 2),
            ),
            child: const Icon(LucideIcons.shoppingCart, size: 56, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          const Text(
            'Seu carrinho está vazio',
            style: TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Adicione peças do catálogo\npara continuar suas compras.',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Inter', fontSize: 15, color: Color(0xFF5F6368), height: 1.5),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: () {
              if (onGoToCatalog != null) {
                onGoToCatalog!();
              } else {
                ref.read(navigationProvider.notifier).state = 0;
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              }
            },
            icon: const Icon(LucideIcons.layoutGrid, size: 18),
            label: const Text('Explorar Catálogo', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.black,
              side: const BorderSide(color: Colors.black),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(BuildContext context, WidgetRef ref, double total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Resumo do Pedido',
              style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Subtotal', style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368))),
                Text(
                  'R\$ ${total.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Entrega', style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368))),
                const Text('Calculado no checkout', style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368))),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.bold)),
                Text(
                  'R\$ ${total.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () {
                  final user = ref.read(currentUserProvider).value;
                  if (user == null) return;

                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => _EnderecoSelectorSheet(
                      userId: user.id,
                      totalItems: total,
                      onConfirm: (endereco, frete) {
                        Navigator.pop(ctx);
                        _finalizarPedido(context, ref, endereco, frete);
                      },
                    ),
                  );
                },
                icon: const Icon(LucideIcons.check, color: Colors.white, size: 20),
                label: const Text(
                  'Finalizar Pedido',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A1A1A),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  final CartItem item;
  const _CartItemCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Imagem do produto
          Container(
            width: 90,
            height: 110,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: item.produto.imagemUrl.isNotEmpty
                ? CachedNetworkImage(imageUrl: item.produto.imagemUrl, fit: BoxFit.cover)
                : const Icon(LucideIcons.image, color: Colors.grey),
          ),
          const SizedBox(width: 16),
          // Detalhes
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.produto.nome,
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => ref.read(cartProvider.notifier).removeItem(item.chave),
                      child: const Icon(LucideIcons.x, size: 18, color: Color(0xFF5F6368)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Tamanho: ${item.tamanho}',
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5F6368), fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'R\$ ${item.subtotal.toStringAsFixed(2).replaceAll('.', ',')}',
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
                    ),
                    // Controle de quantidade
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FAFD),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          _QtyButton(
                            icon: LucideIcons.minus,
                            onTap: () => ref.read(cartProvider.notifier).decrementQuantity(item.chave),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '${item.quantidade}',
                              style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                          ),
                          _QtyButton(
                            icon: LucideIcons.plus,
                            onTap: () => ref.read(cartProvider.notifier).incrementQuantity(item.chave),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EnderecoSelectorSheet extends ConsumerStatefulWidget {
  final String userId;
  final double totalItems;
  final void Function(Endereco, double) onConfirm;

  const _EnderecoSelectorSheet({
    required this.userId,
    required this.totalItems,
    required this.onConfirm,
  });

  @override
  ConsumerState<_EnderecoSelectorSheet> createState() => _EnderecoSelectorSheetState();
}

class _EnderecoSelectorSheetState extends ConsumerState<_EnderecoSelectorSheet> {
  Endereco? _enderecoSelecionado;
  double _frete = 0.0;

  void _selecionarEndereco(Endereco endereco) {
    setState(() {
      _enderecoSelecionado = endereco;
      _frete = ShippingCalculator.calcularFrete(endereco.bairro);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).padding.bottom + 24),
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Selecionar Endereço',
                style: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(LucideIcons.x),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<List<Endereco>>(
              stream: ref.read(firebaseRepositoryProvider).getUserEnderecos(widget.userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.black));
                }
                
                final enderecos = snapshot.data ?? [];
                if (enderecos.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.mapPinOff, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text(
                          'Nenhum endereço cadastrado.',
                          style: TextStyle(fontFamily: 'Inter', color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressesView()));
                          },
                          icon: const Icon(LucideIcons.plus, color: Colors.white),
                          label: const Text('Cadastrar Endereço', style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: enderecos.length,
                  itemBuilder: (context, index) {
                    final endereco = enderecos[index];
                    final isSelected = _enderecoSelecionado?.id == endereco.id;
                    return GestureDetector(
                      onTap: () => _selecionarEndereco(endereco),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.grey.shade100 : Colors.white,
                          border: Border.all(
                            color: isSelected ? Colors.black : Colors.grey.shade300,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? LucideIcons.checkCircle2 : LucideIcons.circle,
                              color: isSelected ? Colors.black : Colors.grey,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    endereco.titulo.isNotEmpty ? endereco.titulo : 'Endereço',
                                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${endereco.logradouro}, ${endereco.numero} - ${endereco.bairro}',
                                    style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: Colors.grey.shade700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_enderecoSelecionado != null) ...[
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Subtotal:', style: TextStyle(fontFamily: 'Inter', color: Colors.grey)),
                Text('R\$ ${widget.totalItems.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontFamily: 'Inter')),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Frete:', style: TextStyle(fontFamily: 'Inter', color: Colors.grey)),
                Text('R\$ ${_frete.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total:', style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.bold)),
                Text(
                  'R\$ ${(widget.totalItems + _frete).toStringAsFixed(2).replaceAll('.', ',')}',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => widget.onConfirm(_enderecoSelecionado!, _frete),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  'Confirmar Pedido',
                  style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ]
        ],
          ),
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, size: 14, color: const Color(0xFF1A1A1A)),
      ),
    );
  }
}
