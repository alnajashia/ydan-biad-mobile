import 'package:dahah/features/theme/domain/entities/theme_entity.dart';
import 'package:equatable/equatable.dart';

abstract class ThemeState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ThemeInitial extends ThemeState {}

class ThemeLoading extends ThemeState {}

class ThemeLoaded extends ThemeState {
  final ThemeEntity theme;

  ThemeLoaded(this.theme);

  @override
  List<Object?> get props => [theme];
}

class ThemeError extends ThemeState {
  final String message;

  ThemeError(this.message);

  @override
  List<Object?> get props => [message];
}
