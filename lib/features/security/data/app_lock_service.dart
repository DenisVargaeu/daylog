import 'dart:async';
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
/// Security scope:
/// - App Lock is a **local UI access barrier** (protects against casual
///   on-device access and masks widgets/tiles when enabled).
/// - It does **not** separately encrypt the local SQLite database file
///   (`daylog.sqlite`), which relies on Android File-Based Encryption (FBE)
///   within the private app sandbox (`allowBackup="false"`).
///
/// PIN storage:
/// - PINs are never stored in plaintext.
/// - New and migrated PINs are derived with RFC 2898 **PBKDF2-HMAC-SHA256**
///   ([pbkdf2Iterations] = 100,000 iterations, 16-byte CSPRNG salt, 32-byte key)
///   and stored in self-describing format `pbkdf2_sha256$<iterations>$<hex>`.
/// - Legacy pre-3.1.3 salted SHA-256 verifiers remain accepted for backward
///   compatibility and are transparently upgraded in-place to PBKDF2-HMAC-SHA256
///   on the first successful unlock.
class AppLockService {
  AppLockService(
    this._prefs, [
    LocalAuthentication? localAuth,
    DateTime Function()? nowProvider,
  ])  : _localAuth = localAuth ?? LocalAuthentication(),
        _now = nowProvider ?? DateTime.now;

  final SharedPreferences _prefs;
  final LocalAuthentication _localAuth;
  final DateTime Function() _now;

  static const _kLockEnabled = 'daylog_lock_enabled';
  static const _kPinHash = 'daylog_lock_pin_hash';
  static const _kPinSalt = 'daylog_lock_pin_salt';
  static const _kPinLength = 'daylog_lock_pin_length';
  static const _kBiometricEnabled = 'daylog_lock_biometric';
  static const _kFailedAttempts = 'daylog_lock_failed_attempts';
  static const _kLockoutUntilMs = 'daylog_lock_lockout_until_ms';

  /// Default PIN length (retained for backward compatibility with existing
  /// 4-digit PINs).
  static const int pinLength = 4;

  /// Supported numeric PIN lengths (4 digits = 10,000 combos, 6 digits = 1,000,000 combos).
  static const List<int> supportedPinLengths = [4, 6];
  static final RegExp _digitsOnlyPattern = RegExp(r'^\d+$');
  static final RegExp _hexOnlyPattern = RegExp(r'^[0-9a-fA-F]+$');
  static const String pbkdf2SchemePrefix = 'pbkdf2_sha256';
  static const int pbkdf2MinIterations = 1000;
  static const int pbkdf2Iterations = 100000;
  static const int pbkdf2MaxIterations = 1000000;
  static const int pbkdf2KeyLengthBytes = 32;
  static const int maxFailedAttemptsBeforeCooldown = 5;

  /// Returns `true` when [pin] has a supported length (4 or 6) and digits only.
  static bool isValidPin(String pin) =>
      supportedPinLengths.contains(pin.length) &&
      _digitsOnlyPattern.hasMatch(pin);

  bool get isEnabled =>
      (_prefs.getBool(_kLockEnabled) ?? false) && hasPinConfigured;

  bool get hasPinConfigured =>
      (_prefs.getString(_kPinHash)?.isNotEmpty ?? false) &&
      (_prefs.getString(_kPinSalt)?.isNotEmpty ?? false);

  /// Configured PIN length (`4` or `6`). Defaults to `4` for legacy installs.
  int get configuredPinLength {
    final stored = _prefs.getInt(_kPinLength);
    if (stored != null && supportedPinLengths.contains(stored)) {
      return stored;
    }
    return pinLength;
  }

  bool get isBiometricEnabled =>
      isEnabled && (_prefs.getBool(_kBiometricEnabled) ?? false);

  /// Returns `true` when the stored verifier already uses PBKDF2-HMAC-SHA256.
  bool get usesPbkdf2 =>
      (_prefs.getString(_kPinHash) ?? '').startsWith('$pbkdf2SchemePrefix\$');

  int get failedAttempts => _prefs.getInt(_kFailedAttempts) ?? 0;

