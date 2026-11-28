class UIErrorHandler {
  /// Parses a raw string error message (usually from a BLoC state) and returns
  /// a safe, user-friendly Arabic message.
  static String getArabicMessage(String rawMessage) {
    final msgLower = rawMessage.toLowerCase();

    // If it's already a clean Arabic message mapped by ExceptionMapper, return it directly.
    final arabicRegex = RegExp(r'[\u0600-\u06FF]');
    if (arabicRegex.hasMatch(rawMessage) && !msgLower.contains('exception') && !msgLower.contains('error')) {
      return rawMessage;
    }

    if (msgLower.contains('jwt') || msgLower.contains('expired')) {
      return 'انتهت الجلسة، يرجى تسجيل الدخول مرة أخرى.';
    }
    
    if (msgLower.contains('invalid login credentials')) {
      return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
    }

    if (msgLower.contains('user already registered') || msgLower.contains('duplicate')) {
      return 'هذا الحساب مسجل مسبقاً.';
    }

    if (msgLower.contains('network') || msgLower.contains('connection') || msgLower.contains('socket') || msgLower.contains('timeout')) {
      return 'خطأ في الاتصال بالشبكة، يرجى التحقق من الإنترنت.';
    }

    // Fallback generic message for any unhandled raw errors that look technical
    return 'حدث خطأ غير متوقع، يرجى المحاولة لاحقاً.';
  }
}
