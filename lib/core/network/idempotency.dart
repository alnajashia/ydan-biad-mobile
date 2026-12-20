import 'dart:convert';
import 'dart:math';

/// A fresh RFC 4122 version-4 UUID for an `Idempotency-Key` header.
String newIdempotencyKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 1
  String hex(int start, int end) => bytes
      .sublist(start, end)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}

/// One `Idempotency-Key` per form submission, per creation
/// endpoint ([scope]).
///
/// The key is minted on the first attempt and REUSED only when
/// the exact same submission (same payload fingerprint) is
/// retried — e.g. the response was lost after the server already
/// committed, so the backend can return the original result
/// instead of creating a duplicate. Editing the form changes the
/// fingerprint and mints a new key; [complete] after a success
/// clears it, so the next (even identical) submission is a new
/// creation with a new key.
class SubmissionIdempotency {
  final Map<String, (String, String)> _pending = {};

  String keyFor(String scope, Object? payload) {
    final fingerprint = _fingerprint(payload);
    final pending = _pending[scope];
    if (pending != null && pending.$1 == fingerprint) return pending.$2;
    final key = newIdempotencyKey();
    _pending[scope] = (fingerprint, key);
    return key;
  }

  /// The submission succeeded: its key must never be reused.
  void complete(String scope) => _pending.remove(scope);

  static String _fingerprint(Object? payload) {
    if (payload is Map) {
      final keys = payload.keys.map((k) => k.toString()).toList()..sort();
      return jsonEncode({for (final k in keys) k: _fingerprint(payload[k])});
    }
    if (payload is Iterable) {
      return jsonEncode([for (final e in payload) _fingerprint(e)]);
    }
    return '$payload';
  }
}
