import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Exception thrown when an encrypted `.dlbak` backup fails validation,
/// authentication (wrong password / tampered bytes), or decryption.
class EncryptedBackupException implements Exception {
  const EncryptedBackupException(
    this.message, {
    this.isAuthenticationError = false,
  });

  final String message;

  /// `true` when HMAC verification failed (wrong password or modified file).
  final bool isAuthenticationError;

  @override
  String toString() => message;
}

/// Offline password-protected `.dlbak` backup container using:
/// - **KDF:** RFC 2898 PBKDF2-HMAC-SHA256 (`200,000` iterations, 16-byte CSPRNG salt,
///   64-byte derived key split into independent 32-byte encryption and MAC keys)
/// - **Cipher:** FIPS-197 AES-256 in CTR mode (16-byte CSPRNG nonce/IV)
/// - **Authentication:** Encrypt-then-MAC (`HMAC-SHA256` over versioned header,
///   parameters, salt, IV, and ciphertext; verified in constant time before
///   attempting decryption)
/// - **Compression:** gzip before encryption for compact portable files
abstract final class EncryptedBackupService {
  static const String formatMagic = 'daylog.encrypted_backup';
  static const int currentVersion = 1;
  static const String cipherName = 'aes-256-ctr+hmac-sha256';
  static const String kdfName = 'pbkdf2-hmac-sha256';
  static const String compressionName = 'gzip';

  static const int defaultIterations = 200000;
  static const int minIterations = 10000;
  static const int maxIterations = 1000000;
  static const int minPasswordLength = 8;
  static const int maxFileBytes = 25 * 1024 * 1024; // 25 MB safety cap
  static const int _saltBytes = 16;
  static const int _ivBytes = 16;
  static const int _macBytes = 32;

