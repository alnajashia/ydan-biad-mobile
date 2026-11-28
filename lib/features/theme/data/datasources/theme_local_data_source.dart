import 'dart:convert';

import 'package:dahah/core/constants/cache_keys.dart';
import 'package:dahah/core/databases/cache/cache_helper.dart';
import 'package:dahah/core/errors/exceptions.dart';
import 'package:dahah/features/theme/data/models/theme_model.dart';

class ThemeLocalDataSource {
  final CacheHelper cache;
  ThemeLocalDataSource({required this.cache});

  Future<void> cacheTheme(ThemeModel? themeToCache) async {
    if (themeToCache != null) {
      await cache.saveData(key: CacheKeys.cashTheme, value: jsonEncode(themeToCache.toJson()));
    } else {
      throw CacheException(message: 'Theme is not cached');
    }
  }

  Future<ThemeModel> getTheme() {
    final jsonString = cache.getDataString(key: CacheKeys.cashTheme);

    if (jsonString != null) {
      return Future.value(ThemeModel.fromJson(jsonDecode(jsonString)));
    } else {
      throw CacheException(message: 'Theme is not found');
    }
  }
}
