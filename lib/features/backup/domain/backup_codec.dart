import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

sealed class BackupException implements Exception {
  const BackupException(this.message);
  final String message;

  @override
  String toString() => message;
}

final class CorruptBackupException extends BackupException {
  const CorruptBackupException([
    super.message = 'This backup file is corrupted or invalid. Existing data was not changed.',
  ]);
}

final class BackupPasswordRequiredException extends BackupException {
  const BackupPasswordRequiredException([
    super.message = 'This backup is encrypted. Enter its password to continue.',
  ]);
}

final class InvalidBackupPasswordException extends BackupException {
  const InvalidBackupPasswordException([
    super.message = 'Incorrect password or damaged backup file.',
  ]);
}

final class UnsupportedBackupVersionException extends BackupException {
  const UnsupportedBackupVersionException([
    super.message = 'This backup was created by a newer version of Amar Hisab. Please update the app first.',
  ]);
}

class BackupBookSummary {
  const BackupBookSummary({
    required this.name,
    required this.liquidBalanceMinor,
    required this.trueNetWorthMinor,
  });

  final String name;
  final int liquidBalanceMinor;
  final int trueNetWorthMinor;
}

class BackupPreview {
  const BackupPreview({
    required this.exportedAt,
    required this.appVersion,
    required this.formatVersion,
    required this.encrypted,
    required this.bookSummaries,
    required this.accountCount,
    required this.categoryCount,
    required this.transactionCount,
    required this.budgetCount,
    required this.recurringCount,
    required this.openObligationCount,
    required this.currencySymbol,
    required this.validatedPayload,
  });

  final String exportedAt;
  final String appVersion;
  final int formatVersion;
  final bool encrypted;
  final List<BackupBookSummary> bookSummaries;
  final int accountCount;
  final int categoryCount;
  final int transactionCount;
  final int budgetCount;
  final int recurringCount;
  final int openObligationCount;
  final String currencySymbol;
  final Map<String, dynamic> validatedPayload;
}

/// Offline `.ahbackup` encoder/decoder with SHA-256 checksum, optional
/// AES-256-GCM + PBKDF2-HMAC-SHA256 encryption, forward format migrations,
/// and strict pre-restore validation.
abstract final class BackupCodec {
  static const int currentFormatVersion = 1;
  static const int currentSchemaVersion = 1;
  static const int defaultPbkdf2Iterations = 120000;

  static const _requiredTables = [
    'app_settings',
    'books',
    'accounts',
    'categories',
    'obligations',
    'recurring_rules',
    'transactions',
    'budgets',
  ];

  /// Quick header check to see if a `.ahbackup` file requires a password.
  static bool isEncryptedFile(String rawJson) {
    try {
      final map = jsonDecode(rawJson);
      if (map is! Map<String, dynamic>) {
        throw const CorruptBackupException();
      }
      if (map['app'] != 'amar_hisab') {
        throw const CorruptBackupException(
          'Selected file is not an Amar Hisab backup.',
        );
      }
      return map['encrypted'] == true;
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const CorruptBackupException();
    }
  }

  /// Encodes [payload] into a self-contained `.ahbackup` JSON string.
  static Future<String> encodeBackup({
    required Map<String, dynamic> payload,
    String appVersion = '1.0.0',
    String? password,
    int pbkdf2Iterations = defaultPbkdf2Iterations,
  }) async {
    final canonicalStr = canonicalJsonEncode(payload);
    final canonicalBytes = utf8.encode(canonicalStr);
    final digest = await Sha256().hash(canonicalBytes);
    final checksumHex = _bytesToHex(digest.bytes);
    final exportedAt = DateTime.now().toUtc().toIso8601String();

    if (password == null || password.isEmpty) {
      return jsonEncode({
        'app': 'amar_hisab',
        'format_version': currentFormatVersion,
        'schema_version': currentSchemaVersion,
        'app_version': appVersion,
        'exported_at': exportedAt,
        'encrypted': false,
        'checksum_sha256': checksumHex,
        'payload': payload,
      });
    }

    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final encryptedResult = await Isolate.run(() async {
      final key = await _deriveKey(
        password: password,
        salt: salt,
        iterations: pbkdf2Iterations,
      );
      final cipher = AesGcm.with256bits();
      final box = await cipher.encrypt(
        canonicalBytes,
        secretKey: key,
        nonce: nonce,
      );
      return (cipherText: box.cipherText, mac: box.mac.bytes);
    });

    return jsonEncode({
      'app': 'amar_hisab',
      'format_version': currentFormatVersion,
      'schema_version': currentSchemaVersion,
      'app_version': appVersion,
      'exported_at': exportedAt,
      'encrypted': true,
      'kdf': {
        'algorithm': 'PBKDF2-HMAC-SHA256',
        'iterations': pbkdf2Iterations,
        'salt_b64': base64Encode(salt),
      },
      'cipher': {
        'algorithm': 'AES-256-GCM',
        'nonce_b64': base64Encode(nonce),
        'mac_b64': base64Encode(encryptedResult.mac),
      },
      'checksum_sha256': checksumHex,
      'payload': base64Encode(encryptedResult.cipherText),
    });
  }

