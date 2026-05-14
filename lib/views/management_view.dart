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

/// Painel do Administrador (Gerenciamento de Inventário).
/// 
/// Restrita para usuários autenticados, esta tela lista todos os produtos num formato
/// de tabela/lista, permitindo Inserção, Edição e Exclusão (CRUD) de produtos no Firestore.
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
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          contentPadding: const EdgeInsets.all(24),
          title: const Column(
            children: [
              Icon(LucideIcons.alertTriangle, color: Color(0xFFC62828), size: 32),
              SizedBox(height: 16),
              Text(
                'Excluir Produto?',
                style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 20),
              ),
            ],
          ),
          content: const Text(
            'Tem certeza que deseja excluir este produto? Esta ação não poderá ser desfeita e o produto será removido permanentemente do catálogo.',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368)),
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar', style: TextStyle(fontFamily: 'Inter', color: Colors.black, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Sim', style: TextStyle(fontFamily: 'Inter', color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await ref.read(productControllerProvider.notifier).deleteProduto(produto.id, produto.imagemUrl);
    }
  }

  void _showProductForm([Produto? produto]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF7FAFD),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => ProductFormSheet(produto: produto),
    );
  }

  Future<void> _gerarMocksFirebase() async {
    final repo = ref.read(firebaseRepositoryProvider);
    final mocks = [
      Produto(id: '', nome: 'Camiseta Básica Preta', descricao: 'Algodão premium.', composicao: '100% Algodão', preco: 89.90, imagemUrl: 'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80', categoria: 'Blusas', estoqueTamanhos: {'P': 5, 'M': 10}, guiaMedidas: 'P: 68x50cm', dataCadastro: DateTime.now()),
      Produto(id: '', nome: 'Calça Jeans Skinny', descricao: 'Jeans com elastano.', composicao: '98% Algodão, 2% Elastano', preco: 159.90, imagemUrl: 'https://images.unsplash.com/photo-1541099649105-f69ad21f3246?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80', categoria: 'Calças', estoqueTamanhos: {'38': 2, '40': 4}, guiaMedidas: '38: Cintura 76cm', dataCadastro: DateTime.now()),
      Produto(id: '', nome: 'Tênis Casual Branco', descricao: 'Couro sintético.', composicao: 'Couro Sintético', preco: 199.90, imagemUrl: 'https://images.unsplash.com/photo-1549298916-b41d501d3772?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80', categoria: 'Sapatos', estoqueTamanhos: {'39': 1, '40': 3}, guiaMedidas: '39: 26cm', dataCadastro: DateTime.now()),
      Produto(id: '', nome: 'Shorts de Linho', descricao: 'Ideal para o verão.', composicao: '100% Linho', preco: 79.90, imagemUrl: 'https://images.unsplash.com/photo-1591195853828-11db59a44f6b?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80', categoria: 'Shorts', estoqueTamanhos: {'M': 5, 'G': 2}, guiaMedidas: 'M: Cintura 80cm', dataCadastro: DateTime.now()),
    ];

    for (var mock in mocks) {
      await repo.addProduto(mock, null);
    }
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('4 Mocks gerados com sucesso!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final produtosAsync = ref.watch(produtosProvider);
    final pedidosAsync = ref.watch(todosPedidosProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Painel de Controle',
          style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.flaskConical, color: Colors.black),
            tooltip: 'Gerar Dados de Teste',
            onPressed: _gerarMocksFirebase,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF1A1A1A),
          unselectedLabelColor: const Color(0xFF5F6368),
          labelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 13),
          unselectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w500, fontSize: 13),
          indicatorColor: const Color(0xFF1A1A1A),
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
              // ===== ABA 1: PRODUTOS =====
              _buildProdutosTab(produtosAsync),
              // ===== ABA 2: PEDIDOS =====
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
            backgroundColor: const Color(0xFF1A1A1A),
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            icon: const Icon(LucideIcons.plus, color: Colors.white, size: 20),
            label: const Text('Novo Produto', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Colors.white)),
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
                        Icon(LucideIcons.packageOpen, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text(
                          'Nenhum produto cadastrado.',
                          style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF5F6368)),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  itemCount: produtos.length,
                  itemBuilder: (context, index) {
                    final p = produtos[index];
                    final totalEstoque = p.estoqueTamanhos.values.fold<int>(0, (sum, val) => sum + val);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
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
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 70,
                              height: 70,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: p.imagemUrl.isNotEmpty
                                  ? Image.network(p.imagemUrl, fit: BoxFit.cover)
                                  : const Icon(LucideIcons.image, color: Colors.grey),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.nome,
                                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1A1A1A)),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'R\$ ${p.preco.toStringAsFixed(2).replaceAll('.', ',')}',
                                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, color: Color(0xFF5F6368), fontSize: 13),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: totalEstoque > 0 ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      totalEstoque > 0 ? '$totalEstoque em estoque' : 'Esgotado',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: totalEstoque > 0 ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                IconButton(
                                  icon: const Icon(LucideIcons.pencil, size: 20, color: Color(0xFF1A1A1A)),
                                  onPressed: () => _showProductForm(p),
                                  tooltip: 'Editar',
                                ),
                                IconButton(
                                  icon: const Icon(LucideIcons.trash2, color: Color(0xFFC62828), size: 20),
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
              loading: () => const Center(child: CircularProgressIndicator(color: Colors.black)),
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
                Icon(LucideIcons.clipboardList, size: 64, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                const Text('Nenhum pedido recebido ainda.', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF5F6368))),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: pedidos.length,
          itemBuilder: (context, index) {
            final pedido = pedidos[index];
            return _AdminPedidoCard(pedido: pedido);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: Colors.black)),
      error: (e, _) => Center(child: Text('Erro: $e')),
    );
  }
}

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

  static const _statusLabels = {
    'pendente': 'Aguardando',
    'confirmado': 'Confirmado',
    'em_preparo': 'Em Preparo',
    'enviado': 'Enviado',
    'entregue': 'Entregue',
    'cancelado': 'Cancelado',
  };

  static const _statusColors = {
    'pendente': Color(0xFF5F6368),
    'confirmado': Color(0xFF1565C0),
    'em_preparo': Color(0xFFE65100),
    'enviado': Color(0xFF4527A0),
    'entregue': Color(0xFF2E7D32),
    'cancelado': Color(0xFFC62828),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = _statusColors[pedido.status] ?? const Color(0xFF5F6368);
    final dataFormatada = DateFormat('dd/MM/yyyy · HH:mm').format(pedido.dataCriacao);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header com cliente e data
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pedido.userNome.isNotEmpty ? pedido.userNome : 'Cliente', style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 14)),
                    Text(pedido.userEmail, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF5F6368))),
                  ],
                ),
                Text(dataFormatada, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF5F6368))),
              ],
            ),
          ),
          // Itens resumidos
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...pedido.itens.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• ${item.produtoNome} (${item.tamanho}) x${item.quantidade}',
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: Color(0xFF1A1A1A)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                )),
                const SizedBox(height: 8),
                Text('Total: R\$ ${pedido.total.toStringAsFixed(2).replaceAll('.', ',')}',
                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 14)),
              ],
            ),
          ),
          const Divider(height: 1),
          // Status selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    _statusLabels[pedido.status] ?? 'Aguardando',
                    style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 12, color: statusColor),
                  ),
                ),
                DropdownButton<String>(
                  value: pedido.status,
                  underline: const SizedBox(),
                  borderRadius: BorderRadius.circular(12),
                  style: const TextStyle(fontFamily: 'Inter', color: Color(0xFF1A1A1A), fontSize: 13),
                  hint: const Text('Alterar status', style: TextStyle(fontFamily: 'Inter', fontSize: 13)),
                  items: _statusOptions.map((s) => DropdownMenuItem(
                    value: s,
                    child: Text(_statusLabels[s] ?? s),
                  )).toList(),
                  onChanged: (novoStatus) async {
                    if (novoStatus == null || novoStatus == pedido.status) return;
                    await ref.read(firebaseRepositoryProvider).atualizarStatusPedido(pedido.id, novoStatus);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Status atualizado: ${_statusLabels[novoStatus]}'),
                          backgroundColor: const Color(0xFF1A1A1A),
                          behavior: SnackBarBehavior.floating,
                        ),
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
  
  final List<String> _tamanhosDisponiveis = ['PP', 'P', 'M', 'G', 'GG', '36', '38', '40', '42', '44', '46'];
  final Map<String, TextEditingController> _estoqueControllers = {};

  bool _visivel = true;
  bool _isDuplicado = false;
  String _categoria = 'Outros';
  final List<String> _categoriasDisponiveis = ['Blusas', 'Calças', 'Shorts', 'Sapatos', 'Conjuntos', 'Acessórios', 'Outros'];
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
    _precoC = TextEditingController(text: p != null ? p.preco.toStringAsFixed(2).replaceAll('.', ',') : '');
    
    for (var tamanho in _tamanhosDisponiveis) {
      String valorEstoque = '';
      if (p != null && p.estoqueTamanhos.containsKey(tamanho)) {
        valorEstoque = p.estoqueTamanhos[tamanho].toString();
      }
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

  void _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    Map<String, int> estoqueSalvar = {};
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

    Navigator.pop(context); // close sheet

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
            color: Color(0xFFF7FAFD),
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(LucideIcons.x), onPressed: () => Navigator.pop(context)),
                 Text(
                   widget.produto == null ? 'Adicionar Produto' : 'Editar Produto', 
                   style: const TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.bold)
                 ),
                 PopupMenuButton<String>(
                   tooltip: 'Mais opções',
                   icon: const Icon(LucideIcons.moreVertical),
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                   onSelected: (value) async {
                     if (value == 'excluir' && widget.produto != null) {
                       final confirm = await showDialog<bool>(
                         context: context,
                         builder: (ctx) => AlertDialog(
                           title: const Text('Excluir Produto?'),
                           content: const Text('Esta ação é permanente.'),
                           actions: [
                             TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                             TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir', style: TextStyle(color: Colors.red))),
                           ],
                         ),
                       );
                       if (confirm == true) {
                         // Primeiro fechamos o modal para dar feedback imediato de saída
                         if (context.mounted) Navigator.pop(context);
                         
                         // Depois executamos a exclusão no backend
                         await ref.read(productControllerProvider.notifier).deleteProduto(widget.produto!.id, widget.produto!.imagemUrl);
                         
                         if (context.mounted) {
                           ScaffoldMessenger.of(context).showSnackBar(
                             const SnackBar(
                               content: Text('🗑️ Produto removido com sucesso.'),
                               behavior: SnackBarBehavior.floating,
                               backgroundColor: Color(0xFF1A1A1A),
                             ),
                           );
                         }
                       }
                     } else if (value == 'duplicar' && widget.produto != null) {
                       // Lógica de duplicação: mantemos os dados mas tratamos como um novo produto
                       showDialog(
                         context: context,
                         builder: (ctx) => AlertDialog(
                           title: const Text('Duplicar Produto?'),
                           content: const Text('O formulário será mantido, mas as imagens e o ID serão reiniciados para salvar como um novo item.'),
                           actions: [
                             TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
                             TextButton(
                               onPressed: () {
                                 Navigator.pop(ctx);
                                 // Aciona a lógica de duplicação limpando os dados "originais"
                                 setState(() {
                                   _isDuplicado = true;
                                   _imageFile = null; // Reinicia imagem para garantir que não use a antiga
                                   if (context.mounted) {
                                     ScaffoldMessenger.of(context).showSnackBar(
                                       const SnackBar(content: Text('🏷️ Modo Duplicação: Altere os dados e salve como novo.')),
                                     );
                                   }
                                 });
                               }, 
                               child: const Text('Duplicar')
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
                            SizedBox(width: 12),
                            Text('Duplicar Produto'),
                          ],
                        ),
                      ),
                     if (widget.produto != null)
                      const PopupMenuItem(
                        value: 'excluir',
                        child: Row(
                          children: [
                            Icon(LucideIcons.trash2, size: 18, color: Colors.red),
                            SizedBox(width: 12),
                            Text('Excluir Produto', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'limpar',
                        child: Row(
                          children: [
                            Icon(LucideIcons.eraser, size: 18),
                            SizedBox(width: 12),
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
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (ctx) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(leading: const Icon(LucideIcons.camera), title: const Text('Câmera'), onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.camera); }),
                              ListTile(leading: const Icon(LucideIcons.image), title: const Text('Galeria'), onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.gallery); }),
                            ],
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade400, width: 2, style: BorderStyle.solid), // Faking dashed border
                        ),
                        child: _imageFile != null
                            ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(_imageFile!, fit: BoxFit.cover))
                            : (widget.produto != null && widget.produto!.imagemUrl.isNotEmpty)
                                ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(widget.produto!.imagemUrl, fit: BoxFit.cover))
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(LucideIcons.camera, size: 32, color: Colors.black54),
                                          SizedBox(width: 16),
                                          Icon(LucideIcons.image, size: 32, color: Colors.black54),
                                        ],
                                      ),
                                      SizedBox(height: 16),
                                      Text('Clique para carregar fotos do produto\n(Recomendado 3:4)', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Colors.black54)),
                                    ],
                                  ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Nome do Produto', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nomeC,
                      decoration: const InputDecoration(hintText: 'Ex: Vestido Midi Floral', border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
                    ),
                    const SizedBox(height: 16),
                    const Text('Descrição', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descC,
                      maxLines: 3,
                      decoration: const InputDecoration(hintText: 'Detalhes sobre tecido, caimento e estilo...', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    const Text('Composição', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _composicaoC,
                      decoration: const InputDecoration(hintText: 'Ex: 100% Algodão', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    const Text('Guia de Medidas (Opcional)', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _guiaMedidasC,
                      maxLines: 2,
                      decoration: const InputDecoration(hintText: 'Ex: P: Busto 88cm | M: Busto 92cm...', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 24),
                    const Text('Estoque por Tamanho', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Deixe em branco os tamanhos não disponíveis.', style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 16,
                      children: _tamanhosDisponiveis.map((tamanho) {
                        return SizedBox(
                          width: 80,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(tamanho, style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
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
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Preço', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _precoC,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(prefixText: 'R\$ ', border: OutlineInputBorder()),
                                validator: (v) {
                                  if (v == null || v.isEmpty) return 'Obrigatório';
                                  final numValue = double.tryParse(v.replaceAll(',', '.'));
                                  if (numValue == null || numValue <= 0) return 'Preço inválido';
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const SizedBox(height: 24),
                    const Text('Categorização', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _categoria,
                      decoration: const InputDecoration(labelText: 'Departamento (Categoria)', border: OutlineInputBorder()),
                      items: _categoriasDisponiveis.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                      onChanged: (v) => setState(() => _categoria = v!),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _genero,
                            decoration: const InputDecoration(labelText: 'Gênero', border: OutlineInputBorder()),
                            items: ['Masculino', 'Feminino', 'Unissex'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                            onChanged: (v) => setState(() => _genero = v!),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _publico,
                            decoration: const InputDecoration(labelText: 'Público', border: OutlineInputBorder()),
                            items: ['Adulto', 'Infantil'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                            onChanged: (v) => setState(() => _publico = v!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Visível no catálogo', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold)),
                        Switch(
                          value: _visivel,
                          onChanged: (v) => setState(() => _visivel = v),
                          activeThumbColor: const Color(0xFF25D366),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                     SizedBox(
                       width: double.infinity,
                       height: 50,
                       child: ElevatedButton(
                         onPressed: _salvar,
                         style: ElevatedButton.styleFrom(
                           backgroundColor: Colors.black,
                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                         ),
                         child: const Row(
                           mainAxisAlignment: MainAxisAlignment.center,
                           children: [
                             Text('SALVAR', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2)),
                             SizedBox(width: 8),
                             Icon(LucideIcons.check, color: Colors.white, size: 20),
                           ],
                         ),
                       ),
                     ),
                     const SizedBox(height: 12),
                     SizedBox(
                       width: double.infinity,
                       height: 50,
                       child: TextButton(
                         onPressed: () => Navigator.pop(context),
                         style: TextButton.styleFrom(
                           foregroundColor: Colors.black54,
                         ),
                         child: const Text('CANCELAR', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                       ),
                     ),
                     const SizedBox(height: 32),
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
