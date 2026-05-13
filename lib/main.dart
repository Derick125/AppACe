import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'views/splash_view.dart';

/// Ponto de entrada principal da aplicação "William Modas".
void main() async {
  // Garante que os bindings do Flutter estejam inicializados antes de chamar código nativo (como o Firebase).
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializa o Firebase com as configurações específicas da plataforma atual (Android, iOS, Web, Windows, etc).
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Inicia o app encapsulado no ProviderScope, obrigatório para o gerenciamento de estado do Riverpod.
  runApp(const ProviderScope(child: MyApp()));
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
          seedColor: const Color(0xFF1A1A1A), // Preto padrão como base da paleta.
          primary: const Color(0xFF1A1A1A),   // Cor primária para botões e componentes de destaque.
          surface: const Color(0xFFF7FAFD),   // Cor de fundo do Scaffold (Gelo/Cinza super claro).
        ),
        useMaterial3: true,
      ),
      // Define a tela inicial que será carregada.
      home: const SplashView(),
    );
  }
}
