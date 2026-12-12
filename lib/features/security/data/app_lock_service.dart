import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../settings/data/preferences_repository.dart';

/// Offline PIN & Biometric app-lock persistence and verification service.
///
/// PINs are never stored in plaintext: each PIN is combined with a random
/// 16-byte salt and hashed with SHA-256 before writing to SharedPreferences.
class AppLockService {
  AppLockService(this._prefs, [LocalAuthentication? localAuth])
      : _localAuth = localAuth ?? LocalAuthentication();

  final SharedPreferences _prefs;
  final LocalAuthentication _localAuth;

  static const _kLockEnabled = 'daylog_lock_enabled';
  static const _kPinHash = 'daylog_lock_pin_hash';
  static const _kPinSalt = 'daylog_lock_pin_salt';
  static const _kBiometricEnabled = 'daylog_lock_biometric';

  static const int pinLength = 4;

  bool get isEnabled =>
      (_prefs.getBool(_kLockEnabled) ?? false) && hasPinConfigured;

  bool get hasPinConfigured =>
      (_prefs.getString(_kPinHash)?.isNotEmpty ?? false) &&
      (_prefs.getString(_kPinSalt)?.isNotEmpty ?? false);

  bool get isBiometricEnabled =>
      isEnabled && (_prefs.getBool(_kBiometricEnabled) ?? false);

  static String generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String hashPin(String pin, String salt) {
    final digest = sha256.convert(utf8.encode('$salt:$pin'));
    return digest.toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<void> setPinAndEnable(String pin) async {
    final salt = generateSalt();
    final hash = hashPin(pin, salt);
    await _prefs.setString(_kPinSalt, salt);
    await _prefs.setString(_kPinHash, hash);
    await _prefs.setBool(_kLockEnabled, true);
  }

  bool verifyPin(String pin) {
    final salt = _prefs.getString(_kPinSalt);
    final storedHash = _prefs.getString(_kPinHash);
    if (salt == null || storedHash == null) return false;
    final candidate = hashPin(pin, salt);
    return _constantTimeEquals(candidate, storedHash);
  }

  Future<void> disableLock() async {
    await _prefs.setBool(_kLockEnabled, false);
    await _prefs.setBool(_kBiometricEnabled, false);
    await _prefs.remove(_kPinHash);
    await _prefs.remove(_kPinSalt);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _prefs.setBool(_kBiometricEnabled, enabled);
  }

  Future<bool> isBiometricAvailable() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!supported || !canCheck) return false;
      final available = await _localAuth.getAvailableBiometrics();
      return available.isNotEmpty;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric(String localizedReason) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}

@immutable
class AppLockState {
  const AppLockState({
    required this.isEnabled,
    required this.biometricEnabled,
    required this.isUnlocked,
  });

  final bool isEnabled;
  final bool biometricEnabled;
  final bool isUnlocked;

  bool get shouldShowLockScreen => isEnabled && !isUnlocked;

  AppLockState copyWith({
    bool? isEnabled,
    bool? biometricEnabled,
    bool? isUnlocked,
  }) {
    return AppLockState(
      isEnabled: isEnabled ?? this.isEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      isUnlocked: isUnlocked ?? this.isUnlocked,
    );
  }
}

class AppLockNotifier extends StateNotifier<AppLockState> {
  AppLockNotifier(this._service)
      : super(
          AppLockState(
            isEnabled: _service.isEnabled,
            biometricEnabled: _service.isBiometricEnabled,
            isUnlocked: !_service.isEnabled,
          ),
        );

  final AppLockService _service;
  bool _biometricPromptInProgress = false;

  bool verifyPin(String pin) => _service.verifyPin(pin);

  Future<void> enableWithPin(String pin) async {
    await _service.setPinAndEnable(pin);
    state = state.copyWith(
      isEnabled: true,
      isUnlocked: true,
    );
  }

  Future<void> changePin(String pin) async {
    await _service.setPinAndEnable(pin);
    state = state.copyWith(isEnabled: true, isUnlocked: true);
  }

  Future<void> disableLock() async {
    await _service.disableLock();
    state = const AppLockState(
      isEnabled: false,
      biometricEnabled: false,
      isUnlocked: true,
    );
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _service.setBiometricEnabled(enabled);
    state = state.copyWith(biometricEnabled: enabled && state.isEnabled);
  }

  bool unlockWithPin(String pin) {
    if (_service.verifyPin(pin)) {
      state = state.copyWith(isUnlocked: true);
      return true;
    }
    return false;
  }

  Future<bool> unlockWithBiometrics(String reason) async {
    if (!state.isEnabled ||
        !state.biometricEnabled ||
        _biometricPromptInProgress) {
      return false;
    }
    _biometricPromptInProgress = true;
    try {
      final ok = await _service.authenticateBiometric(reason);
      if (ok) {
        state = state.copyWith(isUnlocked: true);
      }
      return ok;
    } finally {
      _biometricPromptInProgress = false;
    }
  }

  void lockNow() {
    if (state.isEnabled) {
      state = state.copyWith(isUnlocked: false);
    }
  }

  /// Called when the app transitions to the background. Ignores brief pauses
  /// caused by Android's system BiometricPrompt dialog.
  void onAppBackgrounded() {
    if (state.isEnabled && !_biometricPromptInProgress) {
      state = state.copyWith(isUnlocked: false);
    }
  }
}

final appLockServiceProvider = Provider<AppLockService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AppLockService(prefs);
});

final appLockProvider =
    StateNotifierProvider<AppLockNotifier, AppLockState>((ref) {
  return AppLockNotifier(ref.watch(appLockServiceProvider));
});

final biometricAvailableProvider = FutureProvider<bool>((ref) {
  return ref.watch(appLockServiceProvider).isBiometricAvailable();
});
