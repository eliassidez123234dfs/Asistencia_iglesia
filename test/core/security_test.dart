import 'package:app_iglesia/core/security.dart';
import 'package:app_iglesia/data/repositories/security_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PIN correcto e incorrecto', () async {
    final repo = SecurityRepository(
      MemorySecureStore(),
      hasher: const SecretHasher(iterations: 1000),
    );
    expect(await repo.isConfigured(), isFalse);
    await repo.configurePin('1234');
    expect(await repo.isConfigured(), isTrue);
    expect(await repo.verifyPin('1234'), isTrue);
    expect(await repo.verifyPin('4321'), isFalse);
  });

  test('código de recuperación permite fijar PIN nuevo', () async {
    final repo = SecurityRepository(
      MemorySecureStore(),
      hasher: const SecretHasher(iterations: 1000),
    );
    final code = await repo.configurePin('1234');
    expect(await repo.verifyRecoveryCode(code), isTrue);

    final newCode = await repo.recover(recoveryCode: code, newPin: '987654');
    expect(newCode, isNotNull);
    expect(await repo.verifyPin('987654'), isTrue);
    expect(await repo.verifyPin('1234'), isFalse);
    // El código anterior ya no sirve.
    expect(await repo.verifyRecoveryCode(code), isFalse);
    expect(await repo.verifyRecoveryCode(newCode!), isTrue);
  });

  test('changePin exige el PIN actual', () async {
    final repo = SecurityRepository(
      MemorySecureStore(),
      hasher: const SecretHasher(iterations: 1000),
    );
    await repo.configurePin('1234');
    expect(
      await repo.changePin(currentPin: '0000', newPin: '5678'),
      isFalse,
    );
    expect(await repo.verifyPin('1234'), isTrue);
    expect(
      await repo.changePin(currentPin: '1234', newPin: '5678'),
      isTrue,
    );
    expect(await repo.verifyPin('5678'), isTrue);
  });

  test('normaliza el código de recuperación', () {
    expect(RecoveryCode.normalize('abcd efgh ijkl'), 'ABCD-EFGH-IJKL');
    expect(RecoveryCode.normalize('abcd-efgh-ijkl'), 'ABCD-EFGH-IJKL');
  });
}
