import 'dart:convert';
import 'dart:typed_data';

import 'package:daylog/core/database/app_database.dart';
import 'package:daylog/features/journal/data/journal_repository.dart';
import 'package:daylog/features/settings/data/backup_service.dart';
import 'package:daylog/features/settings/data/encrypted_backup_service.dart';
import 'package:daylog/shared/models/daily_record.dart';
import 'package:daylog/shared/models/mood_level.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _hexToBytes(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

String _bytesToHex(List<int> bytes) {
  final buf = StringBuffer();
  for (final b in bytes) {
    buf.write(b.toRadixString(16).padLeft(2, '0'));
  }
  return buf.toString();
}

void main() {
  group('EncryptedBackupService (.dlbak AES-256-CTR + HMAC-SHA256)', () {
    test('matches official NIST FIPS-197 Appendix C.3 AES-256 test vector', () {
      final key = _hexToBytes(
        '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f',
      );
      final plaintext = _hexToBytes('00112233445566778899aabbccddeeff');
      final ciphertext =
          EncryptedBackupService.aes256EncryptBlock(plaintext, key);

      expect(
        _bytesToHex(ciphertext),
        '8ea2b7ca516745bfeafc49904b496089',
      );
    });

    test('round-trips full SQLite JSON v9 export through .dlbak encryption',
        () async {
      final db1 = AppDatabase(NativeDatabase.memory());
      final repo1 = JournalRepository(db1);
      final backup1 = BackupService(db1, repo1);
      addTearDown(db1.close);

      final now = DateTime.now();
      await repo1.saveRecord(
        DailyRecord(
          dateKey: '2027-01-01',
          hydrationMl: 2400,
          sleepMinutes: 465,
          pulseBpm: 62,
          mood: MoodLevel.great,
          notes: 'Secret private journal entry 2027',
          dayTags: const ['breathing', 'sunny'],
          createdAt: now,
          updatedAt: now,
        ),
      );

      final rawJson = await backup1.buildJsonExport();
      final encrypted = EncryptedBackupService.encryptJson(
        rawJson: rawJson,
        password: 'StrongPassword2027!',
        iterations: EncryptedBackupService.minIterations,
      );

      expect(
          EncryptedBackupService.looksLikeEncryptedBackup(encrypted), isTrue);
      // Plaintext notes must never appear inside the encrypted container
      expect(encrypted, isNot(contains('Secret private journal entry 2027')));
      expect(encrypted, isNot(contains('2027-01-01')));

      final decryptedJson = EncryptedBackupService.decryptJson(
        encryptedEnvelope: encrypted,
        password: 'StrongPassword2027!',
      );
      expect(decryptedJson, rawJson);

      final db2 = AppDatabase(NativeDatabase.memory());
      final repo2 = JournalRepository(db2);
      final backup2 = BackupService(db2, repo2);
      addTearDown(db2.close);

      final parsed = backup2.parseJsonExport(decryptedJson);
      await backup2.applyJsonImport(parsed, replaceExisting: true);
      final restored = await repo2.getRecordByDateKey('2027-01-01');
      expect(restored, isNotNull);
      expect(restored!.notes, 'Secret private journal entry 2027');
      expect(restored.pulseBpm, 62);
      expect(restored.dayTags, containsAll(['breathing', 'sunny']));
    });

    test('rejects short passwords, wrong passwords & tampered .dlbak bytes',
        () {
      expect(
        () => EncryptedBackupService.encryptJson(
          rawJson: '{"app":"daylog"}',
          password: 'short',
          iterations: EncryptedBackupService.minIterations,
        ),
        throwsA(isA<EncryptedBackupException>()),
      );

      final encrypted = EncryptedBackupService.encryptJson(
        rawJson: '{"app":"daylog","schemaVersion":9,"entries":[]}',
        password: 'CorrectHorseBattery!',
        iterations: EncryptedBackupService.minIterations,
      );

      // Wrong password must fail closed with authentication error
      expect(
        () => EncryptedBackupService.decryptJson(
          encryptedEnvelope: encrypted,
          password: 'WrongPassword123!',
        ),
        throwsA(
          isA<EncryptedBackupException>()
              .having((e) => e.isAuthenticationError, 'isAuthError', isTrue),
        ),
      );

      // Flipping a single bit in ciphertext fails MAC verification
      final map = jsonDecode(encrypted) as Map<String, dynamic>;
      final ct = base64Decode(map['ciphertext'] as String);
      ct[0] ^= 0x01;
      map['ciphertext'] = base64Encode(ct);
      expect(
        () => EncryptedBackupService.decryptJson(
          encryptedEnvelope: jsonEncode(map),
          password: 'CorrectHorseBattery!',
        ),
        throwsA(
          isA<EncryptedBackupException>()
              .having((e) => e.isAuthenticationError, 'isAuthError', isTrue),
        ),
      );

      // Out-of-range iterations fail closed immediately (no DoS)
      final dosMap = jsonDecode(encrypted) as Map<String, dynamic>;
      dosMap['iterations'] = 999999999;
      final sw = Stopwatch()..start();
      expect(
        () => EncryptedBackupService.decryptJson(
          encryptedEnvelope: jsonEncode(dosMap),
          password: 'CorrectHorseBattery!',
        ),
        throwsA(isA<EncryptedBackupException>()),
      );
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(500));
    });
  });
}
