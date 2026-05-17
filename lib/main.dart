import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'providers/shared_prefs_provider.dart';
import 'providers/theme_provider.dart';
import 'services/notification_service.dart';
import 'utils/app_theme.dart';
import 'views/splash_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(onFcmBackgroundMessage);
  // SharedPreferences precisa ser instanciado antes do runApp para ser
  // injetado via ProviderScope.overrides e disponível desde o primeiro build.
  final sharedPrefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(sharedPrefs)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'William Modas',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppThemeData.light(),
      darkTheme: AppThemeData.dark(),
      home: const SplashView(),
    );
  }
}
