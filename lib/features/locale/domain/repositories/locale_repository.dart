import 'package:flutter/material.dart';

/// Persists the user's language choice (Arabic is the default —
/// the app is Arabic-first; English is the alternative).
abstract interface class LocaleRepository {
  Future<Locale> load();
  Future<void> save(Locale locale);
}
