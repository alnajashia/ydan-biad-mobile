import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the shipments the customer pinned into the tracking tab
/// with the «تتبع الشحنة» button (see TRACKING-SPEC). Pins are stored
/// as tracking numbers in pin order — the first pin stays on top and
/// every new pin is appended below the previous ones — and survive
/// restarts, exactly like [TypeStripStore] persists the parcel-type
/// tiles. [pins] is a [ValueNotifier] so every screen that shows pin
/// state (tracking tab, shipment history) stays in sync.
class PinnedTrackingStore {
  static const _key = 'pinned_tracking_numbers';

  /// The pinned tracking numbers, in pin order.
  final ValueNotifier<List<String>> pins = ValueNotifier<List<String>>(
    const [],
  );

  bool _loaded = false;

  /// Reads the persisted pins once; later calls return the live list.
  Future<List<String>> load() async {
    if (_loaded) return pins.value;
    final prefs = await SharedPreferences.getInstance();
    pins.value = prefs.getStringList(_key) ?? const [];
    _loaded = true;
    return pins.value;
  }

  bool isPinned(String trackingNumber) => pins.value.contains(trackingNumber);

  /// Pins [trackingNumber] below the existing pins. No-op if already
  /// pinned.
  Future<void> pin(String trackingNumber) async {
    await load();
    if (isPinned(trackingNumber)) return;
    pins.value = [...pins.value, trackingNumber];
    await _persist();
  }

  /// Removes [trackingNumber] from the pinned set.
  Future<void> unpin(String trackingNumber) async {
    await load();
    if (!isPinned(trackingNumber)) return;
    pins.value = [
      for (final number in pins.value)
        if (number != trackingNumber) number,
    ];
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, pins.value);
  }
}
