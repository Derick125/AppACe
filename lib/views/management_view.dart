import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/order_controller.dart';
import '../controllers/product_controller.dart';
import '../models/banner_ad.dart';
import '../models/banner_model.dart';
import '../models/pedido.dart';
import '../models/produto.dart';
import '../providers/banner_ads_provider.dart';
import '../providers/banners_provider.dart';
import '../repositories/firebase_repository.dart';
import '../tools/seed_data.dart';
import '../utils/app_alerts.dart';
import '../utils/app_theme.dart';
import 'widgets/status_badge.dart';

/// Painel do Administrador — CRUD de produtos e gestão de pedidos.
class ManagementView extends ConsumerStatefulWidget {
  const ManagementView({super.key});

  @override
  ConsumerState<ManagementView> createState() => _ManagementViewState();
}

class _ManagementViewState extends ConsumerState<ManagementView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showDeleteDialog(Produto produto) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        contentPadding: const EdgeInsets.all(AppSpacing.xl),
        title: const Column(
          children: [
            Icon(LucideIcons.alertTriangle, color: AppColors.error, size: 32),
            SizedBox(height: AppSpacing.base),
            Text('Excluir Produto?', style: AppTextStyles.headlineMedium),
          ],
        ),
        content: Text(
          'Tem certeza que deseja excluir este produto? Esta ação não poderá ser desfeita e o produto será removido permanentemente do catálogo.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: AppTextStyles.titleMedium),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
            ),
            child: Text(
              'Sim',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.surface,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref
          .read(productControllerProvider.notifier)
          .deleteProduto(produto.id, produto.imagemUrl);
    }
  }

  /// Abre o formulário de produto em um bottom sheet modal.
  void _showProductForm([Produto? produto]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (context) => ProductFormSheet(produto: produto),
    );
  }

  @override
  Widget build(BuildContext context) {
    final produtosAsync = ref.watch(produtosProvider);
    final pedidosAsync = ref.watch(todosPedidosProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Painel de Controle',
          style: AppTextStyles.headlineLarge,
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.black,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: AppTextStyles.bodySmall,
          indicatorColor: AppColors.black,
          indicatorWeight: 2,
          tabs: const [
            Tab(icon: Icon(LucideIcons.boxes, size: 18), text: 'Produtos'),
            Tab(
              icon: Icon(LucideIcons.clipboardList, size: 18),
              text: 'Pedidos',
            ),
            Tab(icon: Icon(LucideIcons.barChart2, size: 18), text: 'Dashboard'),
            Tab(icon: Icon(LucideIcons.tag, size: 18), text: 'Cupons'),
            Tab(icon: Icon(LucideIcons.image, size: 18), text: 'Banners'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildProdutosTab(produtosAsync),
              _buildPedidosTab(pedidosAsync),
              _DashboardTab(pedidos: pedidosAsync.valueOrNull ?? []),
              const _CuponsTab(),
              const _BannersTab(),
            ],
          ),
        ),
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          if (_tabController.index == 0) {
            return FloatingActionButton.extended(
              onPressed: () => _showProductForm(),
              backgroundColor: AppColors.black,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
              icon: const Icon(
                LucideIcons.plus,
                color: AppColors.surface,
                size: 20,
              ),
              label: Text(
                'Novo Produto',
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.surface,
                ),
              ),
            );
          }
          if (_tabController.index == 4) {
            return FloatingActionButton.extended(
              onPressed: () => _BannersTab.showBannerDialog(context, ref),
              backgroundColor: AppColors.black,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
              icon: const Icon(
                LucideIcons.plus,
                color: AppColors.surface,
                size: 20,
              ),
              label: Text(
                'Novo Banner',
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.surface,
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildProdutosTab(AsyncValue<List<Produto>> produtosAsync) {
    return produtosAsync.when(
      data: (produtos) {
        if (produtos.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  LucideIcons.packageOpen,
                  size: 64,
                  color: AppColors.textDisabled,
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  'Nenhum produto cadastrado.',
                  style: AppTextStyles.titleLarge.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.sm,
          ),
          itemCount: produtos.length,
          itemBuilder: (context, index) {
            final p = produtos[index];
            final totalEstoque = p.estoqueTamanhos.values.fold<int>(
              0,
              (sum, val) => sum + val,
            );

            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.base),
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
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.base),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: p.imagemUrl.isNotEmpty
                          ? Image.network(p.imagemUrl, fit: BoxFit.cover)
                          : const Icon(
                              LucideIcons.image,
                              color: AppColors.textDisabled,
                            ),
                    ),
                    const SizedBox(width: AppSpacing.base),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nome,
                            style: AppTextStyles.bodyLarge.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            formatPrice(p.preco),
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: totalEstoque > 0
                                  ? AppColors.success.withValues(alpha: 0.1)
                                  : AppColors.error.withValues(alpha: 0.1),
                              borderRadius: AppRadius.smAll,
                            ),
                            child: Text(
                              totalEstoque > 0
                                  ? '$totalEstoque em estoque'
                                  : 'Esgotado',
                              style: AppTextStyles.caption.copyWith(
                                color: totalEstoque > 0
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        IconButton(
                          icon: const Icon(
                            LucideIcons.pencil,
                            size: 20,
                            color: AppColors.black,
                          ),
                          onPressed: () => _showProductForm(p),
                          tooltip: 'Editar',
                        ),
                        IconButton(
                          icon: const Icon(
                            LucideIcons.trash2,
                            size: 20,
                            color: AppColors.error,
                          ),
                          onPressed: () => _showDeleteDialog(p),
                          tooltip: 'Excluir',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.black),
      ),
      error: (e, st) => Center(child: Text('Erro: $e')),
    );
  }

  Widget _buildPedidosTab(AsyncValue<List<Pedido>> pedidosAsync) {
    return pedidosAsync.when(
      data: (pedidos) {
        if (pedidos.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  LucideIcons.clipboardList,
                  size: 64,
                  color: AppColors.textDisabled,
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  'Nenhum pedido recebido ainda.',
                  style: AppTextStyles.titleLarge.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: pedidos.length,
          itemBuilder: (context, index) =>
              _AdminPedidoCard(pedido: pedidos[index]),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.black),
      ),
      error: (e, _) => Center(child: Text('Erro: $e')),
    );
  }
}

/// Card de pedido no painel admin — exibe cliente, itens, total e permite alterar o status.
class _AdminPedidoCard extends ConsumerWidget {
  final Pedido pedido;
  const _AdminPedidoCard({required this.pedido});

  static const _statusOptions = [
    'pendente',
    'confirmado',
    'em_preparo',
    'enviado',
    'entregue',
    'cancelado',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataFormatada = DateFormat(
      'dd/MM/yyyy · HH:mm',
    ).format(pedido.dataCriacao);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.base),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: cliente, email e data
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.base,
              vertical: AppSpacing.md,
            ),
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadius.lg),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pedido.userNome.isNotEmpty ? pedido.userNome : 'Cliente',
                      style: AppTextStyles.titleMedium,
                    ),
                    Text(pedido.userEmail, style: AppTextStyles.labelSmall),
                  ],
                ),
                Text(dataFormatada, style: AppTextStyles.labelSmall),
              ],
            ),
          ),
          // Itens e total
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.base,
              vertical: AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...pedido.itens.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(
                      '• ${item.produtoNome} (${item.tamanho}) x${item.quantidade}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Total: ${formatPrice(pedido.total)}',
                  style: AppTextStyles.titleMedium,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Seletor de status
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.base,
              vertical: AppSpacing.md,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatusBadge(status: pedido.status),
                DropdownButton<String>(
                  value: pedido.status,
                  underline: const SizedBox(),
                  borderRadius: AppRadius.mdAll,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  hint: Text('Alterar status', style: AppTextStyles.bodySmall),
                  items: _statusOptions
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(StatusInfo.labelOf(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (novoStatus) async {
                    if (novoStatus == null || novoStatus == pedido.status) {
                      return;
                    }
                    await ref
                        .read(firebaseRepositoryProvider)
                        .atualizarStatusPedido(pedido.id, novoStatus);
                    if (context.mounted) {
                      AppAlerts.showStatusUpdate(
                        context,
                        StatusInfo.labelOf(novoStatus),
                        StatusInfo.colorOf(novoStatus),
                        StatusInfo.iconOf(novoStatus),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Formulário de adição/edição de produto, exibido como bottom sheet modal.
class ProductFormSheet extends ConsumerStatefulWidget {
  final Produto? produto;
  const ProductFormSheet({super.key, this.produto});

  @override
  ConsumerState<ProductFormSheet> createState() => ProductFormSheetState();
}

class ProductFormSheetState extends ConsumerState<ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nomeC;
  late TextEditingController _descC;
  late TextEditingController _composicaoC;
  late TextEditingController _guiaMedidasC;
  late TextEditingController _precoC;

  final List<String> _tamanhosDisponiveis = [
    'PP',
    'P',
    'M',
    'G',
    'GG',
    '36',
    '38',
    '40',
    '42',
    '44',
    '46',
  ];
  final Map<String, TextEditingController> _estoqueControllers = {};

  bool _visivel = true;
  bool _isDuplicado = false;
  String _categoria = 'Outros';
  final List<String> _categoriasDisponiveis = [
    'Blusas',
    'Calças',
    'Shorts',
    'Sapatos',
    'Conjuntos',
    'Acessórios',
    'Outros',
  ];
  String _genero = 'Unissex';
  String _publico = 'Adulto';
  File? _imageFile;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final p = widget.produto;
    _nomeC = TextEditingController(text: p?.nome ?? '');
    _descC = TextEditingController(text: p?.descricao ?? '');
    _composicaoC = TextEditingController(text: p?.composicao ?? '');
    _guiaMedidasC = TextEditingController(text: p?.guiaMedidas ?? '');
    _precoC = TextEditingController(
      text: p != null ? p.preco.toStringAsFixed(2).replaceAll('.', ',') : '',
    );

    for (var tamanho in _tamanhosDisponiveis) {
      final valorEstoque = (p != null && p.estoqueTamanhos.containsKey(tamanho))
          ? p.estoqueTamanhos[tamanho].toString()
          : '';
      _estoqueControllers[tamanho] = TextEditingController(text: valorEstoque);
    }

    _categoria = p?.categoria ?? 'Outros';
    _genero = p?.genero ?? 'Unissex';
    _publico = p?.publico ?? 'Adulto';
  }

  @override
  void dispose() {
    _nomeC.dispose();
    _descC.dispose();
    _composicaoC.dispose();
    _guiaMedidasC.dispose();
    _precoC.dispose();
    for (var controller in _estoqueControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage(ImageSource src) async {
    final picked = await _picker.pickImage(source: src);
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  /// Valida e salva o produto. Cria um novo produto ou atualiza o existente.
  void _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final Map<String, int> estoqueSalvar = {};
    for (var tamanho in _tamanhosDisponiveis) {
      final texto = _estoqueControllers[tamanho]!.text.trim();
      if (texto.isNotEmpty) {
        final qtd = int.tryParse(texto);
        if (qtd != null) {
          if (qtd < 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('O estoque não pode ser negativo.')),
            );
            return;
          }
          estoqueSalvar[tamanho] = qtd;
        }
      }
    }

    if (estoqueSalvar.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe o estoque de pelo menos um tamanho.'),
        ),
      );
      return;
    }

    final precoParse = double.tryParse(_precoC.text.replaceAll(',', '.'));
    if (precoParse == null || precoParse <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe um preço válido e maior que zero.'),
        ),
      );
      return;
    }

    final p = Produto(
      id: widget.produto?.id ?? '',
      nome: _nomeC.text.trim(),
      descricao: _descC.text.trim(),
      composicao: _composicaoC.text.trim(),
      guiaMedidas: _guiaMedidasC.text.trim(),
      estoqueTamanhos: estoqueSalvar,
      preco: double.parse(_precoC.text.replaceAll(',', '.')),
      imagemUrl: widget.produto?.imagemUrl ?? '',
      dataCadastro: widget.produto?.dataCadastro ?? DateTime.now(),
      categoria: _categoria,
      genero: _genero,
      publico: _publico,
    );

    Navigator.pop(context);

    if (widget.produto == null || _isDuplicado) {
      await ref
          .read(productControllerProvider.notifier)
          .addProduto(p, _imageFile);
    } else {
      await ref
          .read(productControllerProvider.notifier)
          .updateProduto(p.id, p.toMap(), _imageFile);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.base,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(LucideIcons.x),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      widget.produto == null
                          ? 'Adicionar Produto'
                          : 'Editar Produto',
                      style: AppTextStyles.headlineMedium,
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Mais opções',
                      icon: const Icon(LucideIcons.moreVertical),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.mdAll,
                      ),
                      onSelected: (value) async {
                        if (value == 'excluir' && widget.produto != null) {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text(
                                'Excluir Produto?',
                                style: AppTextStyles.headlineMedium,
                              ),
                              content: const Text(
                                'Esta ação é permanente.',
                                style: AppTextStyles.bodyMedium,
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancelar'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(
                                    'Excluir',
                                    style: AppTextStyles.titleMedium.copyWith(
                                      color: AppColors.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            // Fecha o modal antes da exclusão para feedback visual imediato
                            if (context.mounted) Navigator.pop(context);
                            await ref
                                .read(productControllerProvider.notifier)
                                .deleteProduto(
                                  widget.produto!.id,
                                  widget.produto!.imagemUrl,
                                );
                          }
                        } else if (value == 'duplicar' &&
                            widget.produto != null) {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text(
                                'Duplicar Produto?',
                                style: AppTextStyles.headlineMedium,
                              ),
                              content: const Text(
                                'O formulário será mantido, mas as imagens e o ID serão reiniciados para salvar como um novo item.',
                                style: AppTextStyles.bodyMedium,
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Cancelar'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    setState(() {
                                      _isDuplicado = true;
                                      _imageFile = null;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Modo Duplicação: Altere os dados e salve como novo.',
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Duplicar'),
                                ),
                              ],
                            ),
                          );
                        } else if (value == 'limpar') {
                          setState(() {
                            _nomeC.clear();
                            _descC.clear();
                            _composicaoC.clear();
                            _guiaMedidasC.clear();
                            _precoC.clear();
                            _imageFile = null;
                            _isDuplicado = false;
                            for (var c in _estoqueControllers.values) {
                              c.clear();
                            }
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Formulário limpo.')),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        if (widget.produto != null)
                          const PopupMenuItem(
                            value: 'duplicar',
                            child: Row(
                              children: [
                                Icon(LucideIcons.copy, size: 18),
                                SizedBox(width: AppSpacing.md),
                                Text('Duplicar Produto'),
                              ],
                            ),
                          ),
                        if (widget.produto != null)
                          PopupMenuItem(
                            value: 'excluir',
                            child: Row(
                              children: [
                                const Icon(
                                  LucideIcons.trash2,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  'Excluir Produto',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const PopupMenuItem(
                          value: 'limpar',
                          child: Row(
                            children: [
                              Icon(LucideIcons.eraser, size: 18),
                              SizedBox(width: AppSpacing.md),
                              Text('Limpar Formulário'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Seletor de imagem do produto
                        GestureDetector(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (ctx) => Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(LucideIcons.camera),
                                    title: const Text('Câmera'),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _pickImage(ImageSource.camera);
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(LucideIcons.image),
                                    title: const Text('Galeria'),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _pickImage(ImageSource.gallery);
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            height: 200,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppRadius.mdAll,
                              border: Border.all(
                                color: AppColors.border,
                                width: 2,
                              ),
                            ),
                            child: _imageFile != null
                                ? ClipRRect(
                                    borderRadius: AppRadius.mdAll,
                                    child: Image.file(
                                      _imageFile!,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : (widget.produto != null &&
                                      widget.produto!.imagemUrl.isNotEmpty)
                                ? ClipRRect(
                                    borderRadius: AppRadius.mdAll,
                                    child: Image.network(
                                      widget.produto!.imagemUrl,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            LucideIcons.camera,
                                            size: 32,
                                            color: AppColors.textSecondary,
                                          ),
                                          SizedBox(width: AppSpacing.base),
                                          Icon(
                                            LucideIcons.image,
                                            size: 32,
                                            color: AppColors.textSecondary,
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: AppSpacing.base),
                                      Text(
                                        'Clique para carregar fotos do produto\n(Recomendado 3:4)',
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.labelLarge,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          'Nome do Produto',
                          style: AppTextStyles.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: _nomeC,
                          decoration: const InputDecoration(
                            hintText: 'Ex: Vestido Midi Floral',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Text('Descrição', style: AppTextStyles.labelLarge),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: _descC,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText:
                                'Detalhes sobre tecido, caimento e estilo...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Text('Composição', style: AppTextStyles.labelLarge),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: _composicaoC,
                          decoration: const InputDecoration(
                            hintText: 'Ex: 100% Algodão',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Text(
                          'Guia de Medidas (Opcional)',
                          style: AppTextStyles.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: _guiaMedidasC,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: 'Ex: P: Busto 88cm | M: Busto 92cm...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          'Estoque por Tamanho',
                          style: AppTextStyles.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Deixe em branco os tamanhos não disponíveis.',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.base,
                          children: _tamanhosDisponiveis.map((tamanho) {
                            return SizedBox(
                              width: 80,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    tamanho,
                                    style: AppTextStyles.labelLarge,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  TextFormField(
                                    controller: _estoqueControllers[tamanho],
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    decoration: const InputDecoration(
                                      hintText: '0',
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 8,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text('Preço', style: AppTextStyles.labelLarge),
                        const SizedBox(height: AppSpacing.sm),
                        TextFormField(
                          controller: _precoC,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            prefixText: 'R\$ ',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Obrigatório';
                            final numValue = double.tryParse(
                              v.replaceAll(',', '.'),
                            );
                            if (numValue == null || numValue <= 0) {
                              return 'Preço inválido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text('Categorização', style: AppTextStyles.labelLarge),
                        const SizedBox(height: AppSpacing.md),
                        DropdownButtonFormField<String>(
                          initialValue: _categoria,
                          decoration: const InputDecoration(
                            labelText: 'Departamento (Categoria)',
                            border: OutlineInputBorder(),
                          ),
                          items: _categoriasDisponiveis
                              .map(
                                (s) =>
                                    DropdownMenuItem(value: s, child: Text(s)),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _categoria = v!),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _genero,
                                decoration: const InputDecoration(
                                  labelText: 'Gênero',
                                  border: OutlineInputBorder(),
                                ),
                                items: ['Masculino', 'Feminino', 'Unissex']
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(() => _genero = v!),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.base),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _publico,
                                decoration: const InputDecoration(
                                  labelText: 'Público',
                                  border: OutlineInputBorder(),
                                ),
                                items: ['Adulto', 'Infantil']
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(() => _publico = v!),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Visível no catálogo',
                              style: AppTextStyles.labelLarge,
                            ),
                            Switch(
                              value: _visivel,
                              onChanged: (v) => setState(() => _visivel = v),
                              activeThumbColor: AppColors.whatsapp,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton.icon(
                            onPressed: _salvar,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.black,
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.smAll,
                              ),
                            ),
                            icon: const Icon(
                              LucideIcons.check,
                              color: AppColors.surface,
                              size: 20,
                            ),
                            label: Text(
                              'SALVAR',
                              style: AppTextStyles.labelLarge.copyWith(
                                color: AppColors.surface,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                            ),
                            child: Text(
                              'CANCELAR',
                              style: AppTextStyles.labelLarge.copyWith(
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  Tab: Dashboard de Vendas
// ══════════════════════════════════════════════════════════════

enum _DashPeriod { all, today, week, month }

class _ProdutoStat {
  final String nome;
  final String imagemUrl;
  final int quantidade;
  final double receita;
  const _ProdutoStat({
    required this.nome,
    required this.imagemUrl,
    required this.quantidade,
    required this.receita,
  });
}

class _PeriodChips extends StatelessWidget {
  final _DashPeriod selected;
  final ValueChanged<_DashPeriod> onChanged;
  const _PeriodChips({required this.selected, required this.onChanged});

  static const _labels = {
    _DashPeriod.all: 'Todo o periodo',
    _DashPeriod.today: 'Hoje',
    _DashPeriod.week: '7 dias',
    _DashPeriod.month: '30 dias',
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _DashPeriod.values.map((p) {
          final isSelected = p == selected;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: ChoiceChip(
              label: Text(
                _labels[p]!,
                style: AppTextStyles.labelLarge.copyWith(
                  color: isSelected ? AppColors.surface : AppColors.textSecondary,
                ),
              ),
              selected: isSelected,
              onSelected: (_) => onChanged(p),
              selectedColor: AppColors.black,
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: isSelected ? AppColors.black : AppColors.border,
              ),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DashboardTab extends StatefulWidget {
  final List<Pedido> pedidos;
  const _DashboardTab({required this.pedidos});

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  _DashPeriod _selectedPeriod = _DashPeriod.all;

  List<Pedido> _filterPedidos(List<Pedido> todos, _DashPeriod p) {
    if (p == _DashPeriod.all) return todos;
    final now = DateTime.now();
    final cutoff = switch (p) {
      _DashPeriod.today => DateTime(now.year, now.month, now.day),
      _DashPeriod.week => now.subtract(const Duration(days: 7)),
      _DashPeriod.month => now.subtract(const Duration(days: 30)),
      _DashPeriod.all => DateTime(2000),
    };
    return todos.where((p) => p.dataCriacao.isAfter(cutoff)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _filterPedidos(widget.pedidos, _selectedPeriod);
    final naoCancel =
        filtrados.where((p) => p.status != 'cancelado').toList();
    final faturamento = naoCancel.fold<double>(0, (s, p) => s + p.total);
    final ticketMedio =
        naoCancel.isEmpty ? 0.0 : faturamento / naoCancel.length;
    final freteTotal =
        naoCancel.fold<double>(0, (s, p) => s + p.valorFrete);

    final statusCounts = <String, int>{};
    for (final p in filtrados) {
      statusCounts[p.status] = (statusCounts[p.status] ?? 0) + 1;
    }

    final pagamentoCounts = <String, int>{};
    for (final p in filtrados) {
      final m = p.metodoPagamento.isNotEmpty ? p.metodoPagamento : 'pix';
      pagamentoCounts[m] = (pagamentoCounts[m] ?? 0) + 1;
    }

    final produtosMap = <String, _ProdutoStat>{};
    for (final p in filtrados) {
      for (final item in p.itens) {
        final entry = produtosMap[item.produtoId];
        if (entry == null) {
          produtosMap[item.produtoId] = _ProdutoStat(
            nome: item.produtoNome,
            imagemUrl: item.imagemUrl,
            quantidade: item.quantidade,
            receita: item.subtotal,
          );
        } else {
          produtosMap[item.produtoId] = _ProdutoStat(
            nome: entry.nome,
            imagemUrl: entry.imagemUrl,
            quantidade: entry.quantidade + item.quantidade,
            receita: entry.receita + item.subtotal,
          );
        }
      }
    }
    final topProdutos = produtosMap.entries.toList()
      ..sort((a, b) => b.value.quantidade.compareTo(a.value.quantidade));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Filtros de período ──
          _PeriodChips(
            selected: _selectedPeriod,
            onChanged: (p) => setState(() => _selectedPeriod = p),
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── Grid 2x2 de métricas ──
          Row(
            children: [
              _MetricCard(
                label: 'Pedidos Feitos',
                value: '${filtrados.length}',
                icon: LucideIcons.shoppingBag,
                color: AppColors.info,
              ),
              const SizedBox(width: AppSpacing.base),
              _MetricCard(
                label: 'Faturamento Liquido',
                value: formatPrice(faturamento),
                icon: LucideIcons.dollarSign,
                color: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.base),
          Row(
            children: [
              _MetricCard(
                label: 'Ticket Medio',
                value: formatPrice(ticketMedio),
                icon: LucideIcons.trendingUp,
                color: AppColors.warning,
              ),
              const SizedBox(width: AppSpacing.base),
              _MetricCard(
                label: 'Frete Arrecadado',
                value: formatPrice(freteTotal),
                icon: LucideIcons.truck,
                color: AppColors.sent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // ── Pedidos por status ──
          const Text('PEDIDOS POR STATUS', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          if (statusCounts.isEmpty)
            Text(
              'Nenhum pedido ainda.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            _StatusBars(statusCounts: statusCounts, total: filtrados.length),
          const SizedBox(height: AppSpacing.xl),

          // ── Formas de pagamento ──
          const Text('FORMAS DE PAGAMENTO', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          if (pagamentoCounts.isEmpty)
            Text(
              'Nenhum pedido ainda.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            _PaymentBars(counts: pagamentoCounts, total: filtrados.length),
          const SizedBox(height: AppSpacing.xl),

          // ── Top produtos ──
          const Text('PRODUTOS MAIS VENDIDOS', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          if (topProdutos.isEmpty)
            Text(
              'Nenhuma venda registrada.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            ...topProdutos.take(5).map(
                  (e) => _TopProdutoThumbnailRow(
                    stat: e.value,
                    maxQtd: topProdutos.first.value.quantidade,
                  ),
                ),
          const SizedBox(height: AppSpacing.xl),

          // ── Últimos pedidos ──
          const Text('ULTIMOS PEDIDOS', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          if (filtrados.isEmpty)
            Text(
              'Nenhum pedido ainda.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            ...filtrados.take(5).map((p) => _RecentPedidoRow(pedido: p)),

          const SizedBox(height: AppSpacing.xxl),

          // ── Ferramentas ──
          const Text('FERRAMENTAS', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          const _SeedDatabaseCard(),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

// ── Banner Ads Section ────────────────────────────────────────────────────────

const _kBannerCategories = [
  'Todos',
  'Blusas',
  'Calças',
  'Shorts',
  'Sapatos',
  'Conjuntos',
  'Acessórios',
  'Outros',
];

const _kActionTypes = [
  ('categoria', 'Categoria'),
  ('busca', 'Busca por termo'),
  ('produto', 'Produto específico'),
  ('url', 'Link externo'),
];

class _BannerAdsSection extends ConsumerStatefulWidget {
  const _BannerAdsSection();

  @override
  ConsumerState<_BannerAdsSection> createState() => _BannerAdsSectionState();
}

class _BannerAdsSectionState extends ConsumerState<_BannerAdsSection> {
  final _picker = ImagePicker();

  Future<void> _openDialog({BannerAd? banner}) async {
    File? imageFile;
    String actionType = banner?.actionType ?? 'categoria';
    String actionValue = banner?.actionValue ?? _kBannerCategories.first;
    final ordemCtrl = TextEditingController(
      text: banner != null ? '${banner.ordem}' : '0',
    );
    final searchCtrl = TextEditingController(
      text: banner?.actionType == 'busca' || banner?.actionType == 'url'
          ? banner!.actionValue
          : '',
    );
    bool isActive = banner?.isActive ?? true;
    bool saving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          Widget actionValueField() {
            if (actionType == 'categoria') {
              return DropdownButtonFormField<String>(
                initialValue: _kBannerCategories.contains(actionValue)
                    ? actionValue
                    : _kBannerCategories.first,
                decoration: InputDecoration(
                  labelText: 'Categoria',
                  border: OutlineInputBorder(borderRadius: AppRadius.smAll),
                ),
                items: _kBannerCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setSt(() => actionValue = v ?? actionValue),
              );
            }
            if (actionType == 'produto') {
              final produtos = ref.read(produtosProvider).valueOrNull ?? [];
              return DropdownButtonFormField<String>(
                initialValue: produtos.any((p) => p.id == actionValue)
                    ? actionValue
                    : null,
                decoration: InputDecoration(
                  labelText: 'Produto',
                  border: OutlineInputBorder(borderRadius: AppRadius.smAll),
                ),
                items: produtos
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(p.nome, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setSt(() => actionValue = v ?? actionValue),
              );
            }
            // busca ou url
            return TextField(
              controller: searchCtrl,
              decoration: InputDecoration(
                labelText: actionType == 'busca'
                    ? 'Termo de busca'
                    : 'URL (https://...)',
                border: OutlineInputBorder(borderRadius: AppRadius.smAll),
              ),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
            title: Text(
              banner == null ? 'Novo Banner com Imagem' : 'Editar Banner',
              style: AppTextStyles.headlineMedium,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Preview / picker de imagem ──
                  GestureDetector(
                    onTap: () async {
                      final picked = await _picker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1200,
                        imageQuality: 85,
                      );
                      if (picked != null) {
                        setSt(() => imageFile = File(picked.path));
                      }
                    },
                    child: Container(
                      height: 140,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: imageFile != null
                          ? Image.file(imageFile!, fit: BoxFit.cover)
                          : (banner?.imageUrl.isNotEmpty ?? false)
                          ? Image.network(
                              banner!.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const _ImgPlaceholder(),
                            )
                          : const _ImgPlaceholder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Toque para selecionar imagem da galeria',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),

                  // ── Tipo de ação ──
                  DropdownButtonFormField<String>(
                    initialValue: actionType,
                    decoration: InputDecoration(
                      labelText: 'Tipo de ação ao clicar',
                      border: OutlineInputBorder(borderRadius: AppRadius.smAll),
                    ),
                    items: _kActionTypes
                        .map(
                          (t) =>
                              DropdownMenuItem(value: t.$1, child: Text(t.$2)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setSt(() {
                        actionType = v;
                        actionValue = v == 'categoria'
                            ? _kBannerCategories.first
                            : '';
                        searchCtrl.clear();
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.base),

                  // ── Valor da ação (dinâmico) ──
                  actionValueField(),
                  const SizedBox(height: AppSpacing.base),

                  // ── Ordem ──
                  TextField(
                    controller: ordemCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Ordem (0 = primeiro)',
                      border: OutlineInputBorder(borderRadius: AppRadius.smAll),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),

                  // ── Ativo ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Ativo', style: AppTextStyles.labelLarge),
                      Switch(
                        value: isActive,
                        activeThumbColor: AppColors.black,
                        onChanged: (v) => setSt(() => isActive = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final effectiveValue =
                            (actionType == 'busca' || actionType == 'url')
                            ? searchCtrl.text.trim()
                            : actionValue;
                        if (effectiveValue.isEmpty) return;
                        if (banner == null && imageFile == null) return;

                        setSt(() => saving = true);
                        try {
                          final repo = ref.read(firebaseRepositoryProvider);
                          String imageUrl = banner?.imageUrl ?? '';

                          if (imageFile != null) {
                            if (banner?.imageUrl.isNotEmpty == true) {
                              try {
                                await FirebaseStorage.instance
                                    .refFromURL(banner!.imageUrl)
                                    .delete();
                              } catch (_) {}
                            }
                            imageUrl = await repo.uploadBannerAdImage(
                              imageFile!,
                            );
                          }

                          final updated = BannerAd(
                            id: banner?.id ?? '',
                            imageUrl: imageUrl,
                            actionType: actionType,
                            actionValue: effectiveValue,
                            isActive: isActive,
                            ordem: int.tryParse(ordemCtrl.text) ?? 0,
                          );

                          if (banner == null) {
                            await repo.criarBannerAd(updated);
                          } else {
                            await repo.atualizarBannerAd(updated);
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          setSt(() => saving = false);
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(
                              ctx,
                            ).showSnackBar(SnackBar(content: Text('Erro: $e')));
                          }
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.black,
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                ),
                child: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        banner == null ? 'Criar' : 'Salvar',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    ).then((_) {
      ordemCtrl.dispose();
      searchCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final adsAsync = ref.watch(bannerAdsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _openDialog(),
            icon: const Icon(LucideIcons.plus, size: 16),
            label: const Text('Novo Banner com Imagem'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.black,
              side: const BorderSide(color: AppColors.black),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        adsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.black),
          ),
          error: (e, _) => Text('Erro: $e', style: AppTextStyles.bodySmall),
          data: (ads) {
            if (ads.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.base),
                child: Text(
                  'Nenhum banner com imagem cadastrado.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            }
            return Column(
              children: ads.map((ad) {
                final typeLabel = _kActionTypes
                    .firstWhere(
                      (t) => t.$1 == ad.actionType,
                      orElse: () => (ad.actionType, ad.actionType),
                    )
                    .$2;
                return Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.base),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: AppRadius.lgAll,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.base,
                      vertical: AppSpacing.xs,
                    ),
                    leading: ClipRRect(
                      borderRadius: AppRadius.smAll,
                      child: Image.network(
                        ad.imageUrl,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 56,
                          height: 56,
                          color: AppColors.surface,
                          child: const Icon(
                            LucideIcons.imageOff,
                            size: 20,
                            color: AppColors.textDisabled,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      '$typeLabel: ${ad.actionValue}',
                      style: AppTextStyles.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      'Ordem ${ad.ordem} · ${ad.isActive ? "Ativo" : "Inativo"}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            LucideIcons.pencil,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          tooltip: 'Editar',
                          onPressed: () => _openDialog(banner: ad),
                        ),
                        IconButton(
                          icon: const Icon(
                            LucideIcons.trash2,
                            size: 18,
                            color: AppColors.error,
                          ),
                          tooltip: 'Excluir',
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.lgAll,
                                ),
                                title: const Text(
                                  'Excluir Banner?',
                                  style: AppTextStyles.headlineMedium,
                                ),
                                content: const Text(
                                  'O banner e a imagem serão removidos permanentemente.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancelar'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.error,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: AppRadius.smAll,
                                      ),
                                    ),
                                    child: Text(
                                      'Excluir',
                                      style: AppTextStyles.titleMedium.copyWith(
                                        color: AppColors.surface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (ok == true) {
                              await ref
                                  .read(firebaseRepositoryProvider)
                                  .deletarBannerAd(ad.id, ad.imageUrl);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ImgPlaceholder extends StatelessWidget {
  const _ImgPlaceholder();
  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Icon(LucideIcons.image, size: 32, color: AppColors.textDisabled),
      const SizedBox(height: 8),
      Text(
        'Selecionar imagem',
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
      ),
    ],
  );
}

// ── Seed Database Card ────────────────────────────────────────────────────────

class _SeedDatabaseCard extends StatefulWidget {
  const _SeedDatabaseCard();

  @override
  State<_SeedDatabaseCard> createState() => _SeedDatabaseCardState();
}

class _SeedDatabaseCardState extends State<_SeedDatabaseCard> {
  bool _loading = false;
  String? _message;

  Future<void> _seed() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      await seedDatabase();
      if (mounted) {
        setState(() => _message = 'Banco populado com sucesso!');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _message = 'Erro: $e');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: AppRadius.lgAll,
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.database, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Text('Popular banco de dados', style: AppTextStyles.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Insere 14 produtos com fotos, 5 banners e 4 cupons de demonstração. '
            'Não adiciona dados se já existirem.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (_message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _message!,
              style: AppTextStyles.bodySmall.copyWith(
                color: _message!.startsWith('Erro')
                    ? AppColors.error
                    : AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.base),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _seed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
              ),
              icon: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(LucideIcons.download, size: 16),
              label: Text(
                _loading ? 'Populando...' : 'Popular agora',
                style: AppTextStyles.labelLarge.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.base),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: AppRadius.smAll,
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(value, style: AppTextStyles.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBars extends StatelessWidget {
  final Map<String, int> statusCounts;
  final int total;
  const _StatusBars({required this.statusCounts, required this.total});

  static const _order = [
    'pendente',
    'confirmado',
    'em_preparo',
    'enviado',
    'entregue',
    'cancelado',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _order.map((status) {
        final count = statusCounts[status] ?? 0;
        if (count == 0) return const SizedBox.shrink();
        final pct = total > 0 ? count / total : 0.0;
        final color = AppColors.orderStatus(status);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                child: Text(
                  StatusInfo.labelOf(status),
                  style: AppTextStyles.labelSmall,
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '$count',
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _RecentPedidoRow extends StatelessWidget {
  final Pedido pedido;
  const _RecentPedidoRow({required this.pedido});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.base,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pedido.userNome.isNotEmpty ? pedido.userNome : 'Cliente',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '#${pedido.id.substring(0, 5).toUpperCase()}',
                  style: AppTextStyles.labelSmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(formatPrice(pedido.total), style: AppTextStyles.titleMedium),
          const SizedBox(width: AppSpacing.sm),
          StatusBadge(status: pedido.status),
        ],
      ),
    );
  }
}

class _PaymentBars extends StatelessWidget {
  final Map<String, int> counts;
  final int total;
  const _PaymentBars({required this.counts, required this.total});

  static const _order = ['pix', 'credito', 'debito', 'dinheiro'];

  static IconData _iconFor(String m) => switch (m) {
        'credito' || 'debito' => LucideIcons.creditCard,
        'dinheiro' => LucideIcons.banknote,
        _ => LucideIcons.qrCode,
      };

  static String _labelFor(String m) => switch (m) {
        'credito' => 'Credito',
        'debito' => 'Debito',
        'dinheiro' => 'Dinheiro',
        _ => 'PIX',
      };

  @override
  Widget build(BuildContext context) {
    final keys = {..._order, ...counts.keys}
        .where((k) => (counts[k] ?? 0) > 0)
        .toList();
    return Column(
      children: keys.map((method) {
        final count = counts[method] ?? 0;
        final pct = total > 0 ? count / total : 0.0;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: [
              Icon(_iconFor(method), size: 16, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 68,
                child: Text(_labelFor(method), style: AppTextStyles.labelSmall),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.black,
                    ),
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 28,
                child: Text(
                  '$count',
                  style: AppTextStyles.labelSmall
                      .copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              SizedBox(
                width: 32,
                child: Text(
                  '${(pct * 100).round()}%',
                  style: AppTextStyles.labelSmall,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _TopProdutoThumbnailRow extends StatelessWidget {
  final _ProdutoStat stat;
  final int maxQtd;
  const _TopProdutoThumbnailRow({
    required this.stat,
    required this.maxQtd,
  });

  @override
  Widget build(BuildContext context) {
    final pct = maxQtd > 0 ? stat.quantidade / maxQtd : 0.0;
    final fallback = Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        color: AppColors.border,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        LucideIcons.image,
        size: 16,
        color: AppColors.textDisabled,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 32,
              height: 32,
              child: stat.imagemUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: stat.imagemUrl,
                      fit: BoxFit.cover,
                      errorWidget: (ctx, url, err) => fallback,
                    )
                  : fallback,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat.nome,
                  style: AppTextStyles.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.black,
                    ),
                    minHeight: 5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            formatPrice(stat.receita),
            style: AppTextStyles.labelSmall
                .copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: const BoxDecoration(
              color: AppColors.black,
              borderRadius: AppRadius.smAll,
            ),
            child: Text(
              '${stat.quantidade}x',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.surface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  Tab: Gestão de Cupons
// ══════════════════════════════════════════════════════════════

final _cuponsAdminProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(firebaseRepositoryProvider).getCupons();
});

class _CuponsTab extends ConsumerWidget {
  const _CuponsTab();

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final codigoC = TextEditingController();
    final descontoC = TextEditingController();
    final descricaoC = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        title: const Text('Novo Cupom', style: AppTextStyles.headlineMedium),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: codigoC,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Código do Cupom',
                  hintText: 'Ex: PROMO10',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Obrigatório' : null,
              ),
              const SizedBox(height: AppSpacing.base),
              TextFormField(
                controller: descontoC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Desconto (%)',
                  hintText: 'Ex: 10',
                  suffixText: '%',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Obrigatório';
                  final n = double.tryParse(v.replaceAll(',', '.'));
                  if (n == null || n <= 0 || n > 100) {
                    return 'Informe um valor entre 1 e 100';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.base),
              TextFormField(
                controller: descricaoC,
                decoration: const InputDecoration(
                  labelText: 'Descrição (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              await ref
                  .read(firebaseRepositoryProvider)
                  .criarCupom(
                    codigo: codigoC.text.trim(),
                    desconto: double.parse(descontoC.text.replaceAll(',', '.')),
                    descricao: descricaoC.text.trim(),
                  );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.black,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
            ),
            child: Text(
              'Criar Cupom',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.surface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cuponsAsync = ref.watch(_cuponsAdminProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(context, ref),
        backgroundColor: AppColors.black,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        icon: const Icon(LucideIcons.plus, color: AppColors.surface, size: 20),
        label: Text(
          'Novo Cupom',
          style: AppTextStyles.titleMedium.copyWith(color: AppColors.surface),
        ),
      ),
      body: cuponsAsync.when(
        data: (cupons) {
          if (cupons.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    LucideIcons.tag,
                    size: 64,
                    color: AppColors.textDisabled,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  Text(
                    'Nenhum cupom criado.',
                    style: AppTextStyles.titleLarge.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Toque em "Novo Cupom" para criar.',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.base,
              AppSpacing.xl,
              100,
            ),
            itemCount: cupons.length,
            itemBuilder: (_, i) => _CuponCard(cupon: cupons[i]),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.black),
        ),
        error: (e, _) => Center(child: Text('Erro: $e')),
      ),
    );
  }
}

class _CuponCard extends ConsumerWidget {
  final Map<String, dynamic> cupon;
  const _CuponCard({required this.cupon});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final codigo = cupon['id'] as String? ?? '';
    final desconto = (cupon['desconto'] as num?)?.toDouble() ?? 0;
    final descricao = cupon['descricao'] as String? ?? '';
    final ativo = cupon['ativo'] as bool? ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.base),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.base),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: ativo
                    ? AppColors.success.withValues(alpha: 0.1)
                    : AppColors.border,
                borderRadius: AppRadius.mdAll,
              ),
              child: Icon(
                LucideIcons.tag,
                size: 22,
                color: ativo ? AppColors.success : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.base),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(codigo, style: AppTextStyles.titleMedium),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.black,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '-${desconto.toStringAsFixed(0)}%',
                          style: AppTextStyles.caption.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (descricao.isNotEmpty)
                    Text(descricao, style: AppTextStyles.labelSmall),
                ],
              ),
            ),
            Switch.adaptive(
              value: ativo,
              activeTrackColor: AppColors.success,
              onChanged: (v) => ref
                  .read(firebaseRepositoryProvider)
                  .toggleCupomAtivo(codigo, v),
            ),
            IconButton(
              icon: const Icon(
                LucideIcons.trash2,
                size: 18,
                color: AppColors.error,
              ),
              tooltip: 'Excluir',
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.lgAll,
                    ),
                    title: const Text(
                      'Excluir Cupom?',
                      style: AppTextStyles.headlineMedium,
                    ),
                    content: Text(
                      'O cupom "$codigo" será removido permanentemente.',
                      style: AppTextStyles.bodyMedium,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancelar'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.error,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.smAll,
                          ),
                        ),
                        child: Text(
                          'Excluir',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref
                      .read(firebaseRepositoryProvider)
                      .deletarCupom(codigo);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Aba de Banners Promocionais
// ─────────────────────────────────────────────────────────────

class _BannersTab extends ConsumerWidget {
  const _BannersTab();

  static const _temas = [
    ('preto', 'Preto', Color(0xFF1A1A1A)),
    ('azul', 'Azul', Color(0xFF1565C0)),
    ('vermelho', 'Vermelho', Color(0xFFB71C1C)),
    ('dourado', 'Dourado', Color(0xFFF9A825)),
    ('verde', 'Verde', Color(0xFF1B5E20)),
  ];

  static Future<void> showBannerDialog(
    BuildContext context,
    WidgetRef ref, {
    BannerPromo? banner,
  }) async {
    final tagCtrl = TextEditingController(text: banner?.tag ?? '');
    final headCtrl = TextEditingController(text: banner?.headline ?? '');
    final ordemCtrl = TextEditingController(
      text: banner != null ? '${banner.ordem}' : '0',
    );
    String tema = banner?.tema ?? 'preto';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          title: Text(
            banner == null ? 'Novo Banner' : 'Editar Banner',
            style: AppTextStyles.headlineMedium,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: tagCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Tag (ex: PROMOÇÃO)',
                    border: OutlineInputBorder(borderRadius: AppRadius.smAll),
                    counterText: '',
                  ),
                  maxLength: 20,
                ),
                const SizedBox(height: AppSpacing.base),
                TextField(
                  controller: headCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Título do Banner',
                    hintText: 'Nova Coleção\nPrimavera 2026',
                    border: OutlineInputBorder(borderRadius: AppRadius.smAll),
                    counterText: '',
                  ),
                  maxLength: 60,
                ),
                const SizedBox(height: AppSpacing.base),
                TextField(
                  controller: ordemCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Ordem (0 = primeiro)',
                    border: OutlineInputBorder(borderRadius: AppRadius.smAll),
                  ),
                ),
                const SizedBox(height: AppSpacing.base),
                const Text('Tema de Cor', style: AppTextStyles.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: _temas.map((t) {
                    final (key, label, cor) = t;
                    final sel = tema == key;
                    return GestureDetector(
                      onTap: () => setSt(() => tema = key),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: cor,
                          borderRadius: AppRadius.smAll,
                          border: Border.all(
                            color: sel ? Colors.white : Colors.transparent,
                            width: 2,
                          ),
                          boxShadow: sel
                              ? [
                                  BoxShadow(
                                    color: cor.withValues(alpha: 0.5),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final tag = tagCtrl.text.trim();
                final headline = headCtrl.text.trim();
                if (tag.isEmpty || headline.isEmpty) return;
                final ordem = int.tryParse(ordemCtrl.text.trim()) ?? 0;

                final novo = BannerPromo(
                  id: banner?.id ?? '',
                  tag: tag.toUpperCase(),
                  headline: headline,
                  tema: tema,
                  ordem: ordem,
                  ativo: true,
                );

                final repo = ref.read(firebaseRepositoryProvider);
                if (banner == null) {
                  await repo.criarBanner(novo);
                } else {
                  await repo.atualizarBanner(novo);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.black,
                shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
              ),
              child: Text(
                banner == null ? 'Criar' : 'Salvar',
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.surface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bannersAsync = ref.watch(bannersProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Banners com Imagem (novo sistema) ──
          const Text('BANNERS COM IMAGEM', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          const _BannerAdsSection(),

          const SizedBox(height: AppSpacing.xl),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),

          // ── Cards Promocionais (sistema gradient existente) ──
          const Text('CARDS PROMOCIONAIS', style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          bannersAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.black),
            ),
            error: (e, _) => Text('Erro: $e', style: AppTextStyles.bodySmall),
            data: (banners) {
              if (banners.isEmpty) {
                return Text(
                  'Nenhum card cadastrado. Toque em "Novo Banner" para adicionar.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                );
              }
              return Column(
                children: banners.map((b) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.base),
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.lgAll,
                      gradient: LinearGradient(
                        colors: b.gradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(b.icone, color: Colors.white, size: 22),
                      ),
                      title: Text(
                        b.tag,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: Colors.white70,
                          letterSpacing: 1.2,
                        ),
                      ),
                      subtitle: Text(
                        b.headline.replaceAll('\n', ' · '),
                        style: AppTextStyles.titleMedium.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              LucideIcons.pencil,
                              color: Colors.white70,
                              size: 18,
                            ),
                            tooltip: 'Editar',
                            onPressed: () =>
                                showBannerDialog(context, ref, banner: b),
                          ),
                          IconButton(
                            icon: const Icon(
                              LucideIcons.trash2,
                              color: Colors.white70,
                              size: 18,
                            ),
                            tooltip: 'Excluir',
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.lgAll,
                                  ),
                                  title: const Text(
                                    'Excluir Banner?',
                                    style: AppTextStyles.headlineMedium,
                                  ),
                                  content: Text(
                                    '"${b.tag}" será removido.',
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Cancelar'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.error,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: AppRadius.smAll,
                                        ),
                                      ),
                                      child: Text(
                                        'Excluir',
                                        style: AppTextStyles.titleMedium
                                            .copyWith(color: AppColors.surface),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                await ref
                                    .read(firebaseRepositoryProvider)
                                    .deletarBanner(b.id);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}
