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
import '../providers/coupon_provider.dart';
import '../utils/app_alerts.dart';
import '../utils/app_theme.dart';
import '../utils/constants.dart';
import '../utils/shipping_calculator.dart';
import 'account_sections/addresses_view.dart';

// Provider local para forma de pagamento selecionada no checkout
final _pagamentoProvider = StateProvider<String>((ref) => 'pix');

class CartView extends ConsumerWidget {
  final VoidCallback? onGoToCatalog;
  final VoidCallback? onBack;
  const CartView({super.key, this.onGoToCatalog, this.onBack});

  /// Sequência: monta pedido → salva no Firestore (debita estoque) → limpa carrinho → abre WhatsApp.
  static const _labelPagamento = {
    'pix':      'PIX',
    'credito':  'Cartão de Crédito',
    'debito':   'Cartão de Débito',
    'dinheiro': 'Dinheiro / Entrega',
  };

  Future<void> _finalizarPedido(
    BuildContext context,
    WidgetRef ref,
    Endereco endereco,
    double frete,
  ) async {
    final itens = ref.read(cartProvider).values.toList();
    if (itens.isEmpty) return;

    final user = ref.read(currentUserProvider).value;
    if (user == null) return;

    final subtotal = ref.read(cartProvider.notifier).totalValor;
    final coupon = ref.read(couponProvider);
    final desconto = coupon.discountAmount(subtotal);
    final total = subtotal - desconto;
    final metodoPagamento = ref.read(_pagamentoProvider);

    final pedidoItens = itens.map((item) => PedidoItem(
      produtoId: item.produto.id,
      produtoNome: item.produto.nome,
      imagemUrl: item.produto.imagemUrl,
      tamanho: item.tamanho,
      quantidade: item.quantidade,
      precoUnitario: item.produto.preco,
    )).toList();

    final pedido = Pedido(
      id: '',
      userId: user.id,
      userNome: user.nome,
      userEmail: user.email,
      itens: pedidoItens,
      total: total + frete,
      status: 'pendente',
      dataCriacao: DateTime.now(),
      enderecoEntrega:
          '${endereco.logradouro}, ${endereco.numero} - ${endereco.bairro}, ${endereco.cidade}-${endereco.estado}',
      valorFrete: frete,
      metodoPagamento: metodoPagamento,
    );

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: AppSpacing.xl,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.lgAll,
              boxShadow: [
                BoxShadow(color: AppColors.black.withValues(alpha: 0.1), blurRadius: 20),
              ],
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.black, strokeWidth: 2),
                SizedBox(height: AppSpacing.base),
                Text('Registrando pedido...', style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
        ),
      );

      await ref.read(firebaseRepositoryProvider).criarPedido(pedido);

      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        final msg = e.toString().contains('Estoque insuficiente')
            ? e.toString().replaceFirst('Exception: ', '')
            : 'Não foi possível registrar o pedido. Tente novamente.';
        AppAlerts.showError(context, msg);
      }
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln('Olá! Gostaria de finalizar o pedido registrado na loja:');
    buffer.writeln('');
    buffer.writeln('*RESUMO DO PEDIDO:*');
    for (final item in itens) {
      buffer.writeln('• ${item.produto.nome} (${item.tamanho}) x${item.quantidade} (${formatPrice(item.produto.preco)})');
    }
    buffer.writeln('');
    buffer.writeln('*ENDEREÇO DE ENTREGA:*');
    buffer.writeln('${endereco.logradouro}, ${endereco.numero} ${endereco.complemento.isNotEmpty ? '(${endereco.complemento})' : ''}');
    buffer.writeln('Bairro: ${endereco.bairro} - ${endereco.cidade}/${endereco.estado}');
    buffer.writeln('CEP: ${endereco.cep}');
    buffer.writeln('');
    buffer.writeln('*VALORES:*');
    buffer.writeln('Subtotal: ${formatPrice(subtotal)}');
    if (coupon.isApplied) {
      buffer.writeln('Cupom (${coupon.code} -${coupon.discountPercent.toStringAsFixed(0)}%): -${formatPrice(desconto)}');
    }
    buffer.writeln('Frete: ${formatPrice(frete)}');
    buffer.writeln('*Total a Pagar: ${formatPrice(total + frete)}*');
    buffer.writeln('');
    buffer.writeln('*Forma de Pagamento:* ${_labelPagamento[metodoPagamento] ?? metodoPagamento}');

    final uri = Uri.parse(
      'https://wa.me/${AppConstants.storeWhatsAppNumber}?text=${Uri.encodeComponent(buffer.toString())}',
    );

    if (context.mounted) {
      ref.read(cartProvider.notifier).clearCart();

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.sm),
              const Icon(LucideIcons.checkCircle, color: AppColors.whatsapp, size: 64),
              const SizedBox(height: AppSpacing.xl),
              const Text('Pedido Confirmado!', style: AppTextStyles.headlineLarge),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Seu pedido foi registrado com sucesso. Agora vamos te levar ao WhatsApp para combinar a entrega e o pagamento.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                    if (onGoToCatalog != null) {
                      onGoToCatalog!();
                    } else {
                      if (!context.mounted) return;
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    }
                  },
                  icon: const Icon(LucideIcons.messageSquare, color: AppColors.surface, size: 18),
                  label: Text(
                    'Avisar no WhatsApp',
                    style: AppTextStyles.titleMedium.copyWith(color: AppColors.surface),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.whatsapp,
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
                    side: const BorderSide(color: AppColors.black),
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                  ),
                  child: Text(
                    'Voltar ao Catálogo',
                    style: AppTextStyles.titleMedium.copyWith(color: AppColors.black),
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
    final cart      = ref.watch(cartProvider);
    final itens     = cart.values.toList();
    final totalValor = ref.watch(cartTotalValueProvider);
    final totalItens = ref.watch(cartTotalItemsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: AppColors.black),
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
            const Text('Meu Carrinho', style: AppTextStyles.headlineLarge),
            if (totalItens > 0)
              Text(
                '$totalItens ${totalItens == 1 ? 'item' : 'itens'}',
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.normal,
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
                    title: const Text('Limpar Carrinho', style: AppTextStyles.titleLarge),
                    content: const Text(
                      'Deseja remover todos os itens do carrinho?',
                      style: AppTextStyles.bodyMedium,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancelar'),
                      ),
                      TextButton(
                        onPressed: () {
                          ref.read(cartProvider.notifier).clearCart();
                          Navigator.pop(ctx);
                        },
                        child: Text(
                          'Limpar',
                          style: AppTextStyles.titleMedium.copyWith(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                );
              },
              child: Text(
                'Limpar',
                style: AppTextStyles.titleMedium.copyWith(color: AppColors.error),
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
                        padding: const EdgeInsets.only(
                          left: AppSpacing.xl,
                          right: AppSpacing.xl,
                          top: AppSpacing.xl,
                          bottom: AppSpacing.xxxl,
                        ),
                        itemCount: itens.length,
                        itemBuilder: (context, index) => _CartItemCard(item: itens[index]),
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
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border, width: 2),
            ),
            child: const Icon(LucideIcons.shoppingCart, size: 56, color: AppColors.textDisabled),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text('Seu carrinho está vazio', style: AppTextStyles.displayMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Adicione peças do catálogo\npara continuar suas compras.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: AppSpacing.xxl),
          OutlinedButton.icon(
            onPressed: () {
              if (onGoToCatalog != null) {
                onGoToCatalog!();
              } else {
                ref.read(navigationProvider.notifier).state = 0;
                if (Navigator.canPop(context)) Navigator.pop(context);
              }
            },
            icon: const Icon(LucideIcons.layoutGrid, size: 18),
            label: const Text('Explorar Catálogo', style: AppTextStyles.titleMedium),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.black,
              side: const BorderSide(color: AppColors.black),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl, vertical: AppSpacing.base - 2),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(BuildContext context, WidgetRef ref, double total) {
    final coupon = ref.watch(couponProvider);
    final desconto = coupon.discountAmount(total);
    final totalComDesconto = total - desconto;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        MediaQuery.of(context).padding.bottom > 0 ? 0 : AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Resumo do Pedido', style: AppTextStyles.titleLarge),
            const SizedBox(height: AppSpacing.base),
            // ── Seletor de pagamento ──
            const _PaymentSelector(),
            const SizedBox(height: AppSpacing.base),
            // ── Campo de cupom ──
            _CouponField(coupon: coupon),
            const SizedBox(height: AppSpacing.base),
            // ── Linhas de resumo ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Subtotal', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
                Text(formatPrice(total), style: AppTextStyles.bodyMedium),
              ],
            ),
            if (coupon.isApplied) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Cupom (${coupon.code} -${coupon.discountPercent.toStringAsFixed(0)}%)',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.success),
                  ),
                  Text(
                    '-${formatPrice(desconto)}',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.success),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Entrega', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
                Text('Calculado no checkout', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.base),
              child: Divider(height: 1),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: AppTextStyles.headlineMedium),
                Text(formatPrice(totalComDesconto), style: AppTextStyles.headlineMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: () {
                  final user = ref.read(currentUserProvider).value;
                  if (user == null) return;

                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => _EnderecoSelectorSheet(
                      userId: user.id,
                      totalItems: totalComDesconto,
                      onConfirm: (endereco, frete) {
                        Navigator.pop(ctx);
                        _finalizarPedido(context, ref, endereco, frete);
                      },
                    ),
                  );
                },
                icon: const Icon(LucideIcons.check, color: AppColors.surface, size: 20),
                label: Text(
                  'Finalizar Pedido',
                  style: AppTextStyles.titleLarge.copyWith(color: AppColors.surface),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.base),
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
      margin: const EdgeInsets.only(bottom: AppSpacing.base),
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 90,
            height: 110,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.mdAll,
            ),
            child: item.produto.imagemUrl.isNotEmpty
                ? CachedNetworkImage(imageUrl: item.produto.imagemUrl, fit: BoxFit.cover)
                : const Icon(LucideIcons.image, color: AppColors.textDisabled),
          ),
          const SizedBox(width: AppSpacing.base),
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
                        style: AppTextStyles.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => ref.read(cartProvider.notifier).removeItem(item.chave),
                      child: const Icon(LucideIcons.x, size: 18, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md - 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(
                    'Tamanho: ${item.tamanho}',
                    style: AppTextStyles.labelLarge.copyWith(color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(formatPrice(item.subtotal), style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppRadius.smAll,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          _QtyButton(
                            icon: LucideIcons.minus,
                            onTap: () => ref.read(cartProvider.notifier).decrementQuantity(item.chave),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                            child: Text('${item.quantidade}', style: AppTextStyles.titleMedium),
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
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
          ),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            MediaQuery.of(context).padding.bottom + AppSpacing.xl,
          ),
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Selecionar Endereço', style: AppTextStyles.headlineLarge),
                  IconButton(
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.base),
              Expanded(
                child: StreamBuilder<List<Endereco>>(
                  stream: ref.read(firebaseRepositoryProvider).getUserEnderecos(widget.userId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.black));
                    }

                    final enderecos = snapshot.data ?? [];
                    if (enderecos.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(LucideIcons.mapPinOff, size: 48, color: AppColors.textDisabled),
                            const SizedBox(height: AppSpacing.base),
                            Text(
                              'Nenhum endereço cadastrado.',
                              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: AppSpacing.base),
                            FilledButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const AddressesView()),
                                );
                              },
                              icon: const Icon(LucideIcons.plus, color: AppColors.surface),
                              label: Text(
                                'Cadastrar Endereço',
                                style: AppTextStyles.titleMedium.copyWith(color: AppColors.surface),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.black,
                                shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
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
                            margin: const EdgeInsets.only(bottom: AppSpacing.md),
                            padding: const EdgeInsets.all(AppSpacing.base),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.background : AppColors.surface,
                              border: Border.all(
                                color: isSelected ? AppColors.black : AppColors.border,
                                width: isSelected ? 2 : 1,
                              ),
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isSelected ? LucideIcons.checkCircle2 : LucideIcons.circle,
                                  color: isSelected ? AppColors.black : AppColors.textSecondary,
                                ),
                                const SizedBox(width: AppSpacing.base),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        endereco.titulo.isNotEmpty ? endereco.titulo : 'Endereço',
                                        style: AppTextStyles.titleMedium,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        '${endereco.logradouro}, ${endereco.numero} - ${endereco.bairro}',
                                        style: AppTextStyles.bodySmall,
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
                const Divider(height: AppSpacing.xxl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Subtotal:', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
                    Text(formatPrice(widget.totalItems), style: AppTextStyles.bodyMedium),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Frete:', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
                    Text(formatPrice(_frete), style: AppTextStyles.titleMedium),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total:', style: AppTextStyles.headlineMedium),
                    Text(formatPrice(widget.totalItems + _frete), style: AppTextStyles.headlineMedium),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: () => widget.onConfirm(_enderecoSelecionado!, _frete),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.black,
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                    ),
                    child: Text(
                      'Confirmar Pedido',
                      style: AppTextStyles.titleLarge.copyWith(color: AppColors.surface),
                    ),
                  ),
                ),
              ],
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
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Icon(icon, size: 14, color: AppColors.black),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Campo de Cupom de Desconto
// ─────────────────────────────────────────────────────────────

