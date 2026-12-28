/// Arabic count labels — one shared formatter for every
/// «عدد + اسم» the customer sees, so 1 and 2 never read as a
/// plural («1 عملاء» / «2 عملاء» are wrong; Ahmed's rule,
/// 2026-12-28):
///
/// - 0        -> «لا عملاء»
/// - 1        -> «عميل واحد»      (feminine: «شحنة واحدة»)
/// - 2        -> «عميلان»         (feminine: «شحنتان»)
/// - 3–10     -> «4 عملاء»        (plural)
/// - 11–99    -> «11 عميلاً»      (singular accusative, تمييز العدد)
/// - 100+     -> «100 عميل»، and the cycle repeats by the last
///   two digits (103 عملاء, 111 عميلاً), matching the CLDR
///   Arabic plural categories (zero/one/two/few/many/other).
///
/// Grammatical position matters for 1 and 2 only, so callers
/// pick it explicitly:
///
/// - [ArabicCountCase.label] (default, standalone label):
///   «طرد واحد» / «طردان»
/// - [ArabicCountCase.genitive] (after قبل / بعد / من …):
///   «قبل دقيقتين» / «بعد ثانيتين»
/// - [ArabicCountCase.accusative] (object of a verb):
///   «تم استلام طرداً واحداً» / «تم استلام طردين»
///
/// English is the plain one/other plural («1 parcel» /
/// «2 parcels» / «0 parcels») via [ArabicCount.formatForLocale],
/// so a call site never branches on language itself.
enum ArabicCountCase { label, genitive, accusative }

/// The forms one countable noun needs. [accusative] is the
/// 11–99 form («عميلاً», «شحنةً»); [dualOblique] is the dual
/// after a preposition or as an object («عميلين», «شحنتين»),
/// where the label dual is «عميلان» / «شحنتان».
class ArabicNoun {
  const ArabicNoun({
    required this.singular,
    required this.dual,
    required this.dualOblique,
    required this.plural,
    required this.accusative,
    required this.englishSingular,
    required this.englishPlural,
    this.feminine = false,
  });

  final String singular;
  final String dual;
  final String dualOblique;
  final String plural;
  final String accusative;
  final String englishSingular;
  final String englishPlural;
  final bool feminine;
}

abstract final class ArabicCount {
  // The app's countable nouns. Add new ones here, never inline
  // a «$n طرود» string at a call site again.
  static const customer = ArabicNoun(
    singular: 'عميل',
    dual: 'عميلان',
    dualOblique: 'عميلين',
    plural: 'عملاء',
    accusative: 'عميلاً',
    englishSingular: 'customer',
    englishPlural: 'customers',
  );
  static const shipment = ArabicNoun(
    singular: 'شحنة',
    dual: 'شحنتان',
    dualOblique: 'شحنتين',
    plural: 'شحنات',
    accusative: 'شحنةً',
    englishSingular: 'shipment',
    englishPlural: 'shipments',
    feminine: true,
  );
  static const parcel = ArabicNoun(
    singular: 'طرد',
    dual: 'طردان',
    dualOblique: 'طردين',
    plural: 'طرود',
    accusative: 'طرداً',
    englishSingular: 'parcel',
    englishPlural: 'parcels',
  );
  static const notification = ArabicNoun(
    singular: 'إشعار',
    dual: 'إشعاران',
    dualOblique: 'إشعارين',
    plural: 'إشعارات',
    accusative: 'إشعاراً',
    englishSingular: 'notification',
    englishPlural: 'notifications',
  );
  static const branch = ArabicNoun(
    singular: 'فرع',
    dual: 'فرعان',
    dualOblique: 'فرعين',
    plural: 'فروع',
    accusative: 'فرعاً',
    englishSingular: 'branch',
    englishPlural: 'branches',
  );
  static const city = ArabicNoun(
    singular: 'مدينة',
    dual: 'مدينتان',
    dualOblique: 'مدينتين',
    plural: 'مدن',
    accusative: 'مدينةً',
    englishSingular: 'city',
    englishPlural: 'cities',
    feminine: true,
  );
  static const district = ArabicNoun(
    singular: 'مديرية',
    dual: 'مديريتان',
    dualOblique: 'مديريتين',
    plural: 'مديريات',
    accusative: 'مديريةً',
    englishSingular: 'district',
    englishPlural: 'districts',
    feminine: true,
  );
  static const attempt = ArabicNoun(
    singular: 'محاولة',
    dual: 'محاولتان',
    dualOblique: 'محاولتين',
    plural: 'محاولات',
    accusative: 'محاولةً',
    englishSingular: 'attempt',
    englishPlural: 'attempts',
    feminine: true,
  );
  static const item = ArabicNoun(
    singular: 'عنصر',
    dual: 'عنصران',
    dualOblique: 'عنصرين',
    plural: 'عناصر',
    accusative: 'عنصراً',
    englishSingular: 'item',
    englishPlural: 'items',
  );
  static const digit = ArabicNoun(
    singular: 'رقم',
    dual: 'رقمان',
    dualOblique: 'رقمين',
    plural: 'أرقام',
    accusative: 'رقماً',
    englishSingular: 'digit',
    englishPlural: 'digits',
  );
  static const second = ArabicNoun(
    singular: 'ثانية',
    dual: 'ثانيتان',
    dualOblique: 'ثانيتين',
    plural: 'ثوانٍ',
    accusative: 'ثانيةً',
    englishSingular: 'second',
    englishPlural: 'seconds',
    feminine: true,
  );
  static const minute = ArabicNoun(
    singular: 'دقيقة',
    dual: 'دقيقتان',
    dualOblique: 'دقيقتين',
    plural: 'دقائق',
    accusative: 'دقيقةً',
    englishSingular: 'minute',
    englishPlural: 'minutes',
    feminine: true,
  );
  static const hour = ArabicNoun(
    singular: 'ساعة',
    dual: 'ساعتان',
    dualOblique: 'ساعتين',
    plural: 'ساعات',
    accusative: 'ساعةً',
    englishSingular: 'hour',
    englishPlural: 'hours',
    feminine: true,
  );
  static const day = ArabicNoun(
    singular: 'يوم',
    dual: 'يومان',
    dualOblique: 'يومين',
    plural: 'أيام',
    accusative: 'يوماً',
    englishSingular: 'day',
    englishPlural: 'days',
  );
  static const message = ArabicNoun(
    singular: 'رسالة',
    dual: 'رسالتان',
    dualOblique: 'رسالتين',
    plural: 'رسائل',
    accusative: 'رسالةً',
    englishSingular: 'message',
    englishPlural: 'messages',
    feminine: true,
  );
  static const result = ArabicNoun(
    singular: 'نتيجة',
    dual: 'نتيجتان',
    dualOblique: 'نتيجتين',
    plural: 'نتائج',
    accusative: 'نتيجةً',
    englishSingular: 'result',
    englishPlural: 'results',
    feminine: true,
  );
  static const trip = ArabicNoun(
    singular: 'رحلة',
    dual: 'رحلتان',
    dualOblique: 'رحلتين',
    plural: 'رحلات',
    accusative: 'رحلةً',
    englishSingular: 'trip',
    englishPlural: 'trips',
    feminine: true,
  );

