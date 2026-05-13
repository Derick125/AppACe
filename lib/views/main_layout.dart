import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import 'catalog_view.dart';
import 'account_view.dart';
import 'account_view.dart';
import 'login_view.dart';
import 'management_view.dart';

/// Layout base da aplicação que contém a [BottomNavigationBar].
/// 
/// Ele controla a navegação raiz entre o Catálogo, Conta e Área Restrita (Admin).
/// Ele também reage dinamicamente ao estado de autenticação para decidir qual
/// tela exibir na aba de Admin.
class MainLayout extends ConsumerStatefulWidget {
  const MainLayout({super.key});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoggedIn = authState.value != null;

    // As abas disponíveis
    final List<Widget> pages = [
      const CatalogView(),
      const AccountView(),
      isLoggedIn ? const ManagementView() : const LoginView(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      body: pages[_currentIndex],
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
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            backgroundColor: const Color(0xFFF7FAFD),
            elevation: 0,
            selectedItemColor: const Color(0xFF1A1A1A),
            unselectedItemColor: const Color(0xFF5F6368),
            selectedLabelStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Icon(LucideIcons.layoutGrid),
                ),
                label: 'Catalog',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Icon(LucideIcons.user),
                ),
                label: 'Account',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Icon(LucideIcons.settings),
                ),
                label: 'Admin',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
