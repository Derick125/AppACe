import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/navigation_controller.dart';

import '../account_sections/addresses_view.dart';
import '../account_sections/help_center_view.dart';
import '../account_sections/orders_view.dart';
import '../login_view.dart';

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

    return Drawer(
      backgroundColor: const Color(0xFFF7FAFD),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 24,
              bottom: 24,
              left: 20,
              right: 20,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      user != null && user.nome.isNotEmpty
                          ? user.nome[0].toUpperCase()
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
                        user?.nome ?? 'Carregando...',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A1A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: Color(0xFF5F6368),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (user?.isAdmin == true) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A1A),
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
          ),
          // Body (Navegação)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _buildDrawerItem(
                  icon: LucideIcons.layoutGrid,
                  title: 'Catálogo',
                  onTap: () {
                    Navigator.pop(context); // Fecha o drawer
                    ref.read(navigationProvider.notifier).state = 0;
                  },
                ),
                if (user?.isClient == true) ...[
                  _buildDrawerItem(
                    icon: LucideIcons.shoppingCart,
                    title: 'Meu Carrinho',
                    onTap: () {
                      Navigator.pop(context);
                      ref.read(navigationProvider.notifier).state = 1;
                    },
                  ),
                ],
                _buildDrawerItem(
                  icon: LucideIcons.user,
                  title: 'Minha Conta',
                  onTap: () {
                    Navigator.pop(context);
                    ref.read(navigationProvider.notifier).state = user?.isAdmin == true ? 1 : 2;
                  },
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Divider(color: Color(0xFFEEEEEE)),
                ),
                if (user?.isAdmin == true) ...[
                  _buildDrawerItem(
                    icon: LucideIcons.settings,
                    title: 'Painel de Gestão',
                    onTap: () {
                      Navigator.pop(context);
                      ref.read(navigationProvider.notifier).state = 2; // Aba de admin
                    },
                  ),
                ],
                _buildDrawerItem(
                  icon: LucideIcons.package,
                  title: user?.isAdmin == true ? 'Todos os Pedidos' : 'Meus Pedidos',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const OrdersView()),
                    );
                  },
                ),
                if (user?.isClient == true) ...[
                  _buildDrawerItem(
                    icon: LucideIcons.mapPin,
                    title: 'Meus Endereços',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AddressesView()),
                      );
                    },
                  ),
                ],
                _buildDrawerItem(
                  icon: LucideIcons.helpCircle,
                  title: 'Central de Ajuda',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HelpCenterView()),
                    );
                  },
                ),
              ],
            ),
          ),
          // Footer
          Container(
            padding: const EdgeInsets.all(20),
            child: OutlinedButton.icon(
              onPressed: () => _logout(context, ref),
              icon: const Icon(LucideIcons.logOut, size: 18, color: Color(0xFFC62828)),
              label: const Text(
                'Sair da Conta',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFC62828),
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                side: const BorderSide(color: Color(0xFFFFE0E0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF1A1A1A), size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1A1A1A),
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      onTap: onTap,
    );
  }
}
