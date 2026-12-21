import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Almacén seguro de secretos (Keystore/Keychain en la app real).
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Implementación en memoria solo para pruebas.
class MemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

/// Hash de PIN y códigos con PBKDF2-HMAC-SHA256 y sal aleatoria.
class SecretHasher {
  const SecretHasher({this.iterations = 60000});

  final int iterations;

  Future<String> newSalt() async {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  Future<String> derive(String secret, String salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(secret)),
      nonce: utf8.encode(salt),
    );
    final bytes = await key.extractBytes();
    return base64Encode(bytes);
  }

  Future<bool> verify(String secret, String salt, String expectedHash) async {
    final actual = utf8.encode(await derive(secret, salt));
    final expected = utf8.encode(expectedHash);
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual[i] ^ expected[i];
    }
    return diff == 0;
  }
}

/// Genera códigos de recuperación legibles: XXXX-XXXX-XXXX.
class RecoveryCode {
  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int length = 12;

  static String generate([Random? random]) {
    final rng = random ?? Random.secure();
    final chars = List<String>.generate(
      length,
      (_) => _alphabet[rng.nextInt(_alphabet.length)],
    );
    return '${chars.sublist(0, 4).join()}-'
        '${chars.sublist(4, 8).join()}-'
        '${chars.sublist(8, 12).join()}';
  }

  static String normalize(String input) {
    final cleaned = input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < cleaned.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write('-');
      buffer.write(cleaned[i]);
    }
    return buffer.toString();
  }
}

/// Utilidad para limpiar bytes sensibles (documental).
Uint8List emptyBytes() => Uint8List(0);
