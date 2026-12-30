@Timeout(Duration(minutes: 2))
library;

import 'package:daylog/features/security/data/app_lock_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppLockService', () {
    test('matches RFC 6070 / RFC 7914 PBKDF2-HMAC-SHA256 test vectors', () {
      // Standard RFC 7914 / NIST PBKDF2-HMAC-SHA256 test vectors (dkLen = 32):
      // c = 1, password = "password", salt = "salt"
      expect(
        AppLockService.hashPin('password', 'salt', iterations: 1),
        'pbkdf2_sha256\$1\$120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      // c = 2, password = "password", salt = "salt"
      expect(
        AppLockService.hashPin('password', 'salt', iterations: 2),
        'pbkdf2_sha256\$2\$ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
    });

    test('stores PBKDF2-HMAC-SHA256 verifier (100k iters) and never plaintext',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs);

      expect(service.isEnabled, isFalse);
      expect(service.hasPinConfigured, isFalse);

      await service.setPinAndEnable('2468');

      expect(service.isEnabled, isTrue);
      expect(service.hasPinConfigured, isTrue);
      expect(service.usesPbkdf2, isTrue);

      final salt1 = prefs.getString('daylog_lock_pin_salt');
      final hash1 = prefs.getString('daylog_lock_pin_hash');
      expect(salt1, isNotNull);
      expect(hash1, isNotNull);
      expect(hash1, isNot(contains('2468')));
      expect(salt1, isNot(contains('2468')));
      expect(hash1, startsWith('pbkdf2_sha256\$100000\$'));
      expect(hash1!.split('\$').last.length, 64); // 32-byte key hex length

      // Setting the same PIN again produces a fresh salt and distinct hash
      await service.setPinAndEnable('2468');
      final salt2 = prefs.getString('daylog_lock_pin_salt');
      final hash2 = prefs.getString('daylog_lock_pin_hash');
      expect(salt2, isNot(equals(salt1)));
      expect(hash2, isNot(equals(hash1)));
    });

    test('verifies matching PIN and rejects wrong PIN', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs);

      await service.setPinAndEnable('1357');

      expect(service.verifyPin('1357'), isTrue);
      expect(service.verifyPin('0000'), isFalse);
      expect(service.verifyPin('1358'), isFalse);
      expect(service.verifyPin(''), isFalse);
    });

    test('transparently migrates legacy salted SHA-256 PIN to PBKDF2 on unlock',
        () async {
      const legacySalt = 'legacy-salt-16-bytes';
      final legacyHash = AppLockService.legacyHashPin('2580', legacySalt);
      SharedPreferences.setMockInitialValues({
        'daylog_lock_enabled': true,
        'daylog_lock_pin_salt': legacySalt,
        'daylog_lock_pin_hash': legacyHash,
      });
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs);

      expect(service.isEnabled, isTrue);
      expect(service.usesPbkdf2, isFalse);

      // Wrong PIN still fails without upgrading
      expect(service.verifyPin('0000'), isFalse);
      expect(service.usesPbkdf2, isFalse);

      // Correct PIN succeeds and upgrades in-place to PBKDF2-HMAC-SHA256
      expect(service.verifyPin('2580'), isTrue);
      await Future<void>.delayed(Duration.zero);

      expect(service.usesPbkdf2, isTrue);
      expect(
        prefs.getString('daylog_lock_pin_hash'),
        startsWith('pbkdf2_sha256\$100000\$'),
      );
      expect(prefs.getString('daylog_lock_pin_salt'), isNot(legacySalt));
      expect(service.verifyPin('2580'), isTrue);
    });

    test('enforces escalating cooldown after 5 consecutive wrong PIN attempts',
        () async {
      var now = DateTime(2026, 12, 29, 20, 0, 0);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs, null, () => now);

      await service.setPinAndEnable('7391');

      for (var i = 0; i < 4; i++) {
        expect(service.verifyPin('0000'), isFalse);
        await Future<void>.delayed(Duration.zero);
        expect(service.remainingLockoutSeconds(), 0);
      }

      // 5th failed attempt triggers 30-second cooldown
      expect(service.verifyPin('0000'), isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(service.isLockedOut, isTrue);
      expect(service.remainingLockoutSeconds(), 30);

      // Even the right PIN is blocked during active cooldown
      expect(service.verifyPin('7391'), isFalse);

      // After cooldown expires, right PIN succeeds and resets attempts
      now = now.add(const Duration(seconds: 31));
      expect(service.isLockedOut, isFalse);
      expect(service.verifyPin('7391'), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(service.failedAttempts, 0);
    });

    test('disableLock removes stored PIN hash, salt, attempts, and biometric',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs);

      await service.setPinAndEnable('9876');
      await service.setBiometricEnabled(true);
      expect(service.isBiometricEnabled, isTrue);

      await service.disableLock();

      expect(service.isEnabled, isFalse);
      expect(service.hasPinConfigured, isFalse);
      expect(service.isBiometricEnabled, isFalse);
      expect(prefs.getString('daylog_lock_pin_hash'), isNull);
      expect(prefs.getString('daylog_lock_pin_salt'), isNull);
      expect(service.verifyPin('9876'), isFalse);
    });
  });

  group('AppLockNotifier', () {
    test(
        'starts locked when enabled, unlocks on right PIN, and relocks on background',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs);
      await service.setPinAndEnable('4321');

      final notifier = AppLockNotifier(service);
      expect(notifier.state.isEnabled, isTrue);
      expect(notifier.state.isUnlocked, isFalse);
      expect(notifier.state.shouldShowLockScreen, isTrue);

      // Wrong PIN keeps app locked
      expect(notifier.unlockWithPin('1111'), isFalse);
      expect(notifier.state.isUnlocked, isFalse);
      expect(notifier.state.shouldShowLockScreen, isTrue);

      // Correct PIN unlocks app
      expect(notifier.unlockWithPin('4321'), isTrue);
      expect(notifier.state.isUnlocked, isTrue);
      expect(notifier.state.shouldShowLockScreen, isFalse);

      // Moving to background re-locks automatically
      notifier.onAppBackgrounded();
      expect(notifier.state.isUnlocked, isFalse);
      expect(notifier.state.shouldShowLockScreen, isTrue);

      // Disabling lock clears state and leaves app unlocked
      await notifier.disableLock();
      expect(notifier.state.isEnabled, isFalse);
      expect(notifier.state.isUnlocked, isTrue);
      expect(notifier.state.shouldShowLockScreen, isFalse);
    });

    test('starts unlocked when lock is not enabled', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final notifier = AppLockNotifier(AppLockService(prefs));

      expect(notifier.state.isEnabled, isFalse);
      expect(notifier.state.isUnlocked, isTrue);
      expect(notifier.state.shouldShowLockScreen, isFalse);

      await notifier.enableWithPin('5555');
      expect(notifier.state.isEnabled, isTrue);
      expect(notifier.state.isUnlocked, isTrue);
      expect(notifier.state.pinLength, 4);

      notifier.lockNow();
      expect(notifier.state.shouldShowLockScreen, isTrue);
    });

    test('supports 6-digit PINs and switching between 4-digit and 6-digit PINs',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs);
      final notifier = AppLockNotifier(service);

      await notifier.enableWithPin('194827');
      expect(service.configuredPinLength, 6);
      expect(notifier.state.pinLength, 6);
      expect(service.verifyPin('194827'), isTrue);
      expect(service.verifyPin('1948'), isFalse);

      // Re-creating service/notifier preserves 6-digit length across restarts
      final restartedNotifier = AppLockNotifier(AppLockService(prefs));
      expect(restartedNotifier.state.pinLength, 6);
      expect(restartedNotifier.unlockWithPin('194827'), isTrue);

      // Switching back to 4-digit PIN updates length cleanly
      await restartedNotifier.changePin('8024');
      expect(restartedNotifier.state.pinLength, 4);
      expect(service.configuredPinLength, 4);
      expect(service.verifyPin('8024'), isTrue);
      expect(service.verifyPin('194827'), isFalse);
    });

    test('rejects invalid PIN lengths and non-numeric inputs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs);

      for (final invalid in ['', '123', '12345', '1234567', 'abcd', '12 4']) {
        expect(AppLockService.isValidPin(invalid), isFalse);
        await expectLater(
          service.setPinAndEnable(invalid),
          throwsArgumentError,
        );
      }
      expect(service.isEnabled, isFalse);
    });

    test('fails closed on corrupted or tampered stored hashes', () async {
      final tamperedHashes = <String>[
        '',
        'not-a-valid-hash',
        'pbkdf2_sha256\$100000\$tooshort',
        'pbkdf2_sha256\$abc\$${'a' * 64}',
        'pbkdf2_sha256\$10\$${'a' * 64}',
        'pbkdf2_sha256\$999\$${'a' * 64}',
        'pbkdf2_sha256\$${AppLockService.pbkdf2MaxIterations + 1}\$${'a' * 64}',
        'pbkdf2_sha256\$999999999\$${'a' * 64}',
        'pbkdf2_sha256\$100000\$${'z' * 64}',
        'pbkdf2_sha256\$100000\$${'a' * 64}\$extra',
      ];

      for (final badHash in tamperedHashes) {
        SharedPreferences.setMockInitialValues({
          'daylog_lock_enabled': true,
          'daylog_lock_pin_salt': 'valid-salt-value',
          'daylog_lock_pin_hash': badHash,
        });
        final prefs = await SharedPreferences.getInstance();
        final service = AppLockService(prefs);
        final sw = Stopwatch()..start();
        expect(service.verifyPin('1234'), isFalse, reason: 'Hash: $badHash');
        sw.stop();
        // Rejecting out-of-range iterations must fail closed immediately (no DoS).
        expect(sw.elapsedMilliseconds, lessThan(2000),
            reason: 'Slow fail on: $badHash');
      }
    });

    test('enforces PBKDF2 iteration lower/upper boundary behavior accurately',
        () async {
      const salt = 'boundary-salt-16b';

      // Exactly pbkdf2MinIterations (1,000) is accepted and upgraded in-place.
      final minHash = AppLockService.hashPin(
        '4242',
        salt,
        iterations: AppLockService.pbkdf2MinIterations,
      );
      SharedPreferences.setMockInitialValues({
        'daylog_lock_enabled': true,
        'daylog_lock_pin_salt': salt,
        'daylog_lock_pin_hash': minHash,
      });
      final prefsMin = await SharedPreferences.getInstance();
      final serviceMin = AppLockService(prefsMin);
      expect(serviceMin.verifyPin('4242'), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(
        prefsMin.getString('daylog_lock_pin_hash'),
        startsWith('pbkdf2_sha256\$${AppLockService.pbkdf2Iterations}\$'),
      );

      // pbkdf2MinIterations - 1 (999) is strictly rejected even with matching digest.
      final belowMinHash = AppLockService.hashPin(
        '4242',
        salt,
        iterations: AppLockService.pbkdf2MinIterations - 1,
      );
      SharedPreferences.setMockInitialValues({
        'daylog_lock_enabled': true,
        'daylog_lock_pin_salt': salt,
        'daylog_lock_pin_hash': belowMinHash,
      });
      final prefsBelow = await SharedPreferences.getInstance();
      expect(AppLockService(prefsBelow).verifyPin('4242'), isFalse);

      // pbkdf2MaxIterations + 1 is strictly rejected immediately without running PBKDF2.
      final aboveMaxHash =
          'pbkdf2_sha256\$${AppLockService.pbkdf2MaxIterations + 1}\$${'b' * 64}';
      SharedPreferences.setMockInitialValues({
        'daylog_lock_enabled': true,
        'daylog_lock_pin_salt': salt,
        'daylog_lock_pin_hash': aboveMaxHash,
      });
      final prefsAbove = await SharedPreferences.getInstance();
      final sw = Stopwatch()..start();
      expect(AppLockService(prefsAbove).verifyPin('4242'), isFalse);
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(500));
    });

    test('persists active lockout cooldown across full service restart',
        () async {
      var now = DateTime(2026, 12, 30, 12, 0, 0);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service1 = AppLockService(prefs, null, () => now);
      await service1.setPinAndEnable('654321');

      for (var i = 0; i < 5; i++) {
        expect(service1.verifyPin('000000'), isFalse);
        await Future<void>.delayed(Duration.zero);
      }
      expect(service1.isLockedOut, isTrue);

      // Simulate app restart 10 seconds later with fresh service + notifier
      now = now.add(const Duration(seconds: 10));
      final service2 = AppLockService(prefs, null, () => now);
      final notifier2 = AppLockNotifier(service2);
      expect(service2.isLockedOut, isTrue);
      expect(notifier2.remainingLockoutSeconds(), 20);
      expect(notifier2.unlockWithPin('654321'), isFalse);

      // After remaining 20s pass, unlock works again
      now = now.add(const Duration(seconds: 21));
      expect(notifier2.unlockWithPin('654321'), isTrue);
    });
  });
}
