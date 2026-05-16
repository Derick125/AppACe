import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../controllers/auth_controller.dart';
import '../utils/app_theme.dart';
import 'main_layout.dart';
import 'login_view.dart';

class SplashView extends ConsumerStatefulWidget {
  const SplashView({super.key});

  @override
  ConsumerState<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends ConsumerState<SplashView> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Aguarda um pequeno delay para a animação do splash ser visível
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;

    // Escuta o estado de autenticação. 
    // Usamos watch para reagir assim que o Firebase retornar o primeiro estado.
    final authState = ref.read(authStateProvider);

    authState.when(
      data: (user) {
        final nextScreen = user != null ? const MainLayout() : const LoginView();
        _navigateTo(nextScreen);
      },
      loading: () {
        // Se ainda estiver carregando, esperamos o próximo evento do stream.
        ref.read(authStateProvider.future).then((user) {
          _navigateTo(user != null ? const MainLayout() : const LoginView());
        });
      },
      error: (err, stack) => _navigateTo(const LoginView()),
    );
  }

  void _navigateTo(Widget screen) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'WILLIAM',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6.0,
                      color: AppColors.black,
                    ),
                  ),
                  Text(
                    'MODAS',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 32,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 10.0,
                      color: AppColors.black,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 60,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.black),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