  /// Parses, decrypts (if encrypted), verifies SHA-256 checksum, migrates older
  /// formats forward, validates foreign keys & integer constraints, and returns
  /// a [BackupPreview] — all in memory before touching SQLite.
  static Future<BackupPreview> decodeAndValidate({
    required String rawJson,
    String? password,
  }) async {
    final Map<String, dynamic> envelope;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        throw const CorruptBackupException();
      }
      envelope = decoded;
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const CorruptBackupException();
    }

    if (envelope['app'] != 'amar_hisab') {
      throw const CorruptBackupException(
        'Selected file is not a valid Amar Hisab backup.',
      );
    }

    final formatVersion = envelope['format_version'];
    if (formatVersion is! int || formatVersion < 0) {
      throw const CorruptBackupException('Missing or invalid backup format version.');
    }
    if (formatVersion > currentFormatVersion) {
      throw const UnsupportedBackupVersionException();
    }

    final expectedChecksum = envelope['checksum_sha256'];
    if (expectedChecksum is! String || expectedChecksum.isEmpty) {
      throw const CorruptBackupException('Backup checksum is missing.');
    }

    final encrypted = envelope['encrypted'] == true;
    Map<String, dynamic> payload;

    if (encrypted) {
      if (password == null || password.isEmpty) {
        throw const BackupPasswordRequiredException();
      }
      payload = await _decryptPayload(envelope, password);
    } else {
      final rawPayload = envelope['payload'];
      if (rawPayload is! Map<String, dynamic>) {
        throw const CorruptBackupException('Backup payload is malformed.');
      }
      payload = rawPayload;
    }

    // Verify SHA-256 checksum on canonical payload BEFORE migration
    final canonicalBytes = utf8.encode(canonicalJsonEncode(payload));
    final actualChecksum = _bytesToHex((await Sha256().hash(canonicalBytes)).bytes);
    if (actualChecksum != expectedChecksum) {
      throw const CorruptBackupException(
        'Backup checksum mismatch — file may be corrupted or modified.',
      );
    }

    // Forward-migrate older backup formats into current schema shape
    final migrated = migratePayload(formatVersion, payload);

    // Validate tables, foreign keys, and integer money invariants
    _validateIntegrity(migrated);

    return _buildPreview(
      envelope: envelope,
      payload: migrated,
      formatVersion: formatVersion,
      encrypted: encrypted,
    );
  }

  /// Forward migration chain so older backups always restore into newer app versions.
  ///
  /// Example: `format_version == 0` (legacy pre-obligation backup without
  /// `obligations` table or `is_opening`/`batch_id` columns) migrates cleanly to v1.
  static Map<String, dynamic> migratePayload(
    int fromFormatVersion,
    Map<String, dynamic> payload,
  ) {
    final result = Map<String, dynamic>.from(payload);
    var v = fromFormatVersion;

    if (v == 0) {
      result.putIfAbsent('obligations', () => <dynamic>[]);
      result.putIfAbsent('recurring_rules', () => <dynamic>[]);
      result.putIfAbsent('budgets', () => <dynamic>[]);
      final rawTxs = (result['transactions'] as List<dynamic>? ?? const []);
      result['transactions'] = rawTxs.map((item) {
        final tx = Map<String, dynamic>.from(item as Map);
        tx.putIfAbsent('fee_minor', () => 0);
        tx.putIfAbsent('is_opening', () => 0);
        tx.putIfAbsent('obligation_id', () => null);
        tx.putIfAbsent('batch_id', () => null);
        return tx;
      }).toList();
      v = 1;
    }

    return result;
  }

  static Future<Map<String, dynamic>> _decryptPayload(
    Map<String, dynamic> envelope,
    String password,
  ) async {
    try {
      final kdf = envelope['kdf'] as Map<String, dynamic>;
      final cipherMeta = envelope['cipher'] as Map<String, dynamic>;
      final iterations = kdf['iterations'] as int;
      final salt = base64Decode(kdf['salt_b64'] as String);
      final nonce = base64Decode(cipherMeta['nonce_b64'] as String);
      final macBytes = base64Decode(cipherMeta['mac_b64'] as String);
      final cipherText = base64Decode(envelope['payload'] as String);

      final plainBytes = await Isolate.run(() async {
        final key = await _deriveKey(
          password: password,
          salt: salt,
          iterations: iterations,
        );
        final cipher = AesGcm.with256bits();
        final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
        return cipher.decrypt(box, secretKey: key);
      });

      final decoded = jsonDecode(utf8.decode(plainBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const CorruptBackupException();
      }
      return decoded;
    } on SecretBoxAuthenticationError {
      throw const InvalidBackupPasswordException();
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const InvalidBackupPasswordException();
    }
  }

  static void _validateIntegrity(Map<String, dynamic> payload) {
    for (final table in _requiredTables) {
      if (payload[table] is! List) {
        throw CorruptBackupException('Missing table "$table" in backup.');
      }
    }

    final books = (payload['books'] as List).cast<Map<String, dynamic>>();
    if (books.isEmpty) {
      throw const CorruptBackupException('Backup contains no books.');
    }
    final bookIds = books.map((b) => b['id'] as String).toSet();

    final accounts = (payload['accounts'] as List).cast<Map<String, dynamic>>();
    final accountIds = <String>{};
    for (final a in accounts) {
      if (!bookIds.contains(a['book_id'])) {
        throw const CorruptBackupException('Account references missing book.');
      }
      accountIds.add(a['id'] as String);
    }

    final categories =
        (payload['categories'] as List).cast<Map<String, dynamic>>();
    final catIds = <String>{};
    for (final c in categories) {
      if (!bookIds.contains(c['book_id'])) {
        throw const CorruptBackupException('Category references missing book.');
      }
      catIds.add(c['id'] as String);
    }

    final obligations =
        (payload['obligations'] as List).cast<Map<String, dynamic>>();
    final obIds = <String>{};
    for (final o in obligations) {
      if (!bookIds.contains(o['book_id'])) {
        throw const CorruptBackupException('Obligation references missing book.');
      }
      obIds.add(o['id'] as String);
    }

    final txs = (payload['transactions'] as List).cast<Map<String, dynamic>>();
    for (final t in txs) {
      if (!bookIds.contains(t['book_id'])) {
        throw const CorruptBackupException('Transaction references missing book.');
      }
      final amount = t['amount_minor'];
      if (amount is! int || amount <= 0) {
        throw const CorruptBackupException('Invalid transaction amount in backup.');
      }
      final fee = t['fee_minor'] ?? 0;
      if (fee is! int || fee < 0) {
        throw const CorruptBackupException('Invalid transfer fee in backup.');
      }
      if (t['account_id'] != null && !accountIds.contains(t['account_id'])) {
        throw const CorruptBackupException('Transaction references missing account.');
      }
      if (t['to_account_id'] != null &&
          !accountIds.contains(t['to_account_id'])) {
        throw const CorruptBackupException('Transfer references missing destination.');
      }
      if (t['category_id'] != null && !catIds.contains(t['category_id'])) {
        throw const CorruptBackupException('Transaction references missing category.');
      }
      if (t['obligation_id'] != null && !obIds.contains(t['obligation_id'])) {
        throw const CorruptBackupException('Transaction references missing obligation.');
      }
    }
  }

  static BackupPreview _buildPreview({
    required Map<String, dynamic> envelope,
    required Map<String, dynamic> payload,
    required int formatVersion,
    required bool encrypted,
  }) {
    final settings =
        (payload['app_settings'] as List).cast<Map<String, dynamic>>();
    final settingsMap = {
      for (final s in settings) s['key'] as String: s['value'] as String,
    };
    final symbol = settingsMap['currency_symbol'] ?? '৳';

    final books = (payload['books'] as List).cast<Map<String, dynamic>>();
    final accounts = (payload['accounts'] as List).cast<Map<String, dynamic>>();
    final categories =
        (payload['categories'] as List).cast<Map<String, dynamic>>();
    final obligations =
        (payload['obligations'] as List).cast<Map<String, dynamic>>();
    final txs = (payload['transactions'] as List).cast<Map<String, dynamic>>();
    final budgets = (payload['budgets'] as List).cast<Map<String, dynamic>>();
    final recurring =
        (payload['recurring_rules'] as List).cast<Map<String, dynamic>>();

    final bookSummaries = <BackupBookSummary>[];
    for (final book in books) {
      if (book['is_archived'] == 1 || book['is_archived'] == true) continue;
      final bid = book['id'] as String;
      final activeAccs = accounts.where(
        (a) =>
            a['book_id'] == bid &&
            a['is_archived'] != 1 &&
            a['is_archived'] != true,
      );
      final activeAccIds = activeAccs.map((a) => a['id'] as String).toSet();

      var liquid = 0;
      for (final a in activeAccs) {
        liquid += (a['opening_balance_minor'] as int? ?? 0);
      }

      final obKinds = {
        for (final o in obligations.where((o) => o['book_id'] == bid))
          o['id'] as String: o['kind'] as String,
      };
      var assets = 0;
      var liab = 0;

      for (final t in txs) {
        if (t['book_id'] != bid || t['deleted_at'] != null) continue;
        final type = t['type'] as String;
        final amt = t['amount_minor'] as int;
        final fee = (t['fee_minor'] as int?) ?? 0;
        final accId = t['account_id'] as String?;
        final toAccId = t['to_account_id'] as String?;
        final obId = t['obligation_id'] as String?;

        if (accId != null && activeAccIds.contains(accId)) {
          if (type == 'income' ||
              type == 'principal_in' ||
              type == 'profit_in') {
            liquid += amt;
          } else if (type == 'expense' ||
              type == 'principal_out' ||
              type == 'profit_out') {
            liquid -= amt;
          } else if (type == 'transfer') {
            liquid -= (amt + fee);
          }
        }
        if (type == 'transfer' &&
            toAccId != null &&
            activeAccIds.contains(toAccId)) {
          liquid += amt;
        }

        if (obId != null && obKinds.containsKey(obId)) {
          final kind = obKinds[obId]!;
          final isAsset = kind == 'baki_lent' || kind == 'investment_given';
          if (isAsset) {
            if (type == 'principal_out') assets += amt;
            if (type == 'principal_in' || type == 'principal_loss') assets -= amt;
          } else {
            if (type == 'principal_in') liab += amt;
            if (type == 'principal_out' || type == 'principal_forgiven') {
              liab -= amt;
            }
          }
        }
      }

      bookSummaries.add(
        BackupBookSummary(
          name: book['name'] as String,
          liquidBalanceMinor: liquid,
          trueNetWorthMinor: liquid + assets - liab,
        ),
      );
    }

    final openObs = obligations.where((o) => o['status'] == 'open').length;

    return BackupPreview(
      exportedAt: (envelope['exported_at'] as String?) ?? '',
      appVersion: (envelope['app_version'] as String?) ?? '1.0.0',
      formatVersion: formatVersion,
      encrypted: encrypted,
      bookSummaries: bookSummaries,
      accountCount: accounts.length,
      categoryCount: categories.length,
      transactionCount: txs.length,
      budgetCount: budgets.length,
      recurringCount: recurring.length,
      openObligationCount: openObs,
      currencySymbol: symbol,
      validatedPayload: payload,
    );
  }

  static Future<SecretKey> _deriveKey({
    required String password,
    required List<int> salt,
    required int iterations,
  }) {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    return pbkdf2.deriveKeyFromPassword(password: password, nonce: salt);
  }

  /// Deterministic canonical JSON encoder with recursively sorted map keys.
  static String canonicalJsonEncode(Object? value) {
    Object? normalize(Object? v) {
      if (v is Map) {
        final sortedKeys = v.keys.map((k) => k.toString()).toList()..sort();
        return <String, Object?>{
          for (final k in sortedKeys) k: normalize(v[k]),
        };
      }
      if (v is List) {
        return v.map(normalize).toList();
      }
      return v;
    }

    return jsonEncode(normalize(value));
  }

  static List<int> _randomBytes(int length) {
    final rng = Random.secure();
    return List<int>.generate(length, (_) => rng.nextInt(256));
  }

  static String _bytesToHex(List<int> bytes) {
    final buf = StringBuffer();
    for (final b in bytes) {
      buf.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }
}
