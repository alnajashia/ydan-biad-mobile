import 'package:dahah/features/theme/domain/usecases/load_theme_usecase.dart';
import 'package:dahah/features/theme/domain/usecases/set_theme_usecase.dart';
import 'package:dahah/features/theme/domain/usecases/update_custom_theme_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'theme_event.dart';
import 'theme_state.dart';

class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  final LoadThemeUseCase loadTheme;
  final SetThemeUseCase setTheme;
  final UpdateCustomThemeUseCase updateTheme;
  ThemeBloc({
    required this.loadTheme,
    required this.setTheme,
    required this.updateTheme,
  }) : super(ThemeLoading()) {
    on<ThemeLoadEvent>(_loadTheme);
    on<ThemeSetEvent>(_setTheme);
    on<ThemeUpdateCustomEvent>(_updateCustomTheme);
    add(ThemeLoadEvent());
  }

  Future<void> _loadTheme(
    ThemeLoadEvent event,
    Emitter<ThemeState> emit,
  ) async {
    // emit(ThemeLoading());
    try {
      final theme = await loadTheme();
      emit(ThemeLoaded(theme));
    } catch (e) {
      emit(ThemeError(e.toString()));
    }
  }

  Future<void> _setTheme(ThemeSetEvent event, Emitter<ThemeState> emit) async {
    try {
      debugPrint("ThemeSetEvent received");
      final themeParam = event.themeEntitiyParam;
      // final theme = ThemeEntitiy(
      //   name: themeParam.name,
      //   isDark: themeParam.isDark,
      //   contentColor: themeParam.contentColor,
      //   bgColor: themeParam.bgColor,
      //   iconColor: themeParam.iconColor,
      //   cardColor: themeParam.cardColor,
      //   primaryColor: themeParam.primaryColor,
      //   secondaryColor: themeParam.secondaryColor,
      // );
      final theme = themeParam.theme;
      emit(ThemeLoaded(theme));
      debugPrint("ThemeLoaded emitted");
      setTheme(param: themeParam);
      // emit(ThemeLoaded(theme));
    } catch (e) {
      emit(ThemeError(e.toString()));
    }
  }

  Future<void> _updateCustomTheme(
    ThemeUpdateCustomEvent event,
    Emitter<ThemeState> emit,
  ) async {
    try {
      final theme = await updateTheme(param: event.updateCustomThemeParam);
      emit(ThemeLoaded(theme));
    } catch (e) {
      emit(ThemeError(e.toString()));
    }
  }
}
