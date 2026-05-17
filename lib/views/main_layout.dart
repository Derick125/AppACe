import 'dart:async';
import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/navigation_controller.dart';
import '../controllers/order_controller.dart';
import '../models/pedido.dart';
import '../providers/shared_prefs_provider.dart';
import '../repositories/firebase_repository.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import 'widgets/status_badge.dart';
import 'cart_view.dart';
import 'catalog_view.dart';
import 'account_view.dart';
import 'account_sections/orders_view.dart';
import 'login_view.dart';
import 'management_view.dart';

/// Layout base da aplicação que contém a navegação principal.
///
/// Mobile (< 600px):  BottomNavigationBar
/// Tablet/Desktop:    NavigationRail lateral
class MainLayout extends ConsumerStatefulWidget {
  const MainLayout({super.key});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

const _orderStatusCacheKey = 'order_status_cache';

class _MainLayoutState extends ConsumerState<MainLayout> {
  StreamSubscription<RemoteMessage>? _fcmForegroundSub;
  StreamSubscription<RemoteMessage>? _fcmTapSub;

  @override
  void initState() {
    super.initState();
    if (NotificationService.isSupported) _initFcm();
  }

  Future<void> _initFcm() async {
    await NotificationService.initialize();
    final token = await NotificationService.getToken();
    if (token != null && mounted) {
      final uid = ref.read(authStateProvider).value?.uid;
      if (uid != null) {
        ref.read(firebaseRepositoryProvider).salvarTokenFcm(uid, token).ignore();
      }
    }

    // Mensagem que abriu o app a partir de notificação (app estava encerrado)
    final initial = await NotificationService.initialMessage;
    if (initial != null && mounted) _handleNotificationTap(initial);

    // Mensagem recebida com o app em foreground → SnackBar
    _fcmForegroundSub = NotificationService.onForegroundMessage.listen((msg) {
      if (!mounted) return;
      _showFcmSnackBar(msg);
    });

    // Toque em notificação com app em background → navega
    _fcmTapSub = NotificationService.onNotificationTap.listen((msg) {
      if (!mounted) return;
      _handleNotificationTap(msg);
    });
  }

