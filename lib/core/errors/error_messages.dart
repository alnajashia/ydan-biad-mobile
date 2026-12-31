import '../utils/arabic_count.dart';

/// UI-language holder and localized texts for API / login errors.
///
/// Arabic is the default UI language; the app shell sets
/// [ErrorMessageLocale.languageCode] whenever the locale changes
/// (the driver app is Arabic-only, so it simply keeps the default).
/// The same value is sent as `Accept-Language` so the backend
/// answers in the UI's language, and it decides here whether a
/// backend message may be shown as-is: a message written in the
/// other language is NEVER shown raw — a localized fallback is
/// used instead.
abstract final class ErrorMessageLocale {
  static String languageCode = 'ar';

  static bool get isEnglish => languageCode == 'en';

  static String pick(String arabic, String english) =>
      isEnglish ? english : arabic;
}

/// Display-ready error texts in the current UI language.
abstract final class ErrorMessages {
  /// One generic message for a wrong phone OR a wrong password —
  /// it never reveals which one failed (anti-enumeration).
  static String get invalidCredentials => ErrorMessageLocale.pick(
    'رقم الهاتف أو كلمة المرور غير صحيحة',
    'The phone number or password is incorrect.',
  );

  static String get accountSuspended => ErrorMessageLocale.pick(
    'حسابك موقوف، تواصل مع مدير النظام',
    'Your account is suspended. Please contact the system administrator.',
  );

  static String get accountPendingActivation => ErrorMessageLocale.pick(
    'حسابك بانتظار تأكيد مدير النظام. سنعلمك برسالة عند تأكيده، ثم يمكنك تسجيل الدخول.',
    'Your account is awaiting admin confirmation. We will notify you '
        'once it is confirmed, then you can log in.',
  );

  static String get accountNotActive => ErrorMessageLocale.pick(
    'حسابك غير مفعّل بعد. تواصل مع الإدارة لتفعيل الحساب.',
    'Your account is not active yet. Please contact the administration '
        'to activate it.',
  );

  /// Shown on the login screen when the account is suspended
  /// mid-session and the app signs the user out immediately.
  static String get accountSuspendedNotice => ErrorMessageLocale.pick(
    'تم إيقاف حسابك',
    'Your account has been suspended.',
  );

  static String get sessionExpired => ErrorMessageLocale.pick(
    'انتهت الجلسة، سجّل الدخول مجدداً.',
    'Your session has expired. Please log in again.',
  );

  static String get forbidden => ErrorMessageLocale.pick(
    'غير مصرّح لك بتنفيذ هذه العملية.',
    'You are not authorized to perform this action.',
  );

  static String get notFound => ErrorMessageLocale.pick(
    'العنصر المطلوب غير موجود.',
    'The requested item was not found.',
  );

  static String get conflict => ErrorMessageLocale.pick(
    'حدث تعارض في البيانات، حدّث الصفحة وحاول مجدداً.',
    'A data conflict occurred. Please refresh and try again.',
  );

  static String get tooManyRequests => ErrorMessageLocale.pick(
    'حاولت مرات كثيرة في وقت قصير. انتظر قليلاً ثم حاول مجدداً.',
    'Too many attempts in a short time. Please wait a little and try again.',
  );

  /// The exact wait the backend asked for, in plain words a
  /// non-programmer understands: seconds, or minutes + seconds.
  /// Screens re-render this every second as a live countdown.
  static String tooManyRequestsWait(int seconds) {
    final wait = seconds < 1 ? 1 : seconds;
    if (ErrorMessageLocale.isEnglish) {
      final when = wait < 60
          ? ArabicCount.formatForLocale(wait, ArabicCount.second, 'en')
          : wait % 60 == 0
          ? '${wait ~/ 60} min'
          : '${wait ~/ 60} min ${wait % 60} sec';
      return 'Attempts are temporarily paused to protect your '
          'account. Try again in $when.';
    }
    // «حاول بعد …» — genitive after بعد: بعد ثانية واحدة /
    // بعد ثانيتين / بعد 5 ثوانٍ / بعد 37 ثانيةً, never
    // «بعد 1 ثانية» or «بعد 2 دقيقة».
    final when = wait < 60
        ? ArabicCount.seconds(wait, grammaticalCase: ArabicCountCase.genitive)
        : wait % 60 == 0
        ? ArabicCount.minutes(
            wait ~/ 60,
            grammaticalCase: ArabicCountCase.genitive,
          )
        : '${ArabicCount.minutes(wait ~/ 60, grammaticalCase: ArabicCountCase.genitive)}'
              ' و${ArabicCount.seconds(wait % 60, grammaticalCase: ArabicCountCase.genitive)}';
    return 'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد $when';
  }

