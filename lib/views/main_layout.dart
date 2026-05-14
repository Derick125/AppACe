import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/navigation_controller.dart';
import 'cart_view.dart';
import 'catalog_view.dart';
import 'account_view.dart';
import 'login_view.dart';
import 'management_view.dart';

/// Layout base da aplicação que contém a [BottomNavigationBar].
///
/// Clientes veem: Catálogo, Carrinho, Conta
/// Admins veem:   Catálogo, Conta, Painel
class MainLayout extends ConsumerStatefulWidget {
  const MainLayout({super.key});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  @override
  Widget build(BuildContext context) {
    // Redireciona para o login se deslogar
    ref.listen(authStateProvider, (previous, next) {
      if (next.value == null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginView()),
        );
      }
    });

    final userAsync = ref.watch(currentUserProvider);

    if (userAsync.isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF7FAFD),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF1A1A1A))),
      );
    }

    final isAdmin = userAsync.value?.isAdmin ?? false;
    final cartCount = ref.watch(cartTotalItemsProvider);
    final currentIndex = ref.watch(navigationProvider);

    final List<Widget> pages;
    final List<BottomNavigationBarItem> items;

    if (isAdmin) {
      // Administrador: sem carrinho
      pages = [
        const CatalogView(),
        const AccountView(),
        const ManagementView(),
      ];
      items = [
        const BottomNavigationBarItem(
          icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.layoutGrid)),
          label: 'Catálogo',
        ),
        const BottomNavigationBarItem(
          icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.user)),
          label: 'Conta',
        ),
        const BottomNavigationBarItem(
          icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.settings)),
          label: 'Painel',
        ),
      ];
    } else {
      // Cliente: tem carrinho com badge
      pages = [
        CatalogView(onGoToCart: () => ref.read(navigationProvider.notifier).state = 1),
        CartView(
          onGoToCatalog: () => ref.read(navigationProvider.notifier).state = 0,
          onBack: () => ref.read(navigationProvider.notifier).state = 0,
        ),
        const AccountView(),
      ];
      items = [
        const BottomNavigationBarItem(
          icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.layoutGrid)),
          label: 'Catálogo',
        ),
        BottomNavigationBarItem(
          icon: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(LucideIcons.shoppingCart),
                if (cartCount > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        cartCount > 9 ? '9+' : '$cartCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          label: 'Carrinho',
        ),
        const BottomNavigationBarItem(
          icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.user)),
          label: 'Conta',
        ),
      ];
    }

    // Garante que o índice não extrapole a lista (importante se o papel mudar durante a sessão)
    int safeIndex = currentIndex;
    if (safeIndex >= pages.length) {
      safeIndex = 0;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      body: pages[safeIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAFD),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: BottomNavigationBar(
            currentIndex: safeIndex,
            onTap: (index) => ref.read(navigationProvider.notifier).state = index,
            backgroundColor: const Color(0xFFF7FAFD),
            elevation: 0,
            selectedItemColor: const Color(0xFF1A1A1A),
            unselectedItemColor: const Color(0xFF5F6368),
            selectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500),
            type: BottomNavigationBarType.fixed,
            items: items,
          ),
        ),
      ),
    );
  }
}
