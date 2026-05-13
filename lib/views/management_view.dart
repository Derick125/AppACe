import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/product_controller.dart';
import '../models/produto.dart';

/// Painel do Administrador (Gerenciamento de Inventário).
/// 
/// Restrita para usuários autenticados, esta tela lista todos os produtos num formato
/// de tabela/lista, permitindo Inserção, Edição e Exclusão (CRUD) de produtos no Firestore.
class ManagementView extends ConsumerStatefulWidget {
  const ManagementView({super.key});

  @override
  ConsumerState<ManagementView> createState() => _ManagementViewState();
}

class _ManagementViewState extends ConsumerState<ManagementView> {
  void _logout() async {
    await ref.read(authControllerProvider.notifier).logout();
    // A navbar cuida de re-renderizar para LoginView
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
      builder: (context) => _ProductFormSheet(produto: produto),
    );
  }

  @override
  Widget build(BuildContext context) {
    final produtosAsync = ref.watch(produtosProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(LucideIcons.menu, color: Colors.black),
          onPressed: () {},
        ),
        title: const Text(
          'William Modas',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.logOut, color: Colors.black),
            onPressed: _logout,
          )
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Gerenciar Produtos',
              style: TextStyle(fontFamily: 'Inter', fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Controle total sobre o inventário da loja.',
              style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368)),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: produtosAsync.when(
              data: (produtos) {
                if (produtos.isEmpty) {
                  return const Center(child: Text('Nenhum produto cadastrado.', style: TextStyle(fontFamily: 'Inter')));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: produtos.length,
                  itemBuilder: (context, index) {
                    final p = produtos[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(8),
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
                                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 16),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'R\$ ${p.preco.toStringAsFixed(2).replaceAll('.', ',')}',
                                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, color: Color(0xFF5F6368), fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(LucideIcons.pencil, size: 20),
                              onPressed: () => _showProductForm(p),
                            ),
                            IconButton(
                              icon: const Icon(LucideIcons.trash2, color: Color(0xFFC62828), size: 20),
                              onPressed: () => _showDeleteDialog(p),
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
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showProductForm(),
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: const Icon(LucideIcons.plus, color: Colors.white),
      ),
    );
  }
}

class _ProductFormSheet extends ConsumerStatefulWidget {
  final Produto? produto;
  const _ProductFormSheet({this.produto});

  @override
  ConsumerState<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nomeC;
  late TextEditingController _descC;
  late TextEditingController _precoC;
  String _tamanhoSelecionado = 'Selecione';
  bool _visivel = true;
  File? _imageFile;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final p = widget.produto;
    _nomeC = TextEditingController(text: p?.nome ?? '');
    _descC = TextEditingController(text: p?.descricao ?? '');
    _precoC = TextEditingController(text: p != null ? p.preco.toStringAsFixed(2).replaceAll('.', ',') : '');
    if (p != null && p.tamanho.isNotEmpty) {
      _tamanhoSelecionado = p.tamanho;
    }
  }

  Future<void> _pickImage(ImageSource src) async {
    final picked = await _picker.pickImage(source: src);
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  void _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_tamanhoSelecionado == 'Selecione') return;

    final p = Produto(
      id: widget.produto?.id ?? '',
      nome: _nomeC.text,
      descricao: _descC.text,
      tamanho: _tamanhoSelecionado,
      preco: double.parse(_precoC.text.replaceAll(',', '.')),
      imagemUrl: widget.produto?.imagemUrl ?? '',
      dataCadastro: widget.produto?.dataCadastro ?? DateTime.now(),
    );

    Navigator.pop(context); // close sheet

    if (widget.produto == null) {
      await ref.read(productControllerProvider.notifier).addProduto(p, _imageFile);
    } else {
      await ref.read(productControllerProvider.notifier).updateProduto(p.id, p.toMap(), _imageFile);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
                const Text('Adicionar Produto', style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(LucideIcons.moreVertical), onPressed: () {}),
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
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Tamanho', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                initialValue: _tamanhoSelecionado,
                                decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12)),
                                items: ['Selecione', 'P', 'M', 'G', 'GG', 'Único'].map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontFamily: 'Inter')))).toList(),
                                onChanged: (v) => setState(() => _tamanhoSelecionado = v!),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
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
                                validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
                              ),
                            ],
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
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