  /// The number already has an account: registration with it is
  /// impossible, so say exactly that and what to do instead.
  static String get phoneAlreadyRegistered => ErrorMessageLocale.pick(
    'رقم الهاتف مسجل مسبقاً، لا يمكنك إنشاء حساب جديد به. سجّل الدخول أو استخدم رقماً آخر.',
    'This phone number is already registered. You cannot create a new account with it. Log in or use another number.',
  );

  static String get identityAlreadyRegistered => ErrorMessageLocale.pick(
    'رقم الهوية مسجل مسبقاً، لا يمكنك إنشاء حساب جديد به. تحقق من الرقم أو سجّل الدخول.',
    'This identity number is already registered. You cannot create a new account with it. Check the number or log in.',
  );

  static String get phoneCodeWrong => ErrorMessageLocale.pick(
    'رمز التحقق غير صحيح، تحقق من الرمز المدخل وحاول مجدداً.',
    'The verification code is incorrect. Check the code you entered and try again.',
  );

  static String get phoneCodeExpired => ErrorMessageLocale.pick(
    'انتهت صلاحية رمز التحقق، اطلب رمزاً جديداً ثم أدخله.',
    'The verification code has expired. Request a new code and enter it.',
  );

  static String get phoneCodeLocked => ErrorMessageLocale.pick(
    'تجاوزت عدد محاولات إدخال الرمز المسموح، اطلب رمزاً جديداً ثم حاول مجدداً.',
    'Too many incorrect code attempts. Request a new code and try again.',
  );

  static String get phoneNotVerified => ErrorMessageLocale.pick(
    'لم يتم تأكيد رقم الهاتف بعد، اطلب رمز التحقق وأدخله ثم أكمل إنشاء الحساب.',
    'The phone number has not been verified yet. Request the verification code, enter it, then complete registration.',
  );

  static String get identityImageTooLarge => ErrorMessageLocale.pick(
    'صورة الهوية كبيرة جداً، اختر صورة أصغر وحاول مجدداً.',
    'The identity image is too large. Choose a smaller image and try again.',
  );

  static String get identityImageUploadFailed => ErrorMessageLocale.pick(
    'تعذر حفظ صورة الهوية، تحقق من الصورة والاتصال ثم حاول مجدداً.',
    'The identity image could not be saved. Check the image and your connection, then try again.',
  );

  /// Ahmed's same-district rule (2026-12-27), exact approved
  /// wording: the delivery branch may not sit in the pickup
  /// district itself.
  static String get sameDistrictDeliveryBranch => ErrorMessageLocale.pick(
    'فرع التسليم في مديرية الإرسال نفسها، اختر فرعاً في مديرية أخرى',
    'The delivery branch is in the pickup district itself; '
        'choose a branch in another district.',
  );

  static String get validation => ErrorMessageLocale.pick(
    'البيانات المدخلة غير صحيحة، راجع الحقول وحاول مجدداً.',
    'The data you entered is invalid. Please check the fields and try again.',
  );

  static String get server => ErrorMessageLocale.pick(
    'حدث خطأ غير متوقع، انتظر قليلاً ثم حاول مجدداً، وإن تكرر تواصل مع الإدارة.',
    'An unexpected error occurred. Wait a moment and try again; if it repeats, contact the administration.',
  );

  static String get serviceUnavailable => ErrorMessageLocale.pick(
    'الخدمة غير متاحة مؤقتاً، حاول مجدداً بعد قليل.',
    'The service is temporarily unavailable. Please try again shortly.',
  );

  /// Mutations are online-only (never queued): offline, the
  /// exact plain reason is shown and nothing is sent.
  static String get network =>
      ErrorMessageLocale.pick('غير متصل بالإنترنت', 'No internet connection');

  static String get timeout => ErrorMessageLocale.pick(
    'انتهت مهلة الاتصال، حاول مجدداً.',
    'The connection timed out. Please try again.',
  );

