import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_validators.dart';

/// Persists a temporary attempt block («إيقاف المحاولات مؤقتاً»)
/// per phone number + action, so leaving a screen and coming
/// back does not reset the countdown the backend imposed with
/// HTTP 429 (`retry_after_seconds` / `Retry-After`).
///
/// Only the absolute end time is stored — never the phone number
/// itself beyond the storage key, and no other personal data.
abstract final class RetryBlockStore {
  static final Map<String, DateTime> _memory = {};

  /// Canonical phone form used in keys, so `+967777000000`,
  /// `0777000000` and `777000000` share one block.
  static String normalizePhone(String phone) =>
      AppValidators.normalizeYemeniPhone(phone) ??
      phone.replaceAll(RegExp(r'[^0-9]'), '');

  static String keyFor(String action, String phone) =>
      'retry_block_${action}_${normalizePhone(phone)}';

  /// Whole seconds left until [until] (rounded up, so the user
  /// never retries a fraction of a second early); 0 when over.
  static int remainingSeconds(DateTime? until, [DateTime? now]) {
    if (until == null) return 0;
    final ms = until.difference(now ?? DateTime.now()).inMilliseconds;
    if (ms <= 0) return 0;
    return (ms + 999) ~/ 1000;
  }

  /// The in-memory end time for this phone + action, if active.
  static DateTime? peek(String action, String phone) {
    final until = _memory[keyFor(action, phone)];
    return remainingSeconds(until) > 0 ? until : null;
  }

  /// Starts (or extends) a block of [seconds] and persists its
  /// end time. Storage failures never break the flow — the
  /// in-memory copy still drives the countdown for this session.
  static Future<DateTime> save(
    String action,
    String phone,
    int seconds,
  ) async {
    final until = DateTime.now().add(Duration(seconds: seconds));
    _memory[keyFor(action, phone)] = until;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        keyFor(action, phone),
        until.millisecondsSinceEpoch,
      );
    } catch (_) {
      // In-memory only; the countdown still runs on screen.
    }
    return until;
  }

  /// The persisted end time for this phone + action, or null
  /// when there is no block or it has already expired (expired
  /// entries are removed).
  static Future<DateTime?> load(String action, String phone) async {
    final key = keyFor(action, phone);
    final inMemory = peek(action, phone);
    if (inMemory != null) return inMemory;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(key);
      if (ms == null) return null;
      final until = DateTime.fromMillisecondsSinceEpoch(ms);
      if (remainingSeconds(until) <= 0) {
        await prefs.remove(key);
        _memory.remove(key);
        return null;
      }
      _memory[key] = until;
      return until;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear(String action, String phone) async {
    final key = keyFor(action, phone);
    _memory.remove(key);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {
      // Nothing else to do — the block is gone from memory.
    }
  }

  /// Test seam: forget in-memory blocks (persisted ones stay).
  static void clearMemoryForTest() => _memory.clear();
}