  /// Remaining cooldown seconds after repeated wrong PIN attempts (`0` if ready).
  int remainingLockoutSeconds() {
    final untilMs = _prefs.getInt(_kLockoutUntilMs);
    if (untilMs == null) return 0;
    final diffMs = untilMs - _now().millisecondsSinceEpoch;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000).ceil();
  }

  bool get isLockedOut => remainingLockoutSeconds() > 0;

  static String generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Derives a self-describing PBKDF2-HMAC-SHA256 verifier string
  /// (`pbkdf2_sha256$<iterations>$<64-char-hex>`).
  static String hashPin(
    String pin,
    String salt, {
    int iterations = pbkdf2Iterations,
  }) {
    final derived = _pbkdf2HmacSha256(
      password: utf8.encode(pin),
      salt: utf8.encode(salt),
      iterations: iterations,
      keyLength: pbkdf2KeyLengthBytes,
    );
    return '$pbkdf2SchemePrefix\$$iterations\$${_bytesToHex(derived)}';
  }

  /// Legacy pre-3.1.3 single-pass salted SHA-256 format, retained strictly for
  /// transparent one-time upgrade of existing user PINs on first unlock.
  @visibleForTesting
  static String legacyHashPin(String pin, String salt) {
    final digest = sha256.convert(utf8.encode('$salt:$pin'));
    return digest.toString();
  }

  /// Pure-Dart RFC 2898 PBKDF2-HMAC-SHA256 implementation using `package:crypto`.
  static Uint8List _pbkdf2HmacSha256({
    required List<int> password,
    required List<int> salt,
    required int iterations,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, password);
    const hashLen = 32;
    final blockCount = (keyLength + hashLen - 1) ~/ hashLen;
    final output = Uint8List(blockCount * hashLen);
    final saltWithIndex = Uint8List(salt.length + 4)..setAll(0, salt);

    for (var block = 1; block <= blockCount; block++) {
      saltWithIndex[salt.length] = (block >> 24) & 0xff;
      saltWithIndex[salt.length + 1] = (block >> 16) & 0xff;
      saltWithIndex[salt.length + 2] = (block >> 8) & 0xff;
      saltWithIndex[salt.length + 3] = block & 0xff;

      var u = hmac.convert(saltWithIndex).bytes;
      final t = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < hashLen; j++) {
          t[j] ^= u[j];
        }
      }

      output.setRange((block - 1) * hashLen, block * hashLen, t);
    }

    return Uint8List.sublistView(output, 0, keyLength);
  }

  static String _bytesToHex(List<int> bytes) {
    const hexChars = '0123456789abcdef';
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(hexChars[(b >> 4) & 0x0f]);
      buffer.write(hexChars[b & 0x0f]);
    }
    return buffer.toString();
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
    if (!isValidPin(pin)) {
      throw ArgumentError(
        'PIN must be one of $supportedPinLengths numeric digits.',
      );
    }
    final salt = generateSalt();
    final hash = hashPin(pin, salt);
    await _prefs.setString(_kPinSalt, salt);
    await _prefs.setString(_kPinHash, hash);
    await _prefs.setInt(_kPinLength, pin.length);
    await _prefs.setBool(_kLockEnabled, true);
    await _resetFailedAttempts();
  }

  bool verifyPin(String pin) {
    if (isLockedOut) return false;
    final salt = _prefs.getString(_kPinSalt);
    final storedHash = _prefs.getString(_kPinHash);
    if (salt == null || storedHash == null) return false;

    final matched = _verifyAgainstStored(pin, salt, storedHash);
    if (matched) {
      unawaited(_resetFailedAttempts());
      // Transparently upgrade legacy SHA-256 or lower-iteration hashes in-place.
      if (!_isCurrentPbkdf2Format(storedHash)) {
        unawaited(_upgradePinVerifier(pin));
      }
      return true;
    }

    unawaited(_recordFailedAttempt());
    return false;
  }

  static bool _isCurrentPbkdf2Format(String storedHash) {
    final parts = storedHash.split('\$');
    if (parts.length != 3 || parts[0] != pbkdf2SchemePrefix) return false;
    final iters = int.tryParse(parts[1]);
    return iters != null &&
        iters >= pbkdf2Iterations &&
        iters <= pbkdf2MaxIterations;
  }

  static bool _verifyAgainstStored(String pin, String salt, String storedHash) {
    if (pin.isEmpty || salt.isEmpty || storedHash.isEmpty) return false;
    if (storedHash.startsWith('$pbkdf2SchemePrefix\$')) {
      final parts = storedHash.split('\$');
      if (parts.length != 3) return false;
      final iterations = int.tryParse(parts[1]);
      final hexDigest = parts[2];
      if (iterations == null ||
          iterations < pbkdf2MinIterations ||
          iterations > pbkdf2MaxIterations) {
        return false;
      }
      if (hexDigest.length != pbkdf2KeyLengthBytes * 2 ||
          !_hexOnlyPattern.hasMatch(hexDigest)) {
        return false;
      }
      final candidate = hashPin(pin, salt, iterations: iterations);
      return _constantTimeEquals(candidate, storedHash);
    }
    // Legacy v1 single-pass salted SHA-256 fallback (64-char hex digest).
    if (storedHash.length != 64 || !_hexOnlyPattern.hasMatch(storedHash)) {
      return false;
    }
    final legacyCandidate = legacyHashPin(pin, salt);
    return _constantTimeEquals(legacyCandidate, storedHash);
  }

  Future<void> _upgradePinVerifier(String pin) async {
    final newSalt = generateSalt();
    final newHash = hashPin(pin, newSalt);
    await _prefs.setString(_kPinSalt, newSalt);
    await _prefs.setString(_kPinHash, newHash);
  }

  Future<void> _recordFailedAttempt() async {
    final nextCount = failedAttempts + 1;
    await _prefs.setInt(_kFailedAttempts, nextCount);
    final cooldownSec = _cooldownSecondsForAttempts(nextCount);
    if (cooldownSec > 0) {
      final untilMs = _now().millisecondsSinceEpoch + cooldownSec * 1000;
      await _prefs.setInt(_kLockoutUntilMs, untilMs);
    }
  }

  static int _cooldownSecondsForAttempts(int attempts) {
    if (attempts < maxFailedAttemptsBeforeCooldown) return 0;
    if (attempts < 8) return 30;
    if (attempts < 10) return 60;
    return 300;
  }

  Future<void> _resetFailedAttempts() async {
    await _prefs.remove(_kFailedAttempts);
    await _prefs.remove(_kLockoutUntilMs);
  }

  Future<void> disableLock() async {
    await _prefs.setBool(_kLockEnabled, false);
    await _prefs.setBool(_kBiometricEnabled, false);
    await _prefs.remove(_kPinHash);
    await _prefs.remove(_kPinSalt);
    await _prefs.remove(_kPinLength);
    await _resetFailedAttempts();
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
      final ok = await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (ok) {
        await _resetFailedAttempts();
      }
      return ok;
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
    this.pinLength = AppLockService.pinLength,
  });

  final bool isEnabled;
  final bool biometricEnabled;
  final bool isUnlocked;
  final int pinLength;

  bool get shouldShowLockScreen => isEnabled && !isUnlocked;

  AppLockState copyWith({
    bool? isEnabled,
    bool? biometricEnabled,
    bool? isUnlocked,
    int? pinLength,
  }) {
    return AppLockState(
      isEnabled: isEnabled ?? this.isEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      pinLength: pinLength ?? this.pinLength,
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
            pinLength: _service.configuredPinLength,
          ),
        );

  final AppLockService _service;
  bool _biometricPromptInProgress = false;

  int remainingLockoutSeconds() => _service.remainingLockoutSeconds();

  bool verifyPin(String pin) => _service.verifyPin(pin);

  Future<void> enableWithPin(String pin) async {
    await _service.setPinAndEnable(pin);
    state = state.copyWith(
      isEnabled: true,
      isUnlocked: true,
      pinLength: pin.length,
    );
  }

  Future<void> changePin(String pin) async {
    await _service.setPinAndEnable(pin);
    state = state.copyWith(
      isEnabled: true,
      isUnlocked: true,
      pinLength: pin.length,
    );
  }

  Future<void> disableLock() async {
    await _service.disableLock();
    state = const AppLockState(
      isEnabled: false,
      biometricEnabled: false,
      isUnlocked: true,
      pinLength: AppLockService.pinLength,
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
