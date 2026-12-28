import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/errors/error_messages.dart';
import 'package:ydan_biad/core/utils/app_validators.dart';
import 'package:ydan_biad/core/utils/arabic_count.dart';
import 'package:ydan_biad/l10n/app_localizations_ar.dart';
import 'package:ydan_biad/l10n/app_localizations_en.dart';

/// Ahmed's Arabic count rule (2026-12-28): 1 is «عميل واحد»,
/// 2 is «عميلان», 3+ takes the plural («4 عملاء») — never
/// «1 عملاء» / «2 عملاء» — generalized to every countable noun
/// the customer app shows, with the full Arabic number grammar
/// behind it (11–99 singular accusative, 100+ singular).
void main() {
  group('ArabicCount — the rule itself', () {
    test('customers: 0 / 1 / 2 / 3 / 4 / 10 / 11 / 100', () {
      expect(ArabicCount.customers(0), 'لا عملاء');
      expect(ArabicCount.customers(1), 'عميل واحد');
      expect(ArabicCount.customers(2), 'عميلان');
      expect(ArabicCount.customers(3), '3 عملاء');
      expect(ArabicCount.customers(4), '4 عملاء');
      expect(ArabicCount.customers(10), '10 عملاء');
      expect(ArabicCount.customers(11), '11 عميلاً');
      expect(ArabicCount.customers(99), '99 عميلاً');
      expect(ArabicCount.customers(100), '100 عميل');
      expect(ArabicCount.customers(101), '101 عميل');
      expect(ArabicCount.customers(103), '103 عملاء');
      expect(ArabicCount.customers(111), '111 عميلاً');
    });

    test('feminine nouns take واحدة and the ة dual', () {
      expect(ArabicCount.shipments(1), 'شحنة واحدة');
      expect(ArabicCount.shipments(2), 'شحنتان');
      expect(ArabicCount.shipments(4), '4 شحنات');
      expect(ArabicCount.shipments(11), '11 شحنةً');
      expect(ArabicCount.format(1, ArabicCount.city), 'مدينة واحدة');
      expect(ArabicCount.format(2, ArabicCount.city), 'مدينتان');
      expect(ArabicCount.format(5, ArabicCount.city), '5 مدن');
      expect(ArabicCount.format(1, ArabicCount.district), 'مديرية واحدة');
      expect(ArabicCount.format(2, ArabicCount.district), 'مديريتان');
      expect(ArabicCount.attempts(1), 'محاولة واحدة');
      expect(ArabicCount.attempts(2), 'محاولتان');
      expect(ArabicCount.attempts(3), '3 محاولات');
    });

    test('parcels / notifications / branches / the rest', () {
      expect(ArabicCount.parcels(0), 'لا طرود');
      expect(ArabicCount.parcels(1), 'طرد واحد');
      expect(ArabicCount.parcels(2), 'طردان');
      expect(ArabicCount.parcels(4), '4 طرود');
      expect(ArabicCount.parcels(12), '12 طرداً');
      expect(ArabicCount.notifications(1), 'إشعار واحد');
      expect(ArabicCount.notifications(2), 'إشعاران');
      expect(ArabicCount.notifications(7), '7 إشعارات');
      expect(ArabicCount.branches(1), 'فرع واحد');
      expect(ArabicCount.branches(2), 'فرعان');
      expect(ArabicCount.branches(6), '6 فروع');
      expect(ArabicCount.format(2, ArabicCount.item), 'عنصران');
      expect(ArabicCount.format(8, ArabicCount.item), '8 عناصر');
      expect(ArabicCount.format(2, ArabicCount.day), 'يومان');
      expect(ArabicCount.format(9, ArabicCount.day), '9 أيام');
      expect(ArabicCount.format(2, ArabicCount.message), 'رسالتان');
      expect(ArabicCount.format(4, ArabicCount.result), '4 نتائج');
      expect(ArabicCount.format(2, ArabicCount.trip), 'رحلتان');
    });

    test('time units: ثوانٍ / دقائق / ساعات in the 3–10 band', () {
      expect(ArabicCount.seconds(1), 'ثانية واحدة');
      expect(ArabicCount.seconds(2), 'ثانيتان');
      expect(ArabicCount.seconds(5), '5 ثوانٍ');
      expect(ArabicCount.seconds(37), '37 ثانيةً');
      expect(ArabicCount.minutes(1), 'دقيقة واحدة');
      expect(ArabicCount.minutes(2), 'دقيقتان');
      expect(ArabicCount.minutes(5), '5 دقائق');
      expect(ArabicCount.minutes(15), '15 دقيقةً');
      expect(ArabicCount.hours(1), 'ساعة واحدة');
      expect(ArabicCount.hours(2), 'ساعتان');
      expect(ArabicCount.hours(3), '3 ساعات');
    });

    test('genitive after قبل / بعد / من, accusative as object', () {
      const gen = ArabicCountCase.genitive;
      const acc = ArabicCountCase.accusative;
      expect(ArabicCount.minutes(1, grammaticalCase: gen), 'دقيقة واحدة');
      expect(ArabicCount.minutes(2, grammaticalCase: gen), 'دقيقتين');
      expect(ArabicCount.seconds(2, grammaticalCase: gen), 'ثانيتين');
      expect(ArabicCount.hours(2, grammaticalCase: gen), 'ساعتين');
      expect(ArabicCount.digits(6, grammaticalCase: gen), '6 أرقام');
      expect(ArabicCount.parcels(1, grammaticalCase: acc), 'طرداً واحداً');
      expect(ArabicCount.parcels(2, grammaticalCase: acc), 'طردين');
      expect(ArabicCount.parcels(4, grammaticalCase: acc), '4 طرود');
      expect(ArabicCount.shipments(1, grammaticalCase: acc), 'شحنةً واحدةً');
    });

    test('english is the plain one/other plural', () {
      expect(
        ArabicCount.formatForLocale(0, ArabicCount.parcel, 'en'),
        '0 parcels',
      );
      expect(
        ArabicCount.formatForLocale(1, ArabicCount.parcel, 'en'),
        '1 parcel',
      );
      expect(
        ArabicCount.formatForLocale(2, ArabicCount.parcel, 'en'),
        '2 parcels',
      );
      expect(
        ArabicCount.formatForLocale(1, ArabicCount.customer, 'ar'),
        'عميل واحد',
      );
    });
  });

  group('swept call sites speak the rule', () {
    test('retry countdown: بعد ثانية واحدة / دقيقتين / 37 ثانيةً', () {
      ErrorMessageLocale.languageCode = 'ar';
      expect(
        ErrorMessages.tooManyRequestsWait(1),
        contains('حاول بعد ثانية واحدة'),
      );
      expect(
        ErrorMessages.tooManyRequestsWait(2),
        contains('حاول بعد ثانيتين'),
      );
      expect(
        ErrorMessages.tooManyRequestsWait(37),
        contains('حاول بعد 37 ثانيةً'),
      );
      expect(
        ErrorMessages.tooManyRequestsWait(60),
        contains('حاول بعد دقيقة واحدة'),
      );
      expect(
        ErrorMessages.tooManyRequestsWait(120),
        contains('حاول بعد دقيقتين'),
      );
      expect(
        ErrorMessages.tooManyRequestsWait(125),
        contains('حاول بعد دقيقتين و5 ثوانٍ'),
      );
      ErrorMessageLocale.languageCode = 'en';
      expect(ErrorMessages.tooManyRequestsWait(1), contains('in 1 second.'));
      ErrorMessageLocale.languageCode = 'ar';
    });

    test('otp validator counts digits by the rule', () {
      AppValidators.locale = 'ar';
      expect(AppValidators.otp('12', length: 6), contains('من 6 أرقام'));
      expect(AppValidators.otp('12', length: 1), contains('من رقم واحد'));
      expect(AppValidators.otp('12', length: 2), isNull);
      expect(AppValidators.otp('1', length: 2), contains('من رقمين'));
    });

    test('received/delivered headlines embed the formatted label', () {
      final ar = AppLocalizationsAr();
      String label(int n) =>
          ArabicCount.parcels(n, grammaticalCase: ArabicCountCase.accusative);
      expect(ar.receivedHeadline(label(1)), 'تم استلام طرداً واحداً من العميل');
      expect(ar.receivedHeadline(label(2)), 'تم استلام طردين من العميل');
      expect(ar.receivedHeadline(label(4)), 'تم استلام 4 طرود من العميل');
      expect(ar.deliveredHeadline(label(2)), 'تم تسليم طردين للموصل');
      expect(
        ar.phoneAttemptsLeft(ArabicCount.attempts(1)),
        'المحاولات المتبقية: محاولة واحدة',
      );
      expect(
        ar.phoneAttemptsLeft(ArabicCount.attempts(2)),
        'المحاولات المتبقية: محاولتان',
      );

      final en = AppLocalizationsEn();
      expect(
        en.receivedHeadline(
          ArabicCount.formatForLocale(1, ArabicCount.parcel, 'en'),
        ),
        'Received 1 parcel from the customer',
      );
    });
  });
}
