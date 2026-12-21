import '../../core/security.dart';

/// PIN de administración y código de recuperación (RF-01, RF-02).
///
/// Los secretos se guardan como hash PBKDF2 con sal en el almacén seguro
/// del sistema; nunca en claro ni en logs.
class SecurityRepository {
  SecurityRepository(this._store, {this.hasher = const SecretHasher()});

  final SecureKeyValueStore _store;
  final SecretHasher hasher;

  static const String _pinHashKey = 'admin_pin_hash';
  static const String _pinSaltKey = 'admin_pin_salt';
  static const String _recoveryHashKey = 'admin_recovery_hash';
  static const String _recoverySaltKey = 'admin_recovery_salt';

  static bool isValidPin(String pin) =>
      RegExp(r'^\d{4,6}$').hasMatch(pin);

  Future<bool> isConfigured() async {
    final hash = await _store.read(_pinHashKey);
    final salt = await _store.read(_pinSaltKey);
    return hash != null && salt != null;
  }

  /// Primera configuración. Devuelve el código de recuperación (se muestra una vez).
  Future<String> configurePin(String pin) async {
    if (!isValidPin(pin)) {
      throw ArgumentError('El PIN debe tener entre 4 y 6 dígitos');
    }
    final pinSalt = await hasher.newSalt();
    final pinHash = await hasher.derive(pin, pinSalt);
    final code = RecoveryCode.generate();
    final codeSalt = await hasher.newSalt();
    final codeHash = await hasher.derive(code, codeSalt);
    await _store.write(_pinHashKey, pinHash);
    await _store.write(_pinSaltKey, pinSalt);
    await _store.write(_recoveryHashKey, codeHash);
    await _store.write(_recoverySaltKey, codeSalt);
    return code;
  }

  Future<bool> verifyPin(String pin) async {
    final hash = await _store.read(_pinHashKey);
    final salt = await _store.read(_pinSaltKey);
    if (hash == null || salt == null) return false;
    return hasher.verify(pin, salt, hash);
  }

  Future<bool> verifyRecoveryCode(String code) async {
    final hash = await _store.read(_recoveryHashKey);
    final salt = await _store.read(_recoverySaltKey);
    if (hash == null || salt == null) return false;
    final normalized = RecoveryCode.normalize(code);
    return hasher.verify(normalized, salt, hash);
  }

  /// Cambia el PIN conociendo el actual. El código de recuperación se mantiene.
  Future<bool> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    if (!await verifyPin(currentPin)) return false;
    if (!isValidPin(newPin)) {
      throw ArgumentError('El PIN debe tener entre 4 y 6 dígitos');
    }
    final salt = await hasher.newSalt();
    final hash = await hasher.derive(newPin, salt);
    await _store.write(_pinHashKey, hash);
    await _store.write(_pinSaltKey, salt);
    return true;
  }

  /// Recuperación con código. Devuelve un código nuevo (el anterior queda inválido).
  Future<String?> recover({
    required String recoveryCode,
    required String newPin,
  }) async {
    if (!await verifyRecoveryCode(recoveryCode)) return null;
    if (!isValidPin(newPin)) {
      throw ArgumentError('El PIN debe tener entre 4 y 6 dígitos');
    }
    final pinSalt = await hasher.newSalt();
    final pinHash = await hasher.derive(newPin, pinSalt);
    final newCode = RecoveryCode.generate();
    final codeSalt = await hasher.newSalt();
    final codeHash = await hasher.derive(newCode, codeSalt);
    await _store.write(_pinHashKey, pinHash);
    await _store.write(_pinSaltKey, pinSalt);
    await _store.write(_recoveryHashKey, codeHash);
    await _store.write(_recoverySaltKey, codeSalt);
    return newCode;
  }

  /// Regenera el código de recuperación (administración autenticada).
  Future<String> regenerateRecoveryCode() async {
    final code = RecoveryCode.generate();
    final salt = await hasher.newSalt();
    final hash = await hasher.derive(code, salt);
    await _store.write(_recoveryHashKey, hash);
    await _store.write(_recoverySaltKey, salt);
    return code;
  }
}
