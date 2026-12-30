import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../constants/storage_keys.dart';

/// Fingerprint login (Ahmed, 2026-12-30).
///
/// Opt-in only, from account settings: the customer confirms
/// his password once and passes the system fingerprint prompt;
/// phone + password then live in the platform secure store
/// (Keychain/Keystore-backed, never SharedPreferences, never
/// logged). On the login screen the fingerprint button runs
/// the system prompt and only then releases the credentials
/// into the normal phone+password login — the server flow is
/// unchanged. Disabling deletes the stored credentials.
class BiometricLoginService {
  BiometricLoginService(this._storage, {LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final FlutterSecureStorage _storage;
  final LocalAuthentication _auth;

  /// Device has fingerprint hardware with an enrolled finger.
  Future<bool> get isAvailable async {
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  /// Customer opted in (credentials stored).
  Future<bool> get isEnabled async {
    try {
      return await _storage.read(key: StorageKeys.biometricPhone) != null &&
          await _storage.read(key: StorageKeys.biometricPassword) != null;
    } catch (_) {
      return false;
    }
  }

  /// System fingerprint prompt. False on cancel/failure/lockout.
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> enable({required String phone, required String password}) async {
    await _storage.write(key: StorageKeys.biometricPhone, value: phone);
    await _storage.write(key: StorageKeys.biometricPassword, value: password);
  }

  Future<void> disable() async {
    await _storage.delete(key: StorageKeys.biometricPhone);
    await _storage.delete(key: StorageKeys.biometricPassword);
  }

  /// «استخدام البصمة لتأكيد العمليات» (Ahmed, 2026-12-30):
  /// sensitive operations ask for the fingerprint first.
  Future<bool> get confirmOpsEnabled async {
    try {
      return await _storage.read(key: StorageKeys.biometricConfirmOps) ==
          'true';
    } catch (_) {
      return false;
    }
  }

  Future<void> setConfirmOps(bool enabled) async {
    if (enabled) {
      await _storage.write(key: StorageKeys.biometricConfirmOps, value: 'true');
    } else {
      await _storage.delete(key: StorageKeys.biometricConfirmOps);
    }
  }

  /// True when the operation may proceed: either the setting
  /// is off, or the fingerprint prompt passed.
  Future<bool> confirmOperation(String reason) async {
    if (!await confirmOpsEnabled) return true;
    return authenticate(reason);
  }

  /// Fingerprint first; credentials only after it passes.
  Future<({String phone, String password})?> unlock(String reason) async {
    if (!await authenticate(reason)) return null;
    final phone = await _storage.read(key: StorageKeys.biometricPhone);
    final password = await _storage.read(key: StorageKeys.biometricPassword);
    if (phone == null || password == null) return null;
    return (phone: phone, password: password);
  }
}