  /// The Arabic label for [count] of [noun] — see the file doc
  /// for the full rule table. A negative count is not a real
  /// count; it is shown as-is with the plural rather than
  /// silently turned into «لا …».
  static String format(
    int count,
    ArabicNoun noun, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) {
    if (count < 0) return '$count ${noun.plural}';
    if (count == 0) return 'لا ${noun.plural}';
    if (count == 1) {
      final one = noun.feminine ? 'واحدة' : 'واحد';
      return switch (grammaticalCase) {
        ArabicCountCase.accusative =>
          '${noun.accusative} ${noun.feminine ? 'واحدةً' : 'واحداً'}',
        ArabicCountCase.label ||
        ArabicCountCase.genitive => '${noun.singular} $one',
      };
    }
    if (count == 2) {
      return grammaticalCase == ArabicCountCase.label
          ? noun.dual
          : noun.dualOblique;
    }
    final lastTwo = count % 100;
    if (lastTwo >= 3 && lastTwo <= 10) return '$count ${noun.plural}';
    if (lastTwo >= 11) return '$count ${noun.accusative}';
    // 100, 101, 102, 200, … — singular, no tanwin written.
    return '$count ${noun.singular}';
  }

  /// [format] in Arabic, the plain English plural otherwise.
  /// [localeCode] is the UI language code ('ar' / 'en').
  static String formatForLocale(
    int count,
    ArabicNoun noun,
    String localeCode, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) {
    if (localeCode != 'en') {
      return format(count, noun, grammaticalCase: grammaticalCase);
    }
    return count == 1
        ? '1 ${noun.englishSingular}'
        : '$count ${noun.englishPlural}';
  }

  // Convenience wrappers for the nouns the app counts today.
  static String customers(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, customer, grammaticalCase: grammaticalCase);

  static String shipments(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, shipment, grammaticalCase: grammaticalCase);

  static String parcels(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, parcel, grammaticalCase: grammaticalCase);

  static String notifications(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, notification, grammaticalCase: grammaticalCase);

  static String branches(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, branch, grammaticalCase: grammaticalCase);

  static String attempts(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, attempt, grammaticalCase: grammaticalCase);

  static String seconds(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, second, grammaticalCase: grammaticalCase);

  static String minutes(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, minute, grammaticalCase: grammaticalCase);

  static String hours(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, hour, grammaticalCase: grammaticalCase);

  static String digits(
    int count, {
    ArabicCountCase grammaticalCase = ArabicCountCase.label,
  }) => format(count, digit, grammaticalCase: grammaticalCase);
}
