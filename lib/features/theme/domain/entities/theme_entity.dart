import 'package:equatable/equatable.dart';

class ThemeEntity extends Equatable {
  final String name;
  final bool isDark;
  final bool isSystem;
  final int contentColor;
  final int bgColor;
  final int iconColor;
  final int cardColor;
  final int primaryColor;
  final int secondaryColor;

  const ThemeEntity({
    required this.name,
    required this.isDark,
    this.isSystem = false,
    required this.contentColor,
    required this.bgColor,
    required this.iconColor,
    required this.cardColor,
    required this.primaryColor,
    required this.secondaryColor,
  });
  @override
  List<Object?> get props => [
    name,
    isDark,
    isSystem,
    contentColor,
    bgColor,
    iconColor,
    cardColor,
    primaryColor,
    secondaryColor,
  ];
}
