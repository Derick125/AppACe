import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'providers/shared_prefs_provider.dart';
import 'utils/app_theme.dart';
import 'views/splash_view.dart';

/// Ponto de entrada principal da aplicação "William Modas".
void main() async {
  // Garante que os bindings do Flutter estejam inicializados antes de chamar código nativo (como o Firebase).
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializa o Firebase com as configurações específicas da plataforma atual (Android, iOS, Web, Windows, etc).
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Carrega o armazenamento local de forma assíncrona antes do app iniciar.
  final sharedPrefs = await SharedPreferences.getInstance();

  // Inicia o app encapsulado no ProviderScope, obrigatório para o gerenciamento de estado do Riverpod.
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      ],
      child: const MyApp(),
    ),
  );
}

/// Widget raiz da aplicação responsável pela configuração de roteamento e temas.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'William Modas',
      // Remove a faixa de "DEBUG" do canto superior direito da tela.
      debugShowCheckedModeBanner: false,
      // Configuração global do tema (Cores e Tipografia baseadas na Stitch UI).
      theme: ThemeData(
        fontFamily: 'Inter',
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.black,
          primary: AppColors.black,
          surface: AppColors.background,
        ),
        scaffoldBackgroundColor: AppColors.background,
        textTheme: TextTheme(
          displayLarge:  AppTextStyles.displayLarge,
          displayMedium: AppTextStyles.displayMedium,
          headlineLarge: AppTextStyles.headlineLarge,
          headlineMedium: AppTextStyles.headlineMedium,
          titleLarge:    AppTextStyles.titleLarge,
          titleMedium:   AppTextStyles.titleMedium,
          bodyLarge:     AppTextStyles.bodyLarge,
          bodyMedium:    AppTextStyles.bodyMedium,
          bodySmall:     AppTextStyles.bodySmall,
          labelLarge:    AppTextStyles.labelLarge,
          labelSmall:    AppTextStyles.labelSmall,
        ),
        useMaterial3: true,
      ),
      // Define a tela inicial que será carregada.
      home: const SplashView(),
    );
  }
}
