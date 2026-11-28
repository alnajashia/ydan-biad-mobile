import 'package:talker_flutter/talker_flutter.dart';

class AppLogger {
  static final talker = TalkerFlutter.init(
    settings: TalkerSettings(
      useConsoleLogs: true,
      useHistory: true,
      maxHistoryItems: 500,
    ),
  );

  static void info(String message) {
    talker.info(message);
  }

  static void debug(String message) {
    talker.debug(message);
  }

  static void error(String message, [Object? exception, StackTrace? stackTrace]) {
    talker.error(message, exception, stackTrace);
  }

  static void warning(String message) {
    talker.warning(message);
  }

  static void verbose(String message) {
    talker.verbose(message);
  }
}
