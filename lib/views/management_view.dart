import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/order_controller.dart';
import '../controllers/product_controller.dart';
import '../models/pedido.dart';
import '../models/produto.dart';
import '../repositories/firebase_repository.dart';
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
    _tabController = TabController(length: 2, vsync: this);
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
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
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
            child: Text('Sim', style: AppTextStyles.titleMedium.copyWith(color: AppColors.surface)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(productControllerProvider.notifier).deleteProduto(produto.id, produto.imagemUrl);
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
    final pedidosAsync  = ref.watch(todosPedidosProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text('Painel de Controle', style: AppTextStyles.headlineLarge),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.black,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
          unselectedLabelStyle: AppTextStyles.bodySmall,
          indicatorColor: AppColors.black,
          indicatorWeight: 2,
          tabs: const [
            Tab(icon: Icon(LucideIcons.boxes, size: 18), text: 'Produtos'),
            Tab(icon: Icon(LucideIcons.clipboardList, size: 18), text: 'Pedidos'),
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
            ],
          ),
        ),
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          if (_tabController.index != 0) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _showProductForm(),
            backgroundColor: AppColors.black,
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
            icon: const Icon(LucideIcons.plus, color: AppColors.surface, size: 20),
            label: Text(
              'Novo Produto',
              style: AppTextStyles.titleMedium.copyWith(color: AppColors.surface),
            ),
          );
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
                Icon(LucideIcons.packageOpen, size: 64, color: AppColors.textDisabled),
                const SizedBox(height: AppSpacing.base),
                Text(
                  'Nenhum produto cadastrado.',
                  style: AppTextStyles.titleLarge.copyWith(color: AppColors.textSecondary),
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
            final totalEstoque = p.estoqueTamanhos.values.fold<int>(0, (sum, val) => sum + val);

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
                          : const Icon(LucideIcons.image, color: AppColors.textDisabled),
                    ),
                    const SizedBox(width: AppSpacing.base),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nome,
                            style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            formatPrice(p.preco),
                            style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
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
                              totalEstoque > 0 ? '$totalEstoque em estoque' : 'Esgotado',
                              style: AppTextStyles.caption.copyWith(
                                color: totalEstoque > 0 ? AppColors.success : AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        IconButton(
                          icon: const Icon(LucideIcons.pencil, size: 20, color: AppColors.black),
                          onPressed: () => _showProductForm(p),
                          tooltip: 'Editar',
                        ),
                        IconButton(
                          icon: const Icon(LucideIcons.trash2, size: 20, color: AppColors.error),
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
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.black)),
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
                Icon(LucideIcons.clipboardList, size: 64, color: AppColors.textDisabled),
                const SizedBox(height: AppSpacing.base),
                Text(
                  'Nenhum pedido recebido ainda.',
                  style: AppTextStyles.titleLarge.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: pedidos.length,
          itemBuilder: (context, index) => _AdminPedidoCard(pedido: pedidos[index]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.black)),
      error: (e, _) => Center(child: Text('Erro: $e')),
    );
  }
}

/// Card de pedido no painel admin — exibe cliente, itens, total e permite alterar o status.
class _AdminPedidoCard extends ConsumerWidget {
  final Pedido pedido;
  const _AdminPedidoCard({required this.pedido});

