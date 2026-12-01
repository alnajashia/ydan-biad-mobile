import 'package:flutter/material.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/storage/cache_helper.dart';
import '../../domain/repositories/locale_repository.dart';

class LocaleRepositoryImpl implements LocaleRepository {
  const LocaleRepositoryImpl(this._cache);
  final CacheHelper _cache;

  static const supported = [Locale('ar'), Locale('en')];

  @override
  Future<Locale> load() async {
    final code = _cache.getString(StorageKeys.localeCode);
    return supported.where((l) => l.languageCode == code).firstOrNull ??
        const Locale('ar');
  }

  @override
  Future<void> save(Locale locale) =>
      _cache.setString(StorageKeys.localeCode, locale.languageCode);
}
