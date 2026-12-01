import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/load_locale_usecase.dart';
import '../../domain/usecases/save_locale_usecase.dart';

/// Holds the active app [Locale] (ar default, en alternative).
/// Switching re-renders the whole app in the other language and
/// direction (MaterialApp follows the locale).
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._loadLocale, this._saveLocale) : super(const Locale('ar'));

  final LoadLocaleUseCase _loadLocale;
  final SaveLocaleUseCase _saveLocale;

  Future<void> load() async {
    final result = await _loadLocale(const NoParams());
    result.fold((_) {}, emit);
  }

  Future<void> setLocale(Locale locale) async {
    emit(locale);
    await _saveLocale(locale);
  }
}
