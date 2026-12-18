import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Abstraction over Keystore/Keychain storage so AppLockService is 100% unit-testable.
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class PlatformSecureStore implements SecureKeyValueStore {
  PlatformSecureStore()
    : _storage = const FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class PinVerifyResult {
  const PinVerifyResult({
    required this.success,
    this.failedAttempts = 0,
    this.cooldownSeconds = 0,
  });

  final bool success;
  final int failedAttempts;
  final int cooldownSeconds;
  bool get isLockedOut => cooldownSeconds > 0;
}

/// Manages 4-digit PIN (salted PBKDF2-HMAC-SHA256 hash stored strictly in
/// Android Keystore / iOS Keychain — never in SQLite or backups) and Biometric auth.
class AppLockService {
  AppLockService({
    SecureKeyValueStore? store,
    LocalAuthentication? localAuth,
    this.pbkdf2Iterations = 60000,
  }) : _store = store ?? PlatformSecureStore(),
       _localAuth = localAuth ?? LocalAuthentication();

  static const _pinHashKey = 'amar_hisab_pin_hash_v1';
  static const _pinSaltKey = 'amar_hisab_pin_salt_v1';
  static const int maxAttemptsBeforeCooldown = 5;
  static const int cooldownDurationSeconds = 30;

  final SecureKeyValueStore _store;
  final LocalAuthentication _localAuth;
  final int pbkdf2Iterations;

  int _failedAttempts = 0;
  DateTime? _lockoutUntil;

  int get remainingCooldownSeconds {
    if (_lockoutUntil == null) return 0;
    final diff = _lockoutUntil!.difference(DateTime.now()).inSeconds;
    if (diff <= 0) {
      _lockoutUntil = null;
      return 0;
    }
    return diff;
  }

  Future<bool> hasPinConfigured() async {
    final hash = await _store.read(_pinHashKey);
    return hash != null && hash.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw ArgumentError('PIN must be exactly 4 digits.');
    }
    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final hash = await _hashPin(pin, salt);
    await _store.write(_pinSaltKey, base64Encode(salt));
    await _store.write(_pinHashKey, base64Encode(hash));
    _failedAttempts = 0;
    _lockoutUntil = null;
  }

  Future<void> clearPin() async {
    await _store.delete(_pinHashKey);
    await _store.delete(_pinSaltKey);
    _failedAttempts = 0;
    _lockoutUntil = null;
  }

  Future<PinVerifyResult> verifyPin(String pin) async {
    final cooldown = remainingCooldownSeconds;
    if (cooldown > 0) {
      return PinVerifyResult(
        success: false,
        failedAttempts: _failedAttempts,
        cooldownSeconds: cooldown,
      );
    }

    final savedHashB64 = await _store.read(_pinHashKey);
    final savedSaltB64 = await _store.read(_pinSaltKey);
    if (savedHashB64 == null || savedSaltB64 == null) {
      return const PinVerifyResult(success: true);
    }

    final salt = base64Decode(savedSaltB64);
    final expectedHash = base64Decode(savedHashB64);
    final actualHash = await _hashPin(pin, salt);

    if (_constantTimeEquals(expectedHash, actualHash)) {
      _failedAttempts = 0;
      _lockoutUntil = null;
      return const PinVerifyResult(success: true);
    }

    _failedAttempts++;
    if (_failedAttempts >= maxAttemptsBeforeCooldown) {
      _lockoutUntil = DateTime.now().add(
        const Duration(seconds: cooldownDurationSeconds),
      );
      return PinVerifyResult(
        success: false,
        failedAttempts: _failedAttempts,
        cooldownSeconds: cooldownDurationSeconds,
      );
    }
    return PinVerifyResult(
      success: false,
      failedAttempts: _failedAttempts,
    );
  }

  Future<bool> isBiometricAvailable() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Unlock Amar Hisab to view your accounts',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  Future<List<int>> _hashPin(String pin, List<int> salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: pbkdf2Iterations,
      bits: 256,
    );
    final key = await pbkdf2.deriveKeyFromPassword(password: pin, nonce: salt);
    return key.extractBytes();
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
