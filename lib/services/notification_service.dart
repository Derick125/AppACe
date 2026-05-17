import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Chamada quando o app está em background/terminado e chega uma mensagem FCM.
/// Deve ser top-level (fora de qualquer classe).
@pragma('vm:entry-point')
Future<void> onFcmBackgroundMessage(RemoteMessage message) async {
  debugPrint('FCM [background] ${message.notification?.title}');
}

class NotificationService {
  static final _fcm = FirebaseMessaging.instance;

  /// FCM push nativo suporta apenas Android, iOS e macOS.
  /// Web requer VAPID key + service worker (não configurado).
  /// Windows/Linux não têm implementação do plugin.
  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);

  /// Configura permissões, apresentação em primeiro plano e inscreve no tópico de promoções.
  static Future<void> initialize() async {
    if (!isSupported) return;

    final settings = await _fcm.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    final authorized =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;

    if (!authorized) return;

    // Exibe notificações mesmo com o app em foreground (iOS/macOS)
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Inscreve automaticamente todos os dispositivos para promoções gerais
    await _fcm.subscribeToTopic('promocoes');
  }

  /// Retorna o token FCM do dispositivo atual (null se plataforma não suportada ou permissão negada).
  static Future<String?> getToken() {
    if (!isSupported) return Future.value(null);
    return _fcm.getToken();
  }

  /// Stream de mensagens recebidas com o app em foreground.
  static Stream<RemoteMessage> get onForegroundMessage =>
      isSupported ? FirebaseMessaging.onMessage : const Stream.empty();

  /// Mensagem que abriu o app a partir de uma notificação (app estava em background).
  static Future<RemoteMessage?> get initialMessage =>
      isSupported ? _fcm.getInitialMessage() : Future.value(null);

  /// Stream disparado quando o usuário toca numa notificação com o app em background.
  static Stream<RemoteMessage> get onNotificationTap =>
      isSupported ? FirebaseMessaging.onMessageOpenedApp : const Stream.empty();
}