  /// Encrypts a UTF-8 JSON backup string into a `.dlbak` UTF-8 JSON envelope.
  static String encryptJson({
    required String rawJson,
    required String password,
    int iterations = defaultIterations,
  }) {
    if (password.length < minPasswordLength) {
      throw const EncryptedBackupException(
        'Password must be at least 8 characters long.',
      );
    }
    if (iterations < minIterations || iterations > maxIterations) {
      throw const EncryptedBackupException(
        'PBKDF2 iteration count is outside the safe range.',
      );
    }

    final salt = _randomBytes(_saltBytes);
    final iv = _randomBytes(_ivBytes);
    final keyMaterial = _pbkdf2HmacSha256(
      password: utf8.encode(password),
      salt: salt,
      iterations: iterations,
      keyLength: 64,
    );
    final encKey = Uint8List.sublistView(keyMaterial, 0, 32);
    final macKey = Uint8List.sublistView(keyMaterial, 32, 64);

    final compressed = Uint8List.fromList(gzip.encode(utf8.encode(rawJson)));
    final ciphertext = _aes256CtrCrypt(
      data: compressed,
      key: encKey,
      iv: iv,
    );

    final mac = _computeEnvelopeMac(
      macKey: macKey,
      version: currentVersion,
      iterations: iterations,
      salt: salt,
      iv: iv,
      ciphertext: ciphertext,
    );

    final envelope = <String, dynamic>{
      'format': formatMagic,
      'version': currentVersion,
      'cipher': cipherName,
      'kdf': kdfName,
      'iterations': iterations,
      'compression': compressionName,
      'salt': base64Encode(salt),
      'iv': base64Encode(iv),
      'ciphertext': base64Encode(ciphertext),
      'mac': base64Encode(mac),
    };
    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Authenticates and decrypts a `.dlbak` UTF-8 string back into the original
  /// Daylog JSON backup string. Fails closed on wrong password or tampering.
  static String decryptJson({
    required String encryptedEnvelope,
    required String password,
  }) {
    if (utf8.encode(encryptedEnvelope).length > maxFileBytes) {
      throw const EncryptedBackupException(
        'Encrypted backup file exceeds the 25 MB safety limit.',
      );
    }
    if (password.isEmpty) {
      throw const EncryptedBackupException(
        'Please enter your backup password.',
        isAuthenticationError: true,
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(encryptedEnvelope);
    } catch (_) {
      throw const EncryptedBackupException(
        'Selected file is not a valid Daylog encrypted backup (.dlbak).',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const EncryptedBackupException(
        'Invalid encrypted backup container structure.',
      );
    }

    if (decoded['format'] != formatMagic) {
      throw const EncryptedBackupException(
        'This file is not a Daylog encrypted backup (.dlbak).',
      );
    }
    final version = decoded['version'];
    if (version is! int || version != currentVersion) {
      throw EncryptedBackupException(
        'Unsupported encrypted backup version: $version.',
      );
    }
    if (decoded['cipher'] != cipherName ||
        decoded['kdf'] != kdfName ||
        decoded['compression'] != compressionName) {
      throw const EncryptedBackupException(
        'Unsupported cipher, KDF, or compression format in .dlbak file.',
      );
    }

    final iterations = decoded['iterations'];
    if (iterations is! int ||
        iterations < minIterations ||
        iterations > maxIterations) {
      throw const EncryptedBackupException(
        'Invalid PBKDF2 iteration count in encrypted backup.',
      );
    }

    final salt = _decodeBase64Field(decoded['salt'], 'salt');
    final iv = _decodeBase64Field(decoded['iv'], 'iv');
    final ciphertext = _decodeBase64Field(decoded['ciphertext'], 'ciphertext');
    final storedMac = _decodeBase64Field(decoded['mac'], 'mac');

    if (salt.length != _saltBytes ||
        iv.length != _ivBytes ||
        storedMac.length != _macBytes ||
        ciphertext.isEmpty) {
      throw const EncryptedBackupException(
        'Corrupted cryptographic fields in encrypted backup.',
      );
    }

    final keyMaterial = _pbkdf2HmacSha256(
      password: utf8.encode(password),
      salt: salt,
      iterations: iterations,
      keyLength: 64,
    );
    final encKey = Uint8List.sublistView(keyMaterial, 0, 32);
    final macKey = Uint8List.sublistView(keyMaterial, 32, 64);

    final expectedMac = _computeEnvelopeMac(
      macKey: macKey,
      version: version,
      iterations: iterations,
      salt: salt,
      iv: iv,
      ciphertext: ciphertext,
    );

    if (!_constantTimeEquals(expectedMac, storedMac)) {
      throw const EncryptedBackupException(
        'Wrong password or corrupted backup file.',
        isAuthenticationError: true,
      );
    }

    final compressed = _aes256CtrCrypt(
      data: ciphertext,
      key: encKey,
      iv: iv,
    );

    try {
      final rawBytes = gzip.decode(compressed);
      return utf8.decode(rawBytes);
    } catch (_) {
      throw const EncryptedBackupException(
        'Failed to unpack decrypted backup payload.',
      );
    }
  }

  /// Quick structural check without requiring the password.
  static bool looksLikeEncryptedBackup(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> &&
          decoded['format'] == formatMagic;
    } catch (_) {
      return false;
    }
  }

  static Uint8List _decodeBase64Field(dynamic raw, String name) {
    if (raw is! String || raw.isEmpty) {
      throw EncryptedBackupException('Missing "$name" in encrypted backup.');
    }
    try {
      return Uint8List.fromList(base64Decode(raw));
    } catch (_) {
      throw EncryptedBackupException('Corrupted base64 "$name" field.');
    }
  }

  static Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => rng.nextInt(256)),
    );
  }

  static Uint8List _computeEnvelopeMac({
    required Uint8List macKey,
    required int version,
    required int iterations,
    required Uint8List salt,
    required Uint8List iv,
    required Uint8List ciphertext,
  }) {
    final header = utf8.encode(
      '$formatMagic|$version|$cipherName|$kdfName|$iterations|$compressionName|',
    );
    final payload = BytesBuilder(copy: false)
      ..add(header)
      ..add(salt)
      ..add(iv)
      ..add(ciphertext);
    final digest = Hmac(sha256, macKey).convert(payload.toBytes());
    return Uint8List.fromList(digest.bytes);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Pure-Dart RFC 2898 PBKDF2-HMAC-SHA256 using `package:crypto`.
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

  // ---------------------------------------------------------------------------
  // FIPS-197 AES-256 Block Cipher & CTR Mode (verified against NIST C.3 vector)
  // ---------------------------------------------------------------------------

  static final Uint8List _sbox = _buildAesSbox();

  static int _gfMul(int a, int b) {
    var p = 0;
    var x = a & 0xff;
    var y = b & 0xff;
    for (var i = 0; i < 8; i++) {
      if ((y & 1) != 0) p ^= x;
      final hi = (x & 0x80) != 0;
      x = (x << 1) & 0xff;
      if (hi) x ^= 0x1b;
      y >>= 1;
    }
    return p;
  }

  static int _gfInv(int a) {
    if (a == 0) return 0;
    var result = 1;
    var base = a;
    var exp = 254; // a^(2^8 - 2) in GF(2^8)
    while (exp > 0) {
      if ((exp & 1) != 0) result = _gfMul(result, base);
      base = _gfMul(base, base);
      exp >>= 1;
    }
    return result;
  }

  static int _rotl8(int x, int shift) =>
      ((x << shift) | (x >> (8 - shift))) & 0xff;

  static Uint8List _buildAesSbox() {
    final table = Uint8List(256);
    for (var i = 0; i < 256; i++) {
      final inv = _gfInv(i);
      table[i] = inv ^
          _rotl8(inv, 1) ^
          _rotl8(inv, 2) ^
          _rotl8(inv, 3) ^
          _rotl8(inv, 4) ^
          0x63;
    }
    return table;
  }

  static Uint8List _expandAes256Key(Uint8List key) {
    assert(key.length == 32);
    // 14 rounds + initial key = 15 * 16 = 240 bytes
    final expanded = Uint8List(240)..setRange(0, 32, key);
    var rcon = 1;
    var offset = 32;
    final temp = Uint8List(4);

    while (offset < 240) {
      temp[0] = expanded[offset - 4];
      temp[1] = expanded[offset - 3];
      temp[2] = expanded[offset - 2];
      temp[3] = expanded[offset - 1];

      if (offset % 32 == 0) {
        final t0 = temp[0];
        temp[0] = _sbox[temp[1]] ^ rcon;
        temp[1] = _sbox[temp[2]];
        temp[2] = _sbox[temp[3]];
        temp[3] = _sbox[t0];
        rcon = _gfMul(rcon, 2);
      } else if (offset % 32 == 16) {
        temp[0] = _sbox[temp[0]];
        temp[1] = _sbox[temp[1]];
        temp[2] = _sbox[temp[2]];
        temp[3] = _sbox[temp[3]];
      }

      for (var i = 0; i < 4; i++) {
        expanded[offset + i] = expanded[offset - 32 + i] ^ temp[i];
      }
      offset += 4;
    }
    return expanded;
  }

  /// Encrypts a single 16-byte block with AES-256 (exposed for NIST C.3 test).
  @visibleForTesting
  static Uint8List aes256EncryptBlock(Uint8List block, Uint8List key) {
    final roundKeys = _expandAes256Key(key);
    return _encryptBlockWithSchedule(block, roundKeys);
  }

  static Uint8List _encryptBlockWithSchedule(
    Uint8List block,
    Uint8List roundKeys,
  ) {
    final s = Uint8List.fromList(block);

    // Initial AddRoundKey
    for (var i = 0; i < 16; i++) {
      s[i] ^= roundKeys[i];
    }

    for (var round = 1; round <= 14; round++) {
      // SubBytes
      for (var i = 0; i < 16; i++) {
        s[i] = _sbox[s[i]];
      }

      // ShiftRows (column-major layout)
      var t = s[1];
      s[1] = s[5];
      s[5] = s[9];
      s[9] = s[13];
      s[13] = t;

      t = s[2];
      s[2] = s[10];
      s[10] = t;
      t = s[6];
      s[6] = s[14];
      s[14] = t;

      t = s[15];
      s[15] = s[11];
      s[11] = s[7];
      s[7] = s[3];
      s[3] = t;

      // MixColumns (omitted on final round 14)
      if (round < 14) {
        for (var col = 0; col < 4; col++) {
          final i = col * 4;
          final a0 = s[i];
          final a1 = s[i + 1];
          final a2 = s[i + 2];
          final a3 = s[i + 3];
          s[i] = _gfMul(a0, 2) ^ _gfMul(a1, 3) ^ a2 ^ a3;
          s[i + 1] = a0 ^ _gfMul(a1, 2) ^ _gfMul(a2, 3) ^ a3;
          s[i + 2] = a0 ^ a1 ^ _gfMul(a2, 2) ^ _gfMul(a3, 3);
          s[i + 3] = _gfMul(a0, 3) ^ a1 ^ a2 ^ _gfMul(a3, 2);
        }
      }

      // AddRoundKey
      final rkOffset = round * 16;
      for (var i = 0; i < 16; i++) {
        s[i] ^= roundKeys[rkOffset + i];
      }
    }

    return s;
  }

  static Uint8List _aes256CtrCrypt({
    required Uint8List data,
    required Uint8List key,
    required Uint8List iv,
  }) {
    final roundKeys = _expandAes256Key(key);
    final counter = Uint8List.fromList(iv);
    final output = Uint8List(data.length);

    for (var offset = 0; offset < data.length; offset += 16) {
      final keystream = _encryptBlockWithSchedule(counter, roundKeys);
      final chunkLen = min(16, data.length - offset);
      for (var i = 0; i < chunkLen; i++) {
        output[offset + i] = data[offset + i] ^ keystream[i];
      }
      // Increment 128-bit big-endian counter
      for (var i = 15; i >= 0; i--) {
        counter[i] = (counter[i] + 1) & 0xff;
        if (counter[i] != 0) break;
      }
    }
    return output;
  }
}
