import 'dart:math';
import 'package:uuid/uuid.dart';

class IdGenerator {
  static final Uuid _uuid = Uuid();
  static final Random _random = Random();

  static String generate() {
    return _uuid.v4();
  }

  static String addChain({required String base, int length = 5}) {
    const chars =
        'abcdefghijklmnopqrstuvwxyz'
        'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
        '0123456789'
        '!@#\$%^&*()-_=+[]{}|;:,.<>?';

    final suffix = List.generate(
      length,
      (index) => chars[_random.nextInt(chars.length)],
    ).join();

    return '${base}_$suffix';
  }
}
