import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_riverpod/flutter_riverpod.dart';

final encryptionServiceProvider = Provider<EncryptionService>((ref) {
  return EncryptionService();
});

class EncryptionService {
  // Em produção: flutter run --dart-define=ENCRYPTION_KEY=<exatamente_32_chars>
  static const String _rawKey = String.fromEnvironment(
    'ENCRYPTION_KEY',
    defaultValue: 'WmShop2024SecureKey32CharsHere!!', // 32 chars — AES-256
  );

  late final enc.Encrypter _encrypter;

  EncryptionService() {
    final key = enc.Key.fromUtf8(_rawKey);
    _encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
  }

  /// Criptografa [plainText] e retorna "ivBase64:ciphertextBase64".
  String encrypt(String plainText) {
    final iv = enc.IV.fromSecureRandom(16);
    final encrypted = _encrypter.encrypt(plainText, iv: iv);
    return '${iv.base64}:${encrypted.base64}';
  }

  /// Descriptografa um valor no formato "ivBase64:ciphertextBase64".
  /// Retorna o próprio [cipherText] se o formato for inválido (dado não criptografado).
  String decrypt(String cipherText) {
    final parts = cipherText.split(':');
    if (parts.length != 2) return cipherText;
    try {
      final iv = enc.IV.fromBase64(parts[0]);
      final encrypted = enc.Encrypted.fromBase64(parts[1]);
      return _encrypter.decrypt(encrypted, iv: iv);
    } catch (_) {
      return cipherText;
    }
  }
}
