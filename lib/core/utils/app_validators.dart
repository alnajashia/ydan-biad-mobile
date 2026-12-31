import '../services/reference_payload.dart';
import 'arabic_count.dart';

/// Form validators matching the backend rules of ydan-biad
/// (phone is the identity; Yemeni numbers are 9 digits starting
/// with 7 after normalizing +967 / leading 0). Messages follow
/// [locale] — Arabic by default; the app sets it from the locale
/// feature so validation speaks the UI's language.
abstract final class AppValidators {
  static String locale = 'ar';
  static String _t(String ar, String en) => locale == 'en' ? en : ar;

  static String? required(String? value, {String? field}) {
    final f = field ?? _t('هذا الحقل', 'This field');
    if (value == null || value.trim().isEmpty) {
      return _t('$f مطلوب', '$f is required');
    }
    return null;
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return _t('أدخل الاسم الكامل', 'Enter the full name');
    if (v.length < 3) return _t('الاسم قصير جداً', 'The name is too short');
    if (v.length > 255) {
      return _t(
        'الاسم أطول من الحد المسموح (255 حرفاً)',
        'The name exceeds the allowed limit (255 characters)',
      );
    }
    return null;
  }

  static String? identityNumber(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return _t('أدخل رقم الهوية', 'Enter the ID number');
    if (v.length > 100) {
      return _t(
        'رقم الهوية أطول من الحد المسموح (100 حرف)',
        'The ID number exceeds the allowed limit (100 characters)',
      );
    }
    return null;
  }

  /// Backend rule for identity images: image, max 5120 KB,
  /// mimes png/jpg/jpeg/webp. [sizeBytes] is the picked file's size.
  static String? identityImage({
    required String? fileName,
    required int? sizeBytes,
  }) {
    if (fileName == null || sizeBytes == null) {
      return _t('صورة الهوية مطلوبة', 'The ID photo is required');
    }
    final ext = fileName.split('.').last.toLowerCase();
    if (!{'png', 'jpg', 'jpeg', 'webp'}.contains(ext)) {
      return _t(
        'صيغة الصورة غير مدعومة (png أو jpg أو webp فقط)',
        'Unsupported image format (png, jpg or webp only)',
      );
    }
    if (sizeBytes > 5120 * 1024) {
      return _t(
        'حجم الصورة أكبر من 5 ميجابايت',
        'The image is larger than 5 MB',
      );
    }
    return null;
  }

  /// Normalizes a Yemeni phone to its canonical 9-digit form, or
  /// returns null when it cannot be a valid local number.
  static String? normalizeYemeniPhone(String input) {
    var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00967')) digits = digits.substring(5);
    if (digits.startsWith('967')) digits = digits.substring(3);
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length != 9 || !digits.startsWith('7')) return null;
    return digits;
  }

  /// Exact plain cause for a bad phone number — never a generic
  /// "invalid" and never naming the country (the system is local
  /// by definition).
  static String? yemeniPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return _t('أدخل رقم الهاتف', 'Enter the phone number');
    }
    var digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00967')) digits = digits.substring(5);
    if (digits.startsWith('967')) digits = digits.substring(3);
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length < 9) {
      return _t(
        'رقم الهاتف ناقص، يجب أن يكون 9 أرقام',
        'The phone number is incomplete; it must be 9 digits',
      );
    }
    if (digits.length > 9) {
      return _t(
        'رقم الهاتف أطول من 9 أرقام',
        'The phone number is longer than 9 digits',
      );
    }
    if (!digits.startsWith('7')) {
      return _t(
        'رقم الهاتف يجب أن يبدأ بـ 7',
        'The phone number must start with 7',
      );
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return _t('أدخل كلمة المرور', 'Enter the password');
    }
    // Minimum length from the reference payload limits
    // (cached offline; built-in fallback 8 = backend rule).
    final min = ReferenceStore.current.limits.passwordMin;
    if (value.length < min) {
      return _t(
        'كلمة المرور يجب أن تكون $min أحرف على الأقل',
        'The password must be at least $min characters',
      );
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) {
      return _t('أكّد كلمة المرور', 'Confirm the password');
    }
    if (value != original) {
      return _t('كلمتا المرور غير متطابقتين', 'The passwords do not match');
    }
    return null;
  }

  static String? otp(String? value, {int length = 6}) {
    if (value == null || value.trim().length != length) {
      return _t(
        'أدخل رمز التحقق المكوّن من ${ArabicCount.digits(length, grammaticalCase: ArabicCountCase.genitive)}',
        'Enter the $length-digit verification code',
      );
    }
    if (!RegExp(r'^\d+$').hasMatch(value.trim())) {
      return _t('الرمز أرقام فقط', 'The code must be digits only');
    }
    return null;
  }

  static String? positiveNumber(String? value, {String? field}) {
    final f = field ?? _t('القيمة', 'The value');
    if (value == null || value.trim().isEmpty) {
      return _t('$f مطلوبة', '$f is required');
    }
    final n = num.tryParse(value.trim());
    if (n == null || n <= 0) {
      return _t(
        '$f يجب أن تكون رقماً أكبر من صفر',
        '$f must be a number greater than zero',
      );
    }
    return null;
  }
}
