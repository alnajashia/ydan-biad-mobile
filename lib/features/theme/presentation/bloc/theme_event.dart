import 'package:dahah/core/params/params.dart';
import 'package:equatable/equatable.dart';

abstract class ThemeEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class ThemeLoadEvent extends ThemeEvent {}

class ThemeSetEvent extends ThemeEvent {
  final ThemeEntityParam themeEntitiyParam;
  ThemeSetEvent({required this.themeEntitiyParam});

  @override
  List<Object?> get props => [themeEntitiyParam];
}

class ThemeUpdateCustomEvent extends ThemeEvent {
  final UpdateCustomThemeParam updateCustomThemeParam;
  ThemeUpdateCustomEvent({required this.updateCustomThemeParam});

  @override
  List<Object?> get props => [updateCustomThemeParam];
}
