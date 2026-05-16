import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/order_controller.dart';
import '../models/usuario.dart';
import '../repositories/firebase_repository.dart';
import '../utils/app_alerts.dart';
import '../utils/app_theme.dart';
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
  final _nomeC     = TextEditingController();
  final _telefoneC = TextEditingController();

  @override
  void dispose() {
    _nomeC.dispose();
    _telefoneC.dispose();
    super.dispose();
  }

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

  /// Firebase exige reautenticação com a senha atual para permitir alteração de senha.
  void _showChangePasswordDialog() {
    final senhaAtualC    = TextEditingController();
    final novaSenhaC     = TextEditingController();
    final confirmarSenhaC = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          title: const Row(
            children: [
              Icon(LucideIcons.lock, size: 20),
              SizedBox(width: AppSpacing.sm),
              Text('Alterar Senha', style: AppTextStyles.headlineMedium),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: senhaAtualC,
                obscureText: true,
                decoration: appInputDecoration('Senha Atual', icon: LucideIcons.lock),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: novaSenhaC,
                obscureText: true,
                decoration: appInputDecoration('Nova Senha', icon: LucideIcons.key),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: confirmarSenhaC,
                obscureText: true,
                decoration: appInputDecoration('Confirmar Nova Senha', icon: LucideIcons.key),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancelar', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
            ),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (novaSenhaC.text != confirmarSenhaC.text) {
                        AppAlerts.showError(context, 'As senhas não coincidem.');
                        return;
                      }
                      if (novaSenhaC.text.length < 6) {
                        AppAlerts.showError(context, 'A nova senha deve ter ao menos 6 caracteres.');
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
                        if (mounted) AppAlerts.showSuccess(context, 'Senha alterada com sucesso!');
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (mounted) AppAlerts.showError(context, 'Senha atual incorreta. Tente novamente.');
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.black,
                shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(color: AppColors.surface, strokeWidth: 2),
                    )
                  : Text('Salvar', style: AppTextStyles.titleMedium.copyWith(color: AppColors.surface)),
            ),
          ],
        ),
      ),
    );
  }

  void _saveProfile(String uid) async {
    final repository = ref.read(firebaseRepositoryProvider);
    await repository.updateUserProfile(uid, {
      'nome': _nomeC.text.trim(),
      'telefone': _telefoneC.text.trim(),
    });
    ref.invalidate(currentUserProvider);
    setState(() => _isEditing = false);
    if (mounted) AppAlerts.showSuccess(context, 'Perfil atualizado com sucesso.');
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    final authUser  = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text('Minha Conta', style: AppTextStyles.headlineLarge),
        actions: [
          if (!_isEditing)
            IconButton(
              tooltip: 'Editar Perfil',
              icon: const Icon(LucideIcons.pencil, color: AppColors.black),
              onPressed: () {
                final fetchedUser = userAsync.value;
                final currentAppUser = fetchedUser ??
                    (authUser != null
                        ? AppUser(
                            id: authUser.uid,
                            nome: authUser.displayName ?? 'Usuário',
                            email: authUser.email ?? '',
                            role: 'client',
                            telefone: '',
                          )
                        : null);

                if (currentAppUser != null) {
                  _nomeC.text     = currentAppUser.nome;
                  _telefoneC.text = currentAppUser.telefone;
                  setState(() => _isEditing = true);
                }
              },
            )
          else
            TextButton(
              onPressed: () => setState(() => _isEditing = false),
              child: Text(
                'Cancelar',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.black)),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (fetchedUser) {
          final appUser = fetchedUser ??
              (authUser != null
                  ? AppUser(
                      id: authUser.uid,
                      nome: authUser.displayName ?? 'Usuário',
                      email: authUser.email ?? '',
                      role: 'client',
                      telefone: '',
                    )
                  : null);

          if (appUser == null) {
            return Center(
              child: Text(
                'Não foi possível carregar os dados.',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
            );
          }

          if (!_isEditing) {
            _nomeC.text     = appUser.nome;
            _telefoneC.text = appUser.telefone;
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.base,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Avatar com inicial do nome
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: AppColors.black,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.black.withValues(alpha: 0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          appUser.nome.isNotEmpty ? appUser.nome[0].toUpperCase() : '?',
                          style: AppTextStyles.displayLarge.copyWith(
                            fontSize: 36,
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text(appUser.nome, style: AppTextStyles.displayMedium),
                    const SizedBox(height: AppSpacing.xs + 2),
                    // Badge de role (Admin / Cliente)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: appUser.isAdmin ? AppColors.black : AppColors.border,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            appUser.isAdmin ? LucideIcons.shieldCheck : LucideIcons.user,
                            size: 12,
                            color: appUser.isAdmin ? AppColors.surface : AppColors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            appUser.isAdmin ? 'Administrador' : 'Cliente',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: appUser.isAdmin ? AppColors.surface : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),

                    if (_isEditing) ...[
                      _buildSection(
                        title: 'Editar Informações',
                        child: Column(
                          children: [
                            TextField(
                              controller: _nomeC,
                              decoration: appInputDecoration('Nome Completo', icon: LucideIcons.user),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextField(
                              controller: _telefoneC,
                              keyboardType: TextInputType.phone,
                              decoration: appInputDecoration('Telefone / WhatsApp', icon: LucideIcons.phone),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: FilledButton(
                                onPressed: () => _saveProfile(appUser.id),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.black,
                                  shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                                ),
                                child: Text(
                                  'Salvar Alterações',
                                  style: AppTextStyles.titleMedium.copyWith(color: AppColors.surface),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      _buildSection(
                        title: 'Informações Pessoais',
                        child: Column(
                          children: [
                            _buildInfoRow(LucideIcons.user, 'Nome', appUser.nome),
                            const Divider(height: AppSpacing.xl),
                            _buildInfoRow(LucideIcons.mail, 'E-mail', authUser?.email ?? appUser.email),
                            const Divider(height: AppSpacing.xl),
                            _buildInfoRow(
                              LucideIcons.phone,
                              'Telefone',
                              appUser.telefone.isNotEmpty ? appUser.telefone : 'Não informado',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.base),
                      _buildSection(
                        title: appUser.isAdmin ? 'Gestão de Vendas' : 'Minhas Compras',
                        child: Column(
                          children: [
                            if (appUser.isAdmin) ...[
                              _buildActionRow(
                                icon: LucideIcons.clipboardList,
                                label: 'Gerenciar Pedidos',
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => const OrdersView()),
                                  );
                                },
                                trailing: ref.watch(todosPedidosProvider).when(
                                  data: (p) {
                                    final pendentes = p.where((o) => o.status == 'pendente').length;
                                    if (pendentes == 0) return null;
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                        vertical: AppSpacing.xs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.error,
                                        borderRadius: BorderRadius.circular(AppRadius.full),
                                      ),
                                      child: Text(
                                        '$pendentes',
                                        style: AppTextStyles.caption.copyWith(color: AppColors.surface),
                                      ),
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
                      const SizedBox(height: AppSpacing.base),
                      _buildSection(
                        title: 'Segurança',
                        child: _buildActionRow(
                          icon: LucideIcons.lock,
                          label: 'Alterar Senha',
                          onTap: _showChangePasswordDialog,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.base),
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
                    const SizedBox(height: AppSpacing.base),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
                      ),
                      child: _buildActionRow(
                        icon: LucideIcons.logOut,
                        label: 'Sair da Conta',
                        onTap: _logout,
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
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
          Text(title.toUpperCase(), style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.base),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.black),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.labelSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(
                value,
                style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600),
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
    Color color = AppColors.black,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.base),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            if (trailing != null) ...[
              trailing,
              const SizedBox(width: AppSpacing.md),
            ],
            Icon(LucideIcons.chevronRight, size: 18, color: color.withValues(alpha: 0.5)),
          ],
        ),
      ),
    );
  }
}
