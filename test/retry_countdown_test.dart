import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/errors/error_messages.dart';
import 'package:ydan_biad/core/errors/error_model.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/errors/failure_mapper.dart';
import 'package:ydan_biad/core/errors/retry_block_store.dart';

/// The temporary attempt block (backend HTTP 429 contract:
/// `code=too_many_attempts`, `retry_after_seconds`, Arabic
/// message, `Retry-After` header): exact duration told to the
/// user in plain Arabic, counted down live, persisted per phone
/// + action so leaving/returning does not reset it.
void main() {
  group('countdown message formatting', () {
    setUp(() => ErrorMessageLocale.languageCode = 'ar');

    test('seconds under a minute, exact plain Arabic', () {
      expect(
        ErrorMessages.tooManyRequestsWait(37),
        'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 37 ثانية',
      );
      expect(
        ErrorMessages.tooManyRequestsWait(1),
        'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 1 ثانية',
      );
    });

    test('minutes and seconds, whole minutes without a zero tail', () {
      expect(
        ErrorMessages.tooManyRequestsWait(125),
        'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 2 دقيقة و5 ثانية',
      );
      expect(
        ErrorMessages.tooManyRequestsWait(60),
        'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 1 دقيقة',
      );
      expect(
        ErrorMessages.tooManyRequestsWait(900),
        'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 15 دقيقة',
      );
    });

    test('english UI gets the same plain wording in English', () {
      ErrorMessageLocale.languageCode = 'en';
      expect(
        ErrorMessages.tooManyRequestsWait(37),
        'Attempts are temporarily paused to protect your account. '
        'Try again in 37 seconds.',
      );
      expect(
        ErrorMessages.tooManyRequestsWait(125),
        contains('2 min 5 sec'),
      );
    });
  });

  group('429 contract parsing', () {
    setUp(() => ErrorMessageLocale.languageCode = 'ar');

    test('body retry_after_seconds wins over the header', () {
      final model = ErrorModel.fromResponse(
        429,
        {
          'code': 'too_many_attempts',
          'message':
              'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 37 ثانية',
          'retry_after_seconds': 37,
        },
        headers: {
          'retry-after': ['99'],
        },
      );
      expect(model.retryAfterSeconds, 37);
    });

    test('Retry-After header is the fallback', () {
      final model = ErrorModel.fromResponse(
        429,
        {'code': 'too_many_attempts', 'message': 'Too Many Attempts.'},
        headers: {
          'Retry-After': ['45'],
        },
      );
      expect(model.retryAfterSeconds, 45);
    });

    test('failure carries the wait for the countdown', () {
      final failure = mapExceptionToFailure(
        TooManyRequestsException(
          const ErrorModel(
            statusCode: 429,
            message: 'Too Many Attempts.',
            retryAfterSeconds: 37,
          ),
        ),
      );
      expect(failure.retryAfterSeconds, 37);
      expect(
        failure.message,
        'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 37 ثانية',
      );
    });
  });

  group('remaining seconds', () {
    test('rounds up and reaches zero exactly at the end', () {
      final now = DateTime(2026, 12, 20, 17, 0, 0);
      expect(
        RetryBlockStore.remainingSeconds(
          now.add(const Duration(milliseconds: 36500)),
          now,
        ),
        37,
      );
      expect(
        RetryBlockStore.remainingSeconds(
          now.add(const Duration(seconds: 37)),
          now,
        ),
        37,
      );
      expect(RetryBlockStore.remainingSeconds(now, now), 0);
      expect(
        RetryBlockStore.remainingSeconds(
          now.subtract(const Duration(seconds: 5)),
          now,
        ),
        0,
      );
      expect(RetryBlockStore.remainingSeconds(null, now), 0);
    });
  });

  group('persisted block per phone + action', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      RetryBlockStore.clearMemoryForTest();
    });

    test('phone formats share one key', () {
      expect(
        RetryBlockStore.keyFor('login', '+967 777 000 000'),
        RetryBlockStore.keyFor('login', '0777000000'),
      );
      expect(
        RetryBlockStore.keyFor('login', '777000000'),
        isNot(RetryBlockStore.keyFor('otp_verify', '777000000')),
      );
    });

    test('leaving and returning keeps the countdown', () async {
      await RetryBlockStore.save('login', '777000000', 37);
      // Simulate a fresh screen/process: memory gone, storage kept.
      RetryBlockStore.clearMemoryForTest();
      final until = await RetryBlockStore.load('login', '+967777000000');
      expect(until, isNotNull);
      final remaining = RetryBlockStore.remainingSeconds(until);
      expect(remaining, inInclusiveRange(36, 37));
      // Another phone / another action is not blocked.
      expect(await RetryBlockStore.load('login', '711111111'), isNull);
      expect(
        await RetryBlockStore.load('forgot_send', '777000000'),
        isNull,
      );
    });

    test('expired blocks are cleared on load', () async {
      final past = DateTime.now()
          .subtract(const Duration(seconds: 10))
          .millisecondsSinceEpoch;
      SharedPreferences.setMockInitialValues({
        RetryBlockStore.keyFor('login', '777000000'): past,
      });
      RetryBlockStore.clearMemoryForTest();
      expect(await RetryBlockStore.load('login', '777000000'), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.containsKey(RetryBlockStore.keyFor('login', '777000000')),
        isFalse,
      );
    });
  });
}