  static String get cancelled =>
      ErrorMessageLocale.pick('تم إلغاء الطلب.', 'The request was cancelled.');

  static String get cache => ErrorMessageLocale.pick(
    'حدث خطأ في التخزين المحلي.',
    'A local storage error occurred.',
  );

  static String get unexpected => ErrorMessageLocale.pick(
    'حدث خطأ غير متوقع، حاول مجدداً.',
    'An unexpected error occurred. Please try again.',
  );

  static final RegExp _arabic = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]',
  );
  static final RegExp _latin = RegExp(r'[A-Za-z]');

  static bool hasArabic(String text) => _arabic.hasMatch(text);

  /// Plain customer wording for text that arrives from outside
  /// the app (error messages, FAQ, terms): internal mentions —
  /// server, database, price table — never reach the customer
  /// (Ahmed, 2026-12-29). Meaning is kept, only the internal
  /// noun is swapped or dropped.
  static String plainWording(String text) {
    var out = text;
    const arabic = <String, String>{
      'جدول الأسعار': 'أسعار النقل بين الفرعين',
      'من قاعدة البيانات': '',
      'في قاعدة البيانات': '',
      'قاعدة البيانات': 'بياناتنا',
      'بالخادم': 'بالخدمة',
      'الخادم': 'الخدمة',
      'الجدول': 'القائمة',
      'جدول': 'قائمة',
    };
    arabic.forEach((from, to) => out = out.replaceAll(from, to));
    const english = <String, String>{
      'price table': 'transfer prices between branches',
      'from the database': '',
      'in the database': '',
      'database': 'our records',
      'backend': 'service',
      'server': 'service',
      'table': 'list',
    };
    english.forEach(
      (from, to) =>
          out = out.replaceAll(RegExp(from, caseSensitive: false), to),
    );
    return out.replaceAll(RegExp(r' {2,}'), ' ').trim();
  }

  /// The backend [raw] message when it is written in the UI's
  /// language (shown as-is, in plain wording), otherwise null so
  /// the caller falls back to a localized text. HTML error pages
  /// never pass.
  static String? backendInUiLanguage(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty || text.startsWith('<')) return null;
    if (ErrorMessageLocale.isEnglish) {
      return (_latin.hasMatch(text) && !hasArabic(text))
          ? plainWording(text)
          : null;
    }
    return hasArabic(text) ? plainWording(text) : null;
  }

  /// Localized stand-in for a backend validation message that is
  /// written in the other language, per field.
  static String fieldFallback(String field, String rawMessage) {
    final lower = rawMessage.toLowerCase();
    final required = lower.contains('required') || rawMessage.contains('مطلوب');
    return switch (field) {
      'phone' =>
        // The pre-registration send-code refusals carry a
        // specific reason — never flatten them into «check the
        // phone number», which reads as a typo the user did
        // not make.
        (lower.contains('already registered') ||
                lower.contains('already been taken') ||
                rawMessage.contains('مسجل مسبقاً'))
            ? phoneAlreadyRegistered
            : lower.contains('wait before requesting')
            ? ErrorMessageLocale.pick(
                'انتظر قبل طلب رمز جديد',
                'Please wait before requesting a new code.',
              )
            : required
            ? ErrorMessageLocale.pick(
                'رقم الهاتف مطلوب',
                'Phone number is required',
              )
            : ErrorMessageLocale.pick(
                'تحقق من رقم الهاتف المدخل',
                'Check the phone number you entered',
              ),
      'password' ||
      'password_confirmation' ||
      'new_password' ||
      'new_password_confirmation' ||
      'current_password' =>
        required
            ? ErrorMessageLocale.pick(
                'كلمة المرور مطلوبة',
                'Password is required',
              )
            : (lower.contains('at least 8') || rawMessage.contains('8 أحرف'))
            ? ErrorMessageLocale.pick(
                'كلمة المرور قصيرة، يجب أن تكون 8 أحرف على الأقل',
                'Password is too short; it must be at least 8 characters',
              )
            : (lower.contains('confirmation') ||
                  lower.contains('does not match') ||
                  rawMessage.contains('غير متطابقتين'))
            ? ErrorMessageLocale.pick(
                'كلمتا المرور غير متطابقتين، أعد إدخالهما بنفس الشكل',
                'The passwords do not match. Enter them again identically',
              )
            : ErrorMessageLocale.pick(
                'تحقق من كلمة المرور المدخلة',
                'Check the password you entered',
              ),
      'code' || 'otp' =>
        required
            ? ErrorMessageLocale.pick(
                'رمز التحقق مطلوب',
                'Verification code is required',
              )
            : (lower.contains('expired') || rawMessage.contains('انتهت صلاحية'))
            ? phoneCodeExpired
            : (lower.contains('too many') ||
                  lower.contains('locked') ||
                  rawMessage.contains('تجاوزت عدد'))
            ? phoneCodeLocked
            : phoneCodeWrong,
      'identity_number' =>
        (lower.contains('already been taken') ||
                lower.contains('already registered') ||
                rawMessage.contains('مسجل مسبقاً'))
            ? identityAlreadyRegistered
            : required
            ? ErrorMessageLocale.pick(
                'رقم الهوية مطلوب',
                'Identity number is required',
              )
            : ErrorMessageLocale.pick(
                'تحقق من رقم الهوية المدخل',
                'Check the identity number you entered',
              ),
      'identity_front_image' || 'identity_back_image' || 'file_size' =>
        (lower.contains('greater than') ||
                lower.contains('too large') ||
                lower.contains('max'))
            ? ErrorMessageLocale.pick(
                'صورة الهوية كبيرة جداً، اختر صورة أصغر وحاول مجدداً',
                'The identity image is too large. Choose a smaller image and try again.',
              )
            : required
            ? ErrorMessageLocale.pick(
                'صورة الهوية مطلوبة',
                'Identity image is required',
              )
            : ErrorMessageLocale.pick(
                'صورة الهوية غير صالحة، اختر صورة JPG أو PNG واضحة',
                'The identity image is invalid. Choose a clear JPG or PNG image.',
              ),
      'phone_verification_token' => ErrorMessageLocale.pick(
        'انتهت صلاحية تأكيد رقم الهاتف، اطلب رمزاً جديداً وأكّد الرقم ثم حاول مجدداً',
        'Phone confirmation expired. Request a new code, confirm the number, then try again.',
      ),
      'name' || 'full_name' =>
        required
            ? ErrorMessageLocale.pick(
                'الاسم الكامل مطلوب',
                'Full name is required',
              )
            : ErrorMessageLocale.pick(
                'تحقق من الاسم الكامل المدخل',
                'Check the full name you entered',
              ),
      'gender' => ErrorMessageLocale.pick(
        'اختر الجنس',
        'Choose the gender',
      ),
      'identity_type' => ErrorMessageLocale.pick(
        'اختر نوع الهوية',
        'Choose the identity type',
      ),
      'status' => ErrorMessageLocale.pick(
        'لديك طلب قيد المراجعة حالياً، انتظر مراجعته ثم حاول مجدداً',
        'You already have a request under review; wait for its review, then try again',
      ),
      'identity_expiry_date' => ErrorMessageLocale.pick(
        'تحقق من تاريخ انتهاء الهوية المدخل',
        'Check the identity expiry date you entered',
      ),
      'receiver_branch_id' =>
        // The server's same-district refusal (and any other
        // delivery-branch refusal) is shown in plain words,
        // never as the raw field message.
        (lower.contains('same district') ||
                lower.contains('pickup district') ||
                rawMessage.contains('مديرية الإرسال') ||
                rawMessage.contains('نفس المديرية'))
            ? sameDistrictDeliveryBranch
            : required
            ? ErrorMessageLocale.pick(
                'اختر فرع التسليم',
                'Choose the delivery branch',
              )
            : ErrorMessageLocale.pick(
                'تحقق من فرع التسليم المختار، أو اختر فرعاً آخر',
                'Check the chosen delivery branch, or choose another branch',
              ),
      'city_id' || 'district_id' => ErrorMessageLocale.pick(
        'اختر المدينة والمديرية من القائمة',
        'Choose the city and district from the list',
      ),
      _ =>
        required
            ? ErrorMessageLocale.pick(
                'هذا الحقل مطلوب',
                'This field is required',
              )
            : ErrorMessageLocale.pick(
                'قيمة غير صحيحة، تحقق من هذا الحقل',
                'Invalid value, please check this field',
              ),
    };
  }
}
