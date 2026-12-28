import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../utils/arabic_count.dart';

/// Shortcuts so feature code reads `context.colors.primary`,
/// `context.textTheme.titleLarge`, `context.isDark` …
extension ContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// The generated localizations for the active locale:
  /// `context.l10n.loginTitle`.
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Count label in the UI language — Arabic follows Ahmed's
  /// rule (عميل واحد / عميلان / 4 عملاء / 11 عميلاً) through
  /// [ArabicCount]; English is the plain plural. Every
  /// «عدد + اسم» label goes through here, never a raw
  /// '$n طرود' interpolation.
  String countLabel(
    int count,
    ArabicNoun noun, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => ArabicCount.formatForLocale(
    count,
    noun,
    Localizations.localeOf(this).languageCode,
    grammaticalCase: grammaticalCase,
  );
  Size get screenSize => MediaQuery.sizeOf(this);
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;
  EdgeInsets get viewPadding => MediaQuery.viewPaddingOf(this);

  void showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(this).colorScheme.error : null,
        ),
      );
  }

  Future<void> showAppDialog(Widget dialog) =>
      showDialog<void>(context: this, builder: (_) => dialog);
}