  void _showFcmSnackBar(RemoteMessage message) {
    final title = message.notification?.title ?? 'William Modas';
    final body = message.notification?.body ?? '';
    final isOrderUpdate = message.data['type'] == 'order_status';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.black,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            if (body.isNotEmpty)
              Text(
                body,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: Colors.white70,
                ),
              ),
          ],
        ),
        action: isOrderUpdate
            ? SnackBarAction(
                label: 'Ver pedidos',
                textColor: Colors.white,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OrdersView()),
                ),
              )
            : null,
      ),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    if (message.data['type'] == 'order_status') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const OrdersView()),
      );
    }
  }

  @override
  void dispose() {
    _fcmForegroundSub?.cancel();
    _fcmTapSub?.cancel();
    super.dispose();
  }

  void _showOrderStatusNotification(BuildContext context, Pedido pedido) {
    final color = StatusInfo.colorOf(pedido.status);
    final icon  = StatusInfo.iconOf(pedido.status);
    final label = StatusInfo.labelOf(pedido.status);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, size: 36, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              'Status do pedido atualizado!',
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Pedido #${pedido.id.substring(0, 5).toUpperCase()} agora está como:',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: AppTextStyles.titleMedium.copyWith(color: color),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.grey),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text('Fechar', style: AppTextStyles.bodySmall.copyWith(color: Colors.black54)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ref.read(navigationProvider.notifier).state = 2;
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersView()));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    'Ver pedidos',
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

  @override
  Widget build(BuildContext context) {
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
        body: Center(child: CircularProgressIndicator(color: AppColors.black)),
      );
    }

    final isAdmin = userAsync.value?.isAdmin ?? false;

    if (!isAdmin) {
      ref.listen<AsyncValue<List<Pedido>>>(userPedidosProvider, (_, next) {
        next.whenData((pedidos) {
          if (!mounted) return;
          final prefs = ref.read(sharedPreferencesProvider);
          final raw = prefs.getString(_orderStatusCacheKey);
          final Map<String, String> cache = raw != null
              ? Map<String, String>.from(jsonDecode(raw) as Map)
              : {};

          final changed = pedidos
              .where((p) => cache.containsKey(p.id) && cache[p.id] != p.status)
              .toList();

          final updated = {for (final p in pedidos) p.id: p.status};
          prefs.setString(_orderStatusCacheKey, jsonEncode(updated));

          if (changed.isNotEmpty && mounted) {
            _showOrderStatusNotification(context, changed.first);
          }
        });
      });
    }

    final cartCount    = ref.watch(cartTotalItemsProvider);
    final currentIndex = ref.watch(navigationProvider);

    final List<Widget> pages;
    final List<_NavItem> navItems;

    if (isAdmin) {
      pages = [
        const CatalogView(),
        const AccountView(),
        const ManagementView(),
      ];
      navItems = const [
        _NavItem(icon: LucideIcons.layoutGrid, label: 'Catálogo'),
        _NavItem(icon: LucideIcons.user,        label: 'Conta'),
        _NavItem(icon: LucideIcons.settings,    label: 'Painel'),
      ];
    } else {
      pages = [
        CatalogView(onGoToCart: () => ref.read(navigationProvider.notifier).state = 1),
        CartView(
          onGoToCatalog: () => ref.read(navigationProvider.notifier).state = 0,
          onBack:        () => ref.read(navigationProvider.notifier).state = 0,
        ),
        const AccountView(),
      ];
      navItems = const [
        _NavItem(icon: LucideIcons.layoutGrid,  label: 'Catálogo'),
        _NavItem(icon: LucideIcons.shoppingCart, label: 'Carrinho', isCart: true),
        _NavItem(icon: LucideIcons.user,         label: 'Conta'),
      ];
    }

    int safeIndex = currentIndex.clamp(0, pages.length - 1);

    final isWide = context.isWide;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: safeIndex,
              onDestinationSelected: (i) => ref.read(navigationProvider.notifier).state = i,
              backgroundColor: AppColors.surface,
              selectedIconTheme: const IconThemeData(color: AppColors.black),
              unselectedIconTheme: IconThemeData(color: AppColors.textSecondary),
              selectedLabelTextStyle: AppTextStyles.labelLarge.copyWith(color: AppColors.black),
              unselectedLabelTextStyle: AppTextStyles.labelLarge.copyWith(color: AppColors.textSecondary),
              labelType: NavigationRailLabelType.all,
              leading: const SizedBox(height: 16),
              destinations: navItems.map((item) => NavigationRailDestination(
                icon: _buildNavIcon(item, selected: false, cartCount: cartCount),
                selectedIcon: _buildNavIcon(item, selected: true, cartCount: cartCount),
                label: Text(item.label),
              )).toList(),
            ),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
            Expanded(child: pages[safeIndex]),
          ],
        ),
      );
    }

    // Mobile: BottomNavigationBar
    return Scaffold(
      body: pages[safeIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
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
            onTap: (i) => ref.read(navigationProvider.notifier).state = i,
            backgroundColor: AppColors.surface,
            elevation: 0,
            selectedItemColor: AppColors.black,
            unselectedItemColor: AppColors.textSecondary,
            selectedLabelStyle: AppTextStyles.labelLarge,
            unselectedLabelStyle: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w500),
            type: BottomNavigationBarType.fixed,
            items: navItems.map((item) => BottomNavigationBarItem(
              icon: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: _buildNavIcon(item, selected: false, cartCount: cartCount),
              ),
              activeIcon: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: _buildNavIcon(item, selected: true, cartCount: cartCount),
              ),
              label: item.label,
            )).toList(),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final bool isCart;
  const _NavItem({required this.icon, required this.label, this.isCart = false});
}

Widget _buildNavIcon(_NavItem item, {required bool selected, required int cartCount}) {
  final color = selected ? AppColors.black : AppColors.textSecondary;
  final icon = Icon(item.icon, color: color);
  if (!item.isCart) return icon;
  return Badge(
    isLabelVisible: cartCount > 0,
    backgroundColor: AppColors.black,
    label: Text(
      cartCount > 9 ? '9+' : '$cartCount',
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 9,
        fontWeight: FontWeight.w900,
        color: Colors.white,
      ),
    ),
    child: icon,
  );
}
