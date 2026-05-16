import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../repositories/firebase_repository.dart';
import '../utils/app_theme.dart';
import 'main_layout.dart';
import 'register_view.dart';

/// Tela de Autenticação.
/// 
/// Apresenta o formulário de e-mail e senha. Utiliza o [AuthController] 
/// para validar as credenciais junto ao Firebase Auth. Caso os dados sejam
/// válidos, o próprio sistema de rotas no [MainLayout] reage à mudança de estado.
class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = false;
  bool _isAdminLogin = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(LucideIcons.alertCircle, color: Colors.white),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(message, style: AppTextStyles.bodyMedium.copyWith(color: Colors.white)),
            ),
            IconButton(
              icon: const Icon(LucideIcons.x, color: Colors.white, size: 16),
              onPressed: () => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
            ),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        margin: const EdgeInsets.all(AppSpacing.base),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// Exibe um diálogo de erro destacado quando o usuário tenta acessar
  /// a área errada (cliente na aba admin ou admin na aba cliente).
  void _showRoleErrorDialog({
    required IconData icon,
    required String titulo,
    required String descricao,
    required String abaCorreta,
    required bool deveIrParaAdmin,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.3), width: 2),
              ),
              child: Icon(icon, size: 36, color: AppColors.warning),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(titulo, textAlign: TextAlign.center, style: AppTextStyles.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(descricao, textAlign: TextAlign.center, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary, height: 1.5)),
            const SizedBox(height: AppSpacing.lg),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: AppRadius.smAll,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.info, size: 16, color: AppColors.info),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Use a aba "$abaCorreta" para acessar.',
                      style: AppTextStyles.labelLarge.copyWith(color: AppColors.info),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text('Fechar', style: AppTextStyles.bodySmall.copyWith(color: Colors.black54)),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() => _isAdminLogin = deveIrParaAdmin);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    'Ir para "$abaCorreta"',
                    style: AppTextStyles.labelLarge.copyWith(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showErrorSnackbar('Por favor, preencha e-mail e senha.');
      return;
    }

    try {
      // 1. Faz o login no Firebase Auth
      await ref.read(authControllerProvider.notifier).login(
            _emailController.text.trim(),
            _passwordController.text,
          );

      // 2. Busca os dados do usuário no Firestore para verificar a role
      final repository = ref.read(firebaseRepositoryProvider);
      final firebaseUser = repository.currentUser;
      if (firebaseUser == null) return;

      final appUser = await repository.getUser(firebaseUser.uid);

      if (appUser == null) {
        await ref.read(authControllerProvider.notifier).logout();
        if (mounted) _showErrorSnackbar('Conta não encontrada. Contate o suporte.');
        return;
      }

      // 3. Valida: modo selecionado x role real
      final tentouComoAdmin = _isAdminLogin;
      final eAdmin = appUser.isAdmin;

      if (tentouComoAdmin && !eAdmin) {
        // Cliente tentou entrar pela área de Administração
        await ref.read(authControllerProvider.notifier).logout();
        if (mounted) {
          _showRoleErrorDialog(
            icon: LucideIcons.shieldOff,
            titulo: 'Acesso Negado',
            descricao: 'Esta área é exclusiva para administradores. '
                'Você está tentando acessar com uma conta de cliente.',
            abaCorreta: 'Sou Cliente',
            deveIrParaAdmin: false,
          );
        }
        return;
      }

      if (!tentouComoAdmin && eAdmin) {
        // Admin tentou entrar pela área de Clientes
        await ref.read(authControllerProvider.notifier).logout();
        if (mounted) {
          _showRoleErrorDialog(
            icon: LucideIcons.userX,
            titulo: 'Conta de Administrador',
            descricao: 'Esta conta pertence a um administrador da loja. '
                'Clientes devem usar a área "Sou Cliente".',
            abaCorreta: 'Administração',
            deveIrParaAdmin: true,
          );
        }
        return;
      }

      // 4. Tudo certo — redireciona para o app
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainLayout()),
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackbar('Usuário ou senha incorretos. Tente novamente.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: AppSpacing.lg),
                  Text('WILLIAM MODAS', style: AppTextStyles.caption),
                  const SizedBox(height: AppSpacing.xl),

                  // Role switcher
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Row(
                      children: [
                        _RoleTab(label: 'Sou Cliente', selected: !_isAdminLogin, onTap: () => setState(() => _isAdminLogin = false)),
                        _RoleTab(label: 'Administração', selected: _isAdminLogin, onTap: () => setState(() => _isAdminLogin = true)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  // Login card
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          _isAdminLogin ? 'Acesso Restrito' : 'Bem-vindo de volta',
                          style: AppTextStyles.displayMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          _isAdminLogin
                              ? 'Insira suas credenciais para gerenciar o catálogo'
                              : 'Acesse sua conta para conferir as novidades',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: appInputDecoration('E-mail', icon: LucideIcons.mail),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: appInputDecoration('Senha', icon: LucideIcons.lock),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    value: _rememberMe,
                                    onChanged: (val) => setState(() => _rememberMe = val!),
                                    activeColor: AppColors.black,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text('Lembrar acesso', style: AppTextStyles.bodySmall),
                              ],
                            ),
                            Text('Esqueceu a senha?', style: AppTextStyles.bodySmall),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton.icon(
                            onPressed: authState.isLoading ? null : _login,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.black,
                              shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                            ),
                            icon: authState.isLoading
                                ? const SizedBox(
                                    width: 18, height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Icon(LucideIcons.arrowRight, size: 18, color: Colors.white),
                            label: Text(
                              authState.isLoading ? 'Entrando...' : 'Entrar',
                              style: AppTextStyles.titleMedium.copyWith(color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Register link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Ainda não tem conta?', style: AppTextStyles.bodySmall),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RegisterView()),
                        ),
                        child: Text(
                          'Cadastre-se',
                          style: AppTextStyles.labelLarge.copyWith(color: AppColors.black),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.shieldCheck, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: AppSpacing.xs),
                      Text('Conexão criptografada e segura', style: AppTextStyles.labelSmall),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.base),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _RoleTab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: selected ? AppColors.black : Colors.transparent,
            borderRadius: AppRadius.smAll,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelLarge.copyWith(
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
