import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../models/endereco.dart';
import '../../controllers/address_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../repositories/firebase_repository.dart';
import '../../utils/shipping_calculator.dart';

class AddressesView extends ConsumerWidget {
  const AddressesView({super.key});

  void _showAddressForm(BuildContext context, [Endereco? endereco]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF7FAFD),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _AddressFormSheet(endereco: endereco),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, Endereco endereco) async {
    final user = ref.read(currentUserProvider).value;
    if (user == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Endereço', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold)),
        content: Text('Deseja realmente remover o endereço "${endereco.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.black)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir', style: TextStyle(color: Color(0xFFC62828))),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(firebaseRepositoryProvider).deleteEndereco(user.id, endereco.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(userAddressesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Meus Endereços',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.black,
          ),
        ),
      ),
      body: addressesAsync.when(
        data: (enderecos) {
          if (enderecos.isEmpty) {
            return _buildEmptyState(context);
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                itemCount: enderecos.length,
                itemBuilder: (context, index) {
              final end = enderecos[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(LucideIcons.mapPin, size: 20, color: Color(0xFF1A1A1A)),
                            const SizedBox(width: 8),
                            Text(
                              end.titulo,
                              style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              icon: const Icon(LucideIcons.pencil, size: 20, color: Color(0xFF5F6368)),
                              onPressed: () => _showAddressForm(context, end),
                            ),
                            const SizedBox(width: 16),
                            IconButton(
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              icon: const Icon(LucideIcons.trash2, size: 20, color: Color(0xFFC62828)),
                              onPressed: () => _confirmDelete(context, ref, end),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    Text(
                      '${end.logradouro}, ${end.numero}',
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF1A1A1A)),
                    ),
                    if (end.complemento.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        end.complemento,
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368)),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '${end.bairro} - ${end.cidade}/${end.estado}',
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'CEP: ${end.cep}',
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368)),
                    ),
                  ],
                ),
              );
            },
          ),
          ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Colors.black)),
        error: (e, _) => Center(child: Text('Erro: $e')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddressForm(context),
        backgroundColor: const Color(0xFF1A1A1A),
        icon: const Icon(LucideIcons.plus, color: Colors.white, size: 20),
        label: const Text('Novo Endereço', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade200, width: 2),
              ),
              child: const Icon(LucideIcons.map, size: 48, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            const Text(
              'Nenhum endereço salvo',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Você ainda não adicionou locais para entrega. Salve seu endereço para agilizar suas compras.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                color: Color(0xFF5F6368),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressFormSheet extends ConsumerStatefulWidget {
  final Endereco? endereco;
  const _AddressFormSheet({this.endereco});

  @override
  ConsumerState<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends ConsumerState<_AddressFormSheet> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _tituloC;
  late TextEditingController _cepC;
  late TextEditingController _logradouroC;
  late TextEditingController _numeroC;
  late TextEditingController _complementoC;
  String? _bairroSelecionado;
  late TextEditingController _cidadeC;
  late TextEditingController _estadoC;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final e = widget.endereco;
    _tituloC = TextEditingController(text: e?.titulo ?? '');
    _cepC = TextEditingController(text: e?.cep ?? '');
    _logradouroC = TextEditingController(text: e?.logradouro ?? '');
    _numeroC = TextEditingController(text: e?.numero ?? '');
    _complementoC = TextEditingController(text: e?.complemento ?? '');
    _cidadeC = TextEditingController(text: e?.cidade ?? 'Maranguape');
    _estadoC = TextEditingController(text: e?.estado ?? 'CE');
    
    if (e != null && ShippingCalculator.bairrosPermitidos.contains(e.bairro)) {
      _bairroSelecionado = e.bairro;
    }
  }

  @override
  void dispose() {
    _tituloC.dispose();
    _cepC.dispose();
    _logradouroC.dispose();
    _numeroC.dispose();
    _complementoC.dispose();
    _cidadeC.dispose();
    _estadoC.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(currentUserProvider).value;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(firebaseRepositoryProvider);
      
      final novoEndereco = Endereco(
        id: widget.endereco?.id ?? '', // se for vazio, o Firestore cria um ID no .add()
        titulo: _tituloC.text.trim(),
        cep: _cepC.text.trim(),
        logradouro: _logradouroC.text.trim(),
        numero: _numeroC.text.trim(),
        complemento: _complementoC.text.trim(),
        bairro: _bairroSelecionado ?? '',
        cidade: _cidadeC.text.trim(),
        estado: _estadoC.text.trim(),
      );

      if (widget.endereco == null) {
        await repo.addEndereco(user.id, novoEndereco);
      } else {
        await repo.updateEndereco(user.id, novoEndereco);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildField(String label, TextEditingController controller, {bool required = true, TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF1A1A1A), width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        validator: required ? (val) => val == null || val.isEmpty ? 'Campo obrigatório' : null : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.endereco == null ? 'Novo Endereço' : 'Editar Endereço',
                style: const TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              _buildField('Título do Endereço (ex: Casa, Trabalho)', _tituloC),
              Row(
                children: [
                  Expanded(child: _buildField('CEP', _cepC, type: TextInputType.number)),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: _buildField('Cidade', _cidadeC)),
                ],
              ),
              _buildField('Logradouro (Rua, Avenida...)', _logradouroC),
              Row(
                children: [
                  Expanded(child: _buildField('Número', _numeroC, type: TextInputType.number)),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: _buildField('Complemento', _complementoC, required: false)),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _bairroSelecionado,
                      decoration: InputDecoration(
                        labelText: 'Bairro*',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFF1A1A1A), width: 2),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      isExpanded: true,
                      items: ShippingCalculator.bairrosPermitidos.map((bairro) {
                        return DropdownMenuItem(
                          value: bairro,
                          child: Text(
                            bairro,
                            style: const TextStyle(fontFamily: 'Inter', fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _bairroSelecionado = val;
                        });
                      },
                      validator: (val) => val == null || val.isEmpty ? 'Selecione um bairro' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: _buildField('Estado (UF)', _estadoC)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A1A1A),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Salvar Endereço', style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