class _CouponField extends ConsumerStatefulWidget {
  final CouponState coupon;
  const _CouponField({required this.coupon});

  @override
  ConsumerState<_CouponField> createState() => _CouponFieldState();
}

class _CouponFieldState extends ConsumerState<_CouponField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coupon = widget.coupon;

    if (coupon.isApplied) {
      return Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.08),
          borderRadius: AppRadius.smAll,
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(LucideIcons.tag, size: 18, color: AppColors.success),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cupom aplicado: ${coupon.code}',
                    style: AppTextStyles.titleMedium
                        .copyWith(color: AppColors.success),
                  ),
                  Text(
                    '${coupon.discountPercent.toStringAsFixed(0)}% de desconto',
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppColors.success),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(LucideIcons.x,
                  size: 18, color: AppColors.textSecondary),
              onPressed: () {
                _controller.clear();
                ref.read(couponProvider.notifier).remove();
              },
              tooltip: 'Remover cupom',
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _controller,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'Código do cupom',
                  hintStyle: AppTextStyles.bodySmall,
                  prefixIcon: const Icon(LucideIcons.tag,
                      size: 18, color: AppColors.textSecondary),
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.smAll,
                    borderSide:
                        const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.smAll,
                    borderSide:
                        const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.smAll,
                    borderSide:
                        const BorderSide(color: AppColors.black, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.base,
                      vertical: AppSpacing.md),
                ),
                style: AppTextStyles.bodyMedium,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: coupon.isLoading
                    ? null
                    : () => ref
                        .read(couponProvider.notifier)
                        .apply(_controller.text),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.border,
                  shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.smAll),
                ),
                child: coupon.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text('Aplicar',
                        style: AppTextStyles.labelLarge
                            .copyWith(color: Colors.white)),
              ),
            ),
          ],
        ),
        if (coupon.error != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            coupon.error!,
            style:
                AppTextStyles.labelSmall.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Seletor de Forma de Pagamento
// ─────────────────────────────────────────────────────────────

class _PaymentSelector extends ConsumerWidget {
  const _PaymentSelector();

  static const _opcoes = [
    ('pix',      'PIX',                Icons.pix,              'Desconto PIX'),
    ('credito',  'Crédito',            LucideIcons.creditCard, 'Até 6x'),
    ('debito',   'Débito',             LucideIcons.creditCard, null),
    ('dinheiro', 'Dinheiro',           Icons.payments_outlined, 'Na entrega'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selecionado = ref.watch(_pagamentoProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Forma de Pagamento',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: AppSpacing.sm,
          mainAxisSpacing: AppSpacing.sm,
          childAspectRatio: 2.8,
          children: _opcoes.map((op) {
            final (key, label, icon, badge) = op;
            final isSelected = selecionado == key;
            return GestureDetector(
              onTap: () =>
                  ref.read(_pagamentoProvider.notifier).state = key,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.black
                      : AppColors.background,
                  borderRadius: AppRadius.smAll,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.black
                        : AppColors.border,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            label,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (badge != null)
                            Text(
                              badge,
                              style: AppTextStyles.caption.copyWith(
                                color: isSelected
                                    ? Colors.white70
                                    : AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
