import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../controllers/auth_controller.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_theme.dart';
import '../account_sections/about_store_view.dart';
import '../account_sections/help_center_view.dart';
import '../login_view.dart';
import '../wishlist_view.dart';

/// Drawer lateral com itens SECUNDÁRIOS.
/// Navegação principal permanece exclusivamente no BottomNavigationBar/NavigationRail.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  void _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authControllerProvider.notifier).logout();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginView()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Drawer(
      backgroundColor: context.scaffoldColor,
      child: Column(
        children: [
          // ── Header ─────────────────────────────
          _DrawerHeader(user: user),

          // ── Corpo ──────────────────────────────
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              children: [
                _SectionLabel('LOJA'),
                _DrawerItem(
                  icon: Icons.favorite_border,
                  title: 'Lista de Desejos',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WishlistView()),
                    );
                  },
                ),
                _DrawerItem(
                  icon: LucideIcons.store,
                  title: 'Sobre a Loja',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AboutStoreView()),
                    );
                  },
                ),

                _SectionLabel('SUPORTE'),
                _DrawerItem(
                  icon: LucideIcons.helpCircle,
                  title: 'Central de Ajuda',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const HelpCenterView()),
                    );
                  },
                ),
                _DrawerItem(
                  icon: LucideIcons.fileText,
                  title: 'Termos de Uso',
                  onTap: () {
                    Navigator.pop(context);
                    _showTerms(context);
                  },
                ),

                const Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Divider(),
                ),

                _SectionLabel('PREFERÊNCIAS'),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: SwitchListTile.adaptive(
                    secondary: Icon(
                      isDark ? LucideIcons.moon : LucideIcons.sun,
                      size: 22,
                      color: context.textPrimaryColor,
                    ),
                    title: Text(
                      'Modo Escuro',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textPrimaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    value: isDark,
                    activeTrackColor: AppColors.black,
                    onChanged: (_) =>
                        ref.read(themeModeProvider.notifier).toggle(),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ],
            ),
          ),

          // ── Footer: Logout ──────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: OutlinedButton.icon(
              onPressed: () => _logout(context, ref),
              icon: const Icon(LucideIcons.logOut,
                  size: 18, color: AppColors.error),
              label: const Text(
                'Sair da Conta',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.bold,
                  color: AppColors.error,
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                side: const BorderSide(color: Color(0xFFFFE0E0)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showTerms(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scroll) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text('Termos de Uso', style: AppTextStyles.headlineLarge),
              const SizedBox(height: AppSpacing.base),
              Expanded(
                child: SingleChildScrollView(
                  controller: scroll,
                  child: Text(
                    '1. USO DO APLICATIVO\n'
                    'Este aplicativo é destinado à compra de produtos de moda da loja William Modas.\n\n'
                    '2. PRIVACIDADE\n'
                    'Seus dados pessoais são tratados com segurança e utilizados apenas para processamento de pedidos e comunicação sobre sua compra.\n\n'
                    '3. PAGAMENTOS\n'
                    'Os pagamentos são realizados via PIX após confirmação do pedido pelo WhatsApp. O pedido só é confirmado após o comprovante de pagamento.\n\n'
                    '4. TROCAS E DEVOLUÇÕES\n'
                    'Produtos podem ser trocados em até 7 dias após o recebimento, desde que não utilizados e na embalagem original.\n\n'
                    '5. ENTREGA\n'
                    'O prazo de entrega varia conforme a região. O frete é calculado com base no endereço de entrega informado no pedido.',
                    style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary, height: 1.6),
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

class _DrawerHeader extends StatelessWidget {
  final dynamic user;
  const _DrawerHeader({this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 24,
        bottom: 24,
        left: 20,
        right: 20,
      ),
      decoration: BoxDecoration(
        color: context.cardColor,
        border: Border(bottom: BorderSide(color: context.borderColor)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.black,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Center(
              child: Text(
                user != null && (user!.nome as String).isNotEmpty
                    ? (user!.nome as String)[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.nome as String? ?? 'Carregando...',
                  style: AppTextStyles.titleLarge
                      .copyWith(color: context.textPrimaryColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email as String? ?? '',
                  style: AppTextStyles.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (user?.isAdmin == true) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.black,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Administrador',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
      child: Text(
        label,
        style: AppTextStyles.caption
            .copyWith(color: context.textSecondaryColor),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _DrawerItem(
      {required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: context.textPrimaryColor, size: 22),
      title: Text(
        title,
        style: AppTextStyles.bodyMedium.copyWith(
          color: context.textPrimaryColor,
          fontWeight: FontWeight.w500,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      onTap: onTap,
    );
  }
}
