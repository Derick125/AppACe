import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../utils/app_alerts.dart';
import '../utils/app_theme.dart';
import 'main_layout.dart';

class RegisterView extends ConsumerStatefulWidget {
  const RegisterView({super.key});

  @override
  ConsumerState<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends ConsumerState<RegisterView> {
  final _nomeController     = TextEditingController();
  final _telefoneController = TextEditingController();
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _register() async {
    final nome    = _nomeController.text.trim();
    final telefone = _telefoneController.text.trim();
    final email   = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm  = _confirmPasswordController.text;

    if (nome.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      AppAlerts.showError(context, 'Por favor, preencha todos os campos obrigatórios.');
      return;
    }

    if (password != confirm) {
      AppAlerts.showError(context, 'As senhas não coincidem.');
      return;
    }

    try {
      await ref.read(authControllerProvider.notifier).register(
        email: email,
        password: password,
        nome: nome,
        telefone: telefone,
        role: 'client',
      );

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainLayout()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        AppAlerts.showError(context, 'Erro ao realizar o cadastro. Verifique os dados e tente novamente.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: AppColors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text('CRIAR CONTA', style: AppTextStyles.caption),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Crie sua conta', style: AppTextStyles.displayMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Preencha seus dados para acessar o catálogo',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xl),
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
                        TextField(
                          controller: _nomeController,
                          decoration: appInputDecoration('Nome Completo*', icon: LucideIcons.user),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        TextField(
                          controller: _telefoneController,
                          keyboardType: TextInputType.phone,
                          decoration: appInputDecoration('Telefone', icon: LucideIcons.phone),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: appInputDecoration('E-mail*', icon: LucideIcons.mail),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: appInputDecoration('Senha*', icon: LucideIcons.lock),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        TextField(
                          controller: _confirmPasswordController,
                          obscureText: true,
                          decoration: appInputDecoration('Confirmar Senha*', icon: LucideIcons.lock),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: authState.isLoading ? null : _register,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.black,
                              shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
                            ),
                            child: authState.isLoading
                                ? const SizedBox(
                                    width: 20, height: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : Text(
                                    'Cadastrar e Entrar',
                                    style: AppTextStyles.titleMedium.copyWith(color: Colors.white),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
