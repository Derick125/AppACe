import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/order_controller.dart';
import '../models/usuario.dart';
import '../repositories/firebase_repository.dart';
import 'account_sections/about_store_view.dart';
import 'account_sections/addresses_view.dart';
import 'account_sections/help_center_view.dart';
import 'account_sections/orders_view.dart';
import 'login_view.dart';

class AccountView extends ConsumerStatefulWidget {
  const AccountView({super.key});

  @override
  ConsumerState<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends ConsumerState<AccountView> {
  bool _isEditing = false;
  final _nomeC = TextEditingController();
  final _telefoneC = TextEditingController();

  void _logout() async {
    await ref.read(authControllerProvider.notifier).logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginView()),
        (route) => false,
      );
    }
  }

  void _showChangePasswordDialog() {
    final senhaAtualC = TextEditingController();
    final novaSenhaC = TextEditingController();
    final confirmarSenhaC = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(LucideIcons.lock, size: 20),
              SizedBox(width: 8),
              Text('Alterar Senha', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: senhaAtualC,
                obscureText: true,
                decoration: _inputDec('Senha Atual', LucideIcons.lock),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: novaSenhaC,
                obscureText: true,
                decoration: _inputDec('Nova Senha', LucideIcons.key),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmarSenhaC,
                obscureText: true,
                decoration: _inputDec('Confirmar Nova Senha', LucideIcons.key),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar', style: TextStyle(fontFamily: 'Inter', color: Colors.black54)),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (novaSenhaC.text != confirmarSenhaC.text) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('As senhas não coincidem.')),
                        );
                        return;
                      }
                      if (novaSenhaC.text.length < 6) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('A nova senha deve ter ao menos 6 caracteres.')),
                        );
                        return;
                      }
                      setDialogState(() => isLoading = true);
                      try {
                        final user = FirebaseAuth.instance.currentUser!;
                        final cred = EmailAuthProvider.credential(
                          email: user.email!,
                          password: senhaAtualC.text,
                        );
                        await user.reauthenticateWithCredential(cred);
                        await user.updatePassword(novaSenhaC.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('✅ Senha alterada com sucesso!')),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Senha atual incorreta. Tente novamente.')),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A1A1A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: isLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Salvar', style: TextStyle(fontFamily: 'Inter', color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDec(String label, IconData icon) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontFamily: 'Inter', color: Color(0xFF5F6368)),
        prefixIcon: Icon(icon, size: 18, color: const Color(0xFF1A1A1A)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF1A1A1A), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      );

  void _saveProfile(String uid) async {
    final repository = ref.read(firebaseRepositoryProvider);
    await repository.updateUserProfile(uid, {
      'nome': _nomeC.text.trim(),
      'telefone': _telefoneC.text.trim(),
    });
    ref.invalidate(currentUserProvider);
    setState(() => _isEditing = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Perfil atualizado com sucesso!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    final authUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Minha Conta',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        actions: [
          if (!_isEditing)
            IconButton(
              tooltip: 'Editar Perfil',
              icon: const Icon(LucideIcons.pencil, color: Colors.black),
              onPressed: () {
                final fetchedUser = userAsync.value;
                final currentAppUser = fetchedUser ?? (authUser != null ? AppUser(
                  id: authUser.uid,
                  nome: authUser.displayName ?? 'Usuário',
                  email: authUser.email ?? '',
                  role: 'client',
                  telefone: '',
                ) : null);

                if (currentAppUser != null) {
                  _nomeC.text = currentAppUser.nome;
                  _telefoneC.text = currentAppUser.telefone;
                  setState(() => _isEditing = true);
                }
              },
            )
          else
            TextButton(
              onPressed: () => setState(() => _isEditing = false),
              child: const Text('Cancelar', style: TextStyle(fontFamily: 'Inter', color: Colors.black54)),
            ),
        ],
      ),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF1A1A1A))),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (fetchedUser) {
          final appUser = fetchedUser ?? (authUser != null ? AppUser(
            id: authUser.uid,
            nome: authUser.displayName ?? 'Usuário',
            email: authUser.email ?? '',
            role: 'client',
            telefone: '',
          ) : null);

          if (appUser == null) {
            return const Center(
              child: Text(
                'Não foi possível carregar os dados.',
                style: TextStyle(fontFamily: 'Inter', color: Color(0xFF5F6368)),
              ),
            );
          }

          if (!_isEditing) {
            _nomeC.text = appUser.nome;
            _telefoneC.text = appUser.telefone;
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      appUser.nome.isNotEmpty ? appUser.nome[0].toUpperCase() : '?',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  appUser.nome,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 6),
                // Badge de role
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: appUser.isAdmin
                        ? const Color(0xFF1A1A1A)
                        : const Color(0xFFEEF0F3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        appUser.isAdmin ? LucideIcons.shieldCheck : LucideIcons.user,
                        size: 12,
                        color: appUser.isAdmin ? Colors.white : const Color(0xFF5F6368),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        appUser.isAdmin ? 'Administrador' : 'Cliente',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: appUser.isAdmin ? Colors.white : const Color(0xFF5F6368),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Modo edição
                if (_isEditing) ...[
                  _buildSection(
                    title: 'Editar Informações',
                    child: Column(
                      children: [
                        TextField(
                          controller: _nomeC,
                          decoration: _inputDec('Nome Completo', LucideIcons.user),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _telefoneC,
                          keyboardType: TextInputType.phone,
                          decoration: _inputDec('Telefone / WhatsApp', LucideIcons.phone),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () => _saveProfile(appUser.id),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A1A1A),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text(
                              'Salvar Alterações',
                              style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // Modo visualização — Informações
                  _buildSection(
                    title: 'Informações Pessoais',
                    child: Column(
                      children: [
                        _buildInfoRow(LucideIcons.user, 'Nome', appUser.nome),
                        const Divider(height: 24),
                        _buildInfoRow(LucideIcons.mail, 'E-mail', authUser?.email ?? appUser.email),
                        const Divider(height: 24),
                        _buildInfoRow(
                          LucideIcons.phone,
                          'Telefone',
                          appUser.telefone.isNotEmpty ? appUser.telefone : 'Não informado',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Seção Dinâmica: Compras (Cliente) ou Gestão (Admin)
                  _buildSection(
                    title: appUser.isAdmin ? 'Gestão de Vendas' : 'Minhas Compras',
                    child: Column(
                      children: [
                        if (appUser.isAdmin) ...[
                          _buildActionRow(
                            icon: LucideIcons.clipboardList,
                            label: 'Gerenciar Pedidos',
                            onTap: () {
                              // Navega para o Painel de Controle (ManagementView)
                              // Nota: Como estamos no MainLayout, poderíamos disparar um callback para mudar de aba, 
                              // mas abrir uma tela dedicada de pedidos admin é mais limpo.
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const OrdersView()), // Aqui podemos filtrar por todos se for admin
                              );
                            },
                            trailing: ref.watch(todosPedidosProvider).when(
                              data: (p) {
                                final pendentes = p.where((o) => o.status == 'pendente').length;
                                if (pendentes == 0) return null;
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: const Color(0xFFC62828), borderRadius: BorderRadius.circular(10)),
                                  child: Text('$pendentes', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                );
                              },
                              loading: () => null,
                              error: (err, stack) => null,
                            ),
                          ),
                        ] else ...[
                          _buildActionRow(
                            icon: LucideIcons.package,
                            label: 'Meus Pedidos',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const OrdersView()),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          _buildActionRow(
                            icon: LucideIcons.mapPin,
                            label: 'Meus Endereços',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const AddressesView()),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Ações de Conta
                  _buildSection(
                    title: 'Segurança',
                    child: _buildActionRow(
                      icon: LucideIcons.lock,
                      label: 'Alterar Senha',
                      onTap: _showChangePasswordDialog,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Suporte
                  _buildSection(
                    title: 'Suporte',
                    child: Column(
                      children: [
                        _buildActionRow(
                          icon: LucideIcons.helpCircle,
                          label: 'Central de Ajuda',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const HelpCenterView()),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        _buildActionRow(
                          icon: LucideIcons.info,
                          label: 'Sobre a Loja',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AboutStoreView()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                // Botão de Sair
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFE0E0)),
                  ),
                  child: _buildActionRow(
                    icon: LucideIcons.logOut,
                    label: 'Sair da Conta',
                    onTap: _logout,
                    color: const Color(0xFFC62828),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
          ),
          );
        },
      ),
    );
  }

  Widget _buildSection({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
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
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF5F6368),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF1A1A1A)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: Color(0xFF5F6368),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Widget? trailing,
    Color color = const Color(0xFF1A1A1A),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            if (trailing != null) ...[
              trailing,
              const SizedBox(width: 12),
            ],
            Icon(LucideIcons.chevronRight, size: 18, color: color.withValues(alpha: 0.5)),
          ],
        ),
      ),
    );
  }
}
