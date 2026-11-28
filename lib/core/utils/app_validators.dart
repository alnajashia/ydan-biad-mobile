class AppValidators {
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return "أدخل البريد الالكتروني";
    }
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    if (!emailRegex.hasMatch(value)) {
      return "صيغة البريد الالكتروني غير صحيحة";
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return "أدخل كلمة المرور";
    }
    if (value.length < 6) {
      return "كلمة المرور يجب أن تكون 6 أحرف على الأقل";
    }
    return null;
  }

  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'أدخل اسم المستخدم';
    }
    return null;
  }
  static String? validateNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'أدخل اسم المستخدم';
    }
    return null;
  }
}
