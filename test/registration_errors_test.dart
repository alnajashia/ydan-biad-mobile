import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad/core/errors/error_messages.dart';
import 'package:ydan_biad/core/errors/error_model.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/errors/failure_mapper.dart';

void main() {
  setUp(() => ErrorMessageLocale.languageCode = 'ar');
  tearDown(() => ErrorMessageLocale.languageCode = 'ar');

  const duplicatePhone =
      'رقم الهاتف مسجل مسبقاً في النظام، لا يمكنك إنشاء حساب جديد به. سجّل الدخول أو استخدم رقماً آخر.';

  test('duplicate phone code shows the exact Arabic reason, not generic', () {
    // Even if the backend answered in English, the code decides.
    final model = ErrorModel.fromResponse(422, {
      'message': 'This phone number is already registered.',
      'code': 'phone_already_registered',
      'errors': {
        'phone': ['This phone number is already registered.'],
      },
    });
    expect(model.code, 'phone_already_registered');
    final failure = mapExceptionToFailure(ValidationException(model));
    expect(failure.message, duplicatePhone);
    expect(failure.code, 'phone_already_registered');
    expect(failure.firstErrorFor('phone'), duplicatePhone);
  });

  test('duplicate phone without a code still maps from the field text', () {
    for (final raw in [
      'The phone has already been taken.',
      'رقم الهاتف مسجل مسبقاً لحساب آخر.',
    ]) {
      final failure = mapExceptionToFailure(
        ValidationException(
          ErrorModel(
            statusCode: 422,
            message: raw,
            fieldErrors: {
              'phone': [raw],
            },
          ),
        ),
      );
      expect(failure.message, duplicatePhone, reason: raw);
    }
  });

  test('duplicate identity shows its exact Arabic reason', () {
    final failure = mapExceptionToFailure(
      ValidationException(
        const ErrorModel(
          statusCode: 422,
          message: 'This identity number is already registered.',
          code: 'identity_already_registered',
          fieldErrors: {
            'identity_number': ['already registered'],
          },
        ),
      ),
    );
    expect(
      failure.message,
      'رقم الهوية مسجل مسبقاً في النظام، لا يمكنك إنشاء حساب جديد به. تحقق من الرقم أو سجّل الدخول.',
    );
  });

  test('wrong, expired and locked OTP codes are distinct Arabic reasons', () {
    final cases = {
      'phone_code_wrong': 'رمز التحقق غير صحيح، تحقق من الرمز المدخل وحاول مجدداً.',
      'phone_code_expired': 'انتهت صلاحية رمز التحقق، اطلب رمزاً جديداً ثم أدخله.',
      'phone_code_locked':
          'تجاوزت عدد محاولات إدخال الرمز المسموح، اطلب رمزاً جديداً ثم حاول مجدداً.',
    };
    cases.forEach((code, expected) {
      final failure = mapExceptionToFailure(
        ValidationException(
          ErrorModel(statusCode: 422, message: 'English', code: code),
        ),
      );
      expect(failure.message, expected, reason: code);
    });
    // Older backend without codes: English field text still maps.
    final expired = mapExceptionToFailure(
      ValidationException(
        const ErrorModel(
          statusCode: 422,
          message: 'Verification code is invalid or expired.',
          fieldErrors: {
            'code': ['Verification code is invalid or expired.'],
          },
        ),
      ),
    );
    expect(expired.message, cases['phone_code_expired']);
  });

  test('unverified phone and image failures are specific', () {
    expect(
      mapExceptionToFailure(
        ValidationException(
          const ErrorModel(
            statusCode: 422,
            message: 'The phone number has not been verified.',
            code: 'phone_not_verified',
          ),
        ),
      ).message,
      'لم يتم تأكيد رقم الهاتف بعد، اطلب رمز التحقق وأدخله ثم أكمل إنشاء الحساب.',
    );
    expect(
      mapExceptionToFailure(
        ServerException(
          const ErrorModel(statusCode: 413, message: 'Payload Too Large'),
        ),
      ).message,
      'صورة الهوية كبيرة جداً، اختر صورة أصغر وحاول مجدداً.',
    );
  });

  test('English UI gets the English duplicate-phone reason', () {
    ErrorMessageLocale.languageCode = 'en';
    final failure = mapExceptionToFailure(
      ValidationException(
        const ErrorModel(
          statusCode: 422,
          message: 'رقم الهاتف مسجل مسبقاً في النظام.',
          code: 'phone_already_registered',
        ),
      ),
    );
    expect(
      failure.message,
      'This phone number is already registered. You cannot create a new account with it. Log in or use another number.',
    );
  });
}