  static const _statusOptions = [
    'pendente', 'confirmado', 'em_preparo', 'enviado', 'entregue', 'cancelado',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataFormatada = DateFormat('dd/MM/yyyy · HH:mm').format(pedido.dataCriacao);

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
              borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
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
                ...pedido.itens.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '• ${item.produtoNome} (${item.tamanho}) x${item.quantidade}',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                )),
                const SizedBox(height: AppSpacing.sm),
                Text('Total: ${formatPrice(pedido.total)}', style: AppTextStyles.titleMedium),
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
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary),
                  hint: Text('Alterar status', style: AppTextStyles.bodySmall),
                  items: _statusOptions.map((s) => DropdownMenuItem(
                    value: s,
                    child: Text(StatusInfo.labelOf(s)),
                  )).toList(),
                  onChanged: (novoStatus) async {
                    if (novoStatus == null || novoStatus == pedido.status) return;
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
    'PP', 'P', 'M', 'G', 'GG', '36', '38', '40', '42', '44', '46',
  ];
  final Map<String, TextEditingController> _estoqueControllers = {};

  bool _visivel = true;
  bool _isDuplicado = false;
  String _categoria = 'Outros';
  final List<String> _categoriasDisponiveis = [
    'Blusas', 'Calças', 'Shorts', 'Sapatos', 'Conjuntos', 'Acessórios', 'Outros',
  ];
  String _genero = 'Unissex';
  String _publico = 'Adulto';
  File? _imageFile;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final p = widget.produto;
    _nomeC         = TextEditingController(text: p?.nome ?? '');
    _descC         = TextEditingController(text: p?.descricao ?? '');
    _composicaoC   = TextEditingController(text: p?.composicao ?? '');
    _guiaMedidasC  = TextEditingController(text: p?.guiaMedidas ?? '');
    _precoC        = TextEditingController(
      text: p != null ? p.preco.toStringAsFixed(2).replaceAll('.', ',') : '',
    );

    for (var tamanho in _tamanhosDisponiveis) {
      final valorEstoque = (p != null && p.estoqueTamanhos.containsKey(tamanho))
          ? p.estoqueTamanhos[tamanho].toString()
          : '';
      _estoqueControllers[tamanho] = TextEditingController(text: valorEstoque);
    }

    _categoria = p?.categoria ?? 'Outros';
    _genero    = p?.genero ?? 'Unissex';
    _publico   = p?.publico ?? 'Adulto';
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
        const SnackBar(content: Text('Informe o estoque de pelo menos um tamanho.')),
      );
      return;
    }

    final precoParse = double.tryParse(_precoC.text.replaceAll(',', '.'));
    if (precoParse == null || precoParse <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um preço válido e maior que zero.')),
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
      await ref.read(productControllerProvider.notifier).addProduto(p, _imageFile);
    } else {
      await ref.read(productControllerProvider.notifier).updateProduto(p.id, p.toMap(), _imageFile);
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
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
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
                      widget.produto == null ? 'Adicionar Produto' : 'Editar Produto',
                      style: AppTextStyles.headlineMedium,
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Mais opções',
                      icon: const Icon(LucideIcons.moreVertical),
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                      onSelected: (value) async {
                        if (value == 'excluir' && widget.produto != null) {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Excluir Produto?', style: AppTextStyles.headlineMedium),
                              content: const Text('Esta ação é permanente.', style: AppTextStyles.bodyMedium),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancelar'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(
                                    'Excluir',
                                    style: AppTextStyles.titleMedium.copyWith(color: AppColors.error),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            // Fecha o modal antes da exclusão para feedback visual imediato
                            if (context.mounted) Navigator.pop(context);
                            await ref.read(productControllerProvider.notifier).deleteProduto(
                              widget.produto!.id,
                              widget.produto!.imagemUrl,
                            );
                          }
                        } else if (value == 'duplicar' && widget.produto != null) {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Duplicar Produto?', style: AppTextStyles.headlineMedium),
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
                                      _imageFile   = null;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Modo Duplicação: Altere os dados e salve como novo.'),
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
                            _imageFile   = null;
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
                                const Icon(LucideIcons.trash2, size: 18, color: AppColors.error),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  'Excluir Produto',
                                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error),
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
                                    onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.camera); },
                                  ),
                                  ListTile(
                                    leading: const Icon(LucideIcons.image),
                                    title: const Text('Galeria'),
                                    onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.gallery); },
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
                              border: Border.all(color: AppColors.border, width: 2),
                            ),
                            child: _imageFile != null
                                ? ClipRRect(
                                    borderRadius: AppRadius.mdAll,
                                    child: Image.file(_imageFile!, fit: BoxFit.cover),
                                  )
                                : (widget.produto != null && widget.produto!.imagemUrl.isNotEmpty)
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
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(LucideIcons.camera, size: 32, color: AppColors.textSecondary),
                                              SizedBox(width: AppSpacing.base),
                                              Icon(LucideIcons.image, size: 32, color: AppColors.textSecondary),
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
                        Text('Nome do Produto', style: AppTextStyles.labelLarge),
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
                            hintText: 'Detalhes sobre tecido, caimento e estilo...',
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
                        Text('Guia de Medidas (Opcional)', style: AppTextStyles.labelLarge),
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
                        Text('Estoque por Tamanho', style: AppTextStyles.titleLarge),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Deixe em branco os tamanhos não disponíveis.',
                          style: AppTextStyles.labelLarge.copyWith(color: AppColors.textSecondary),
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
                                  Text(tamanho, style: AppTextStyles.labelLarge),
                                  const SizedBox(height: AppSpacing.xs),
                                  TextFormField(
                                    controller: _estoqueControllers[tamanho],
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    decoration: const InputDecoration(
                                      hintText: '0',
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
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
                            final numValue = double.tryParse(v.replaceAll(',', '.'));
                            if (numValue == null || numValue <= 0) return 'Preço inválido';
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
                              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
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
                                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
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
                                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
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
                            Text('Visível no catálogo', style: AppTextStyles.labelLarge),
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
                              shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                            ),
                            icon: const Icon(LucideIcons.check, color: AppColors.surface, size: 20),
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
                            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
                            child: Text(
                              'CANCELAR',
                              style: AppTextStyles.labelLarge.copyWith(letterSpacing: 1.2),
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
