import 'package:daylog/features/security/data/app_lock_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppLockService', () {
    test('stores salted SHA-256 hash and never plaintext PIN', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AppLockService(prefs);

      expect(service.isEnabled, isFalse);
      expect(service.hasPinConfigured, isFalse);

      await service.setPinAndEnable('2468');

      expect(service.isEnabled, isTrue);
      expect(service.hasPinConfigured, isTrue);

      final salt1 = prefs.getString('daylog_lock_pin_salt');
      final hash1 = prefs.getString('daylog_lock_pin_hash');
      expect(salt1, isNotNull);
      expect(hash1, isNotNull);
      expect(hash1, isNot(contains('2468')));
      expect(salt1, isNot(contains('2468')));
      expect(hash1!.length, 64); // SHA-256 hex digest length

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

    test('disableLock removes stored PIN hash, salt, and biometric flag',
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

      notifier.lockNow();
      expect(notifier.state.shouldShowLockScreen, isTrue);
    });
  });
}
