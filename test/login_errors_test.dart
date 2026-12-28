import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/errors/dio_error_mapper.dart';
import 'package:ydan_biad/core/errors/error_messages.dart';
import 'package:ydan_biad/core/errors/error_model.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/errors/failure_mapper.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/network/interceptors/auth_interceptor.dart';
import 'package:ydan_biad/core/network/session_guard.dart';
import 'package:ydan_biad/core/storage/cache_helper.dart';
import 'package:ydan_biad/core/storage/token_storage.dart';
import 'package:ydan_biad/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:ydan_biad/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ydan_biad/features/auth/data/repositories/auth_repository_impl.dart';

ValidationException _validation422(String phoneMessage) => ValidationException(
  ErrorModel(
    statusCode: 422,
    message: phoneMessage,
    fieldErrors: {
      'phone': [phoneMessage],
    },
  ),
);

/// Transport whose POST /login always throws the canned error.
class _ThrowingApiClient implements ApiClient {
  _ThrowingApiClient(this.error);
  final Object error;

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async => throw error;

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => throw error;

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => throw error;

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => throw error;

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => throw error;

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async => throw UnimplementedError('putFileToPresignedUrl');

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => throw error;
}

class _CapturingAdapter implements HttpClientAdapter {
  RequestOptions? captured;
  int statusCode = 200;
  String body = '{}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    captured = options;
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    ErrorMessageLocale.languageCode = 'ar';
    SessionGuard.reset();
    SessionGuard.onAccountSuspended = null;
    // In-memory secure storage so the auth interceptor can read
    // (and clear) tokens without the OS keystore plugin.
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() => ErrorMessageLocale.languageCode = 'ar');

  group('login errors — Arabic UI', () {
    test('backend Arabic generic credentials message is shown as-is', () {
      final failure = mapLoginExceptionToFailure(
        _validation422('رقم الهاتف أو كلمة المرور غير صحيحة.'),
      );
      expect(failure.message, 'رقم الهاتف أو كلمة المرور غير صحيحة.');
      // One banner message, never pinned to the phone field alone.
      expect(failure.fieldErrors, isEmpty);
    });

    test('English wrong-credentials becomes the single Arabic generic', () {
      for (final english in [
        'The provided credentials are incorrect.',
        'Invalid credentials.',
        'The password is incorrect.',
      ]) {
        final failure = mapLoginExceptionToFailure(_validation422(english));
        expect(failure.message, 'رقم الهاتف أو كلمة المرور غير صحيحة');
        expect(failure.fieldErrors, isEmpty);
      }
    });

    test('a login 401 is the generic credentials message', () {
      final failure = mapLoginExceptionToFailure(
        UnauthorizedException(
          const ErrorModel(statusCode: 401, message: 'Unauthenticated.'),
        ),
      );
      expect(failure.message, 'رقم الهاتف أو كلمة المرور غير صحيحة');
    });

    test('suspended account: backend Arabic as-is', () {
      final failure = mapLoginExceptionToFailure(
        _validation422('حسابك موقوف. تواصل مع الإدارة.'),
      );
      expect(failure.message, 'حسابك موقوف. تواصل مع الإدارة.');
      expect(failure.fieldErrors, isEmpty);
    });

    test('suspended account: English backend gets the Arabic fallback', () {
      for (final english in [
        'Your account is suspended. Please contact the administration.',
        'This account is not active.',
      ]) {
        final failure = mapLoginExceptionToFailure(_validation422(english));
        expect(failure.message, 'حسابك موقوف، تواصل مع مدير النظام');
      }
      final forbidden = mapLoginExceptionToFailure(
        ForbiddenException(
          const ErrorModel(
            statusCode: 403,
            message: 'This account is not active.',
          ),
        ),
      );
      expect(forbidden.message, 'حسابك موقوف، تواصل مع مدير النظام');
    });

    test('pending activation: backend Arabic as-is, English translated', () {
      const arabic =
          'حسابك بانتظار تأكيد مدير النظام. سنعلمك برسالة عند تأكيده، ثم يمكنك تسجيل الدخول.';
      expect(
        mapLoginExceptionToFailure(_validation422(arabic)).message,
        arabic,
      );
      expect(
        mapLoginExceptionToFailure(
          _validation422(
            'Your account is awaiting admin confirmation. We will '
            'notify you once it is confirmed, then you can log in.',
          ),
        ).message,
        arabic,
      );
    });

    test('network and timeout errors are Arabic', () {
      expect(
        mapLoginExceptionToFailure(const NoInternetException()).message,
        'لا يوجد اتصال بالإنترنت، تحقق من الشبكة وحاول مجدداً.',
      );
      expect(
        mapLoginExceptionToFailure(const RequestTimeoutException()).message,
        'انتهت مهلة الاتصال بالخادم، حاول مجدداً.',
      );
    });

    test('English validation field errors become Arabic field texts', () {
      final failure = mapLoginExceptionToFailure(
        ValidationException(
          const ErrorModel(
            statusCode: 422,
            message: 'The given data was invalid.',
            fieldErrors: {
              'phone': ['The phone field is required.'],
              'password': ['The password field is required.'],
            },
          ),
        ),
      );
      expect(failure.firstErrorFor('phone'), 'رقم الهاتف مطلوب');
      expect(failure.firstErrorFor('password'), 'كلمة المرور مطلوبة');
      expect(failure.message, isNot(contains('The')));
    });

    test(
      'repository login maps a thrown English 422 to Arabic generic',
      () async {
        SharedPreferences.setMockInitialValues({});
        final cache = await CacheHelper.create();
        final repo = AuthRepositoryImpl(
          AuthRemoteDataSource(
            _ThrowingApiClient(
              _validation422('The provided credentials are incorrect.'),
            ),
          ),
          AuthLocalDataSource(
            TokenStorage(const FlutterSecureStorage()),
            cache,
          ),
        );
        final result = await repo.login(
          phone: '777123456',
          password: 'wrong-password',
        );
        expect(
          result.failureOrNull?.message,
          'رقم الهاتف أو كلمة المرور غير صحيحة',
        );
        expect(result.failureOrNull?.fieldErrors, isEmpty);
      },
    );
  });

  group('shared API errors — Arabic UI never shows raw English', () {
    test('English server error becomes the Arabic fallback', () {
      final failure = mapExceptionToFailure(
        ServerException(
          const ErrorModel(statusCode: 500, message: 'Server Error'),
        ),
      );
      expect(
        failure.message,
        'حدث خطأ غير متوقع في الخادم، انتظر قليلاً ثم حاول مجدداً، وإن تكرر تواصل مع الإدارة.',
      );
    });

    test('502/503/504 is service unavailable, never raw HTML', () {
      for (final status in [502, 503, 504]) {
        final options = RequestOptions(path: '/auth/phone/send-code');
        final mapped = mapDioError(
          DioException(
            requestOptions: options,
            response: Response<dynamic>(
              requestOptions: options,
              statusCode: status,
              data: '<html><body>Bad Gateway</body></html>',
            ),
            type: DioExceptionType.badResponse,
          ),
        );
        expect(mapped, isA<ServiceUnavailableException>());
        expect(
          mapExceptionToFailure(mapped).message,
          'الخادم غير متاح مؤقتاً (قيد الصيانة أو إعادة التشغيل)، حاول مجدداً بعد قليل.',
        );
      }
    });

    test('backend Arabic message is shown as-is', () {
      final failure = mapExceptionToFailure(
        ForbiddenException(
          const ErrorModel(
            statusCode: 403,
            message: 'حسابك موقوف. تواصل مع الإدارة.',
          ),
        ),
      );
      expect(failure.message, 'حسابك موقوف. تواصل مع الإدارة.');
    });

    test('throttling shows the exact wait in plain Arabic', () {
      final failure = mapExceptionToFailure(
        TooManyRequestsException(
          const ErrorModel(
            statusCode: 429,
            message: 'Too Many Attempts.',
            retryAfterSeconds: 37,
          ),
        ),
      );
      expect(
        failure.message,
        'تم إيقاف المحاولات مؤقتاً لحماية حسابك. حاول بعد 37 ثانيةً',
      );
      expect(failure.retryAfterSeconds, 37);

      final longWait = mapExceptionToFailure(
        TooManyRequestsException(
          const ErrorModel(
            statusCode: 429,
            message: 'Too Many Attempts.',
            retryAfterSeconds: 125,
          ),
        ),
      );
      expect(longWait.message, contains('دقيقتين و5 ثوانٍ'));
    });

    test('Retry-After header is read when the body has no wait', () {
      final model = ErrorModel.fromResponse(
        429,
        {'message': 'Too Many Attempts.'},
        headers: {
          'retry-after': ['45'],
        },
      );
      expect(model.retryAfterSeconds, 45);
    });

    test('session expiry and throttling are Arabic', () {
      expect(
        mapExceptionToFailure(
          UnauthorizedException(
            const ErrorModel(statusCode: 401, message: 'Unauthenticated.'),
          ),
        ).message,
        'انتهت الجلسة، سجّل الدخول مجدداً.',
      );
      expect(
        mapExceptionToFailure(
          TooManyRequestsException(
            const ErrorModel(statusCode: 429, message: 'Too Many Attempts.'),
          ),
        ).message,
        'حاولت مرات كثيرة في وقت قصير. انتظر قليلاً ثم حاول مجدداً.',
      );
    });
  });

  group('login errors — English UI keeps English', () {
    setUp(() => ErrorMessageLocale.languageCode = 'en');

    test('backend English generic is shown as-is', () {
      final failure = mapLoginExceptionToFailure(
        _validation422('The phone number or password is incorrect.'),
      );
      expect(failure.message, 'The phone number or password is incorrect.');
      expect(failure.fieldErrors, isEmpty);
    });

    test('Arabic backend messages become English texts', () {
      expect(
        mapLoginExceptionToFailure(
          _validation422('رقم الهاتف أو كلمة المرور غير صحيحة.'),
        ).message,
        'The phone number or password is incorrect.',
      );
      expect(
        mapLoginExceptionToFailure(
          _validation422('حسابك موقوف. تواصل مع الإدارة.'),
        ).message,
        'Your account is suspended. Please contact the system administrator.',
      );
      expect(
        mapLoginExceptionToFailure(const NoInternetException()).message,
        'No internet connection. Please check your network and try again.',
      );
    });

    test('Arabic validation field errors become English field texts', () {
      final failure = mapLoginExceptionToFailure(
        ValidationException(
          const ErrorModel(
            statusCode: 422,
            message: 'البيانات المدخلة غير صحيحة.',
            fieldErrors: {
              'phone': ['رقم الهاتف مطلوب.'],
            },
          ),
        ),
      );
      expect(failure.firstErrorFor('phone'), 'Phone number is required');
    });
  });

  group('mid-session account suspension', () {
    test('detects code, English and Arabic suspended responses', () {
      bool detect(int? status, Object? data) =>
          SessionGuard.isAccountSuspendedResponse(
            statusCode: status,
            data: data,
          );
      expect(detect(403, {'code': 'account_suspended'}), isTrue);
      // Pending activation is not suspension: the account stays
      // signed in inside the disabled shell.
      expect(
        detect(403, {
          'error': {'code': 'account_not_active'},
        }),
        isFalse,
      );
      expect(detect(403, {'code': 'account_pending_activation'}), isFalse);
      expect(detect(403, {'message': 'This account is not active.'}), isFalse);
      expect(
        detect(403, {'message': 'حسابك موقوف. تواصل مع الإدارة.'}),
        isTrue,
      );
      expect(detect(403, {'message': 'هذا الحساب غير مفعّل.'}), isFalse);
      // Ordinary refusals / validation never sign the user out.
      expect(
        detect(403, {'message': 'غير مصرّح لك بتنفيذ هذه العملية.'}),
        isFalse,
      );
      expect(
        detect(422, {
          'message': 'حسابك موقوف.',
          'errors': {
            'phone': ['حسابك موقوف.'],
          },
        }),
        isFalse,
      );
      expect(detect(500, {'message': 'Server Error'}), isFalse);
    });

    test('notice text is exact Arabic, English in English UI', () {
      expect(ErrorMessages.accountSuspendedNotice, 'تم إيقاف حسابك');
      ErrorMessageLocale.languageCode = 'en';
      expect(
        ErrorMessages.accountSuspendedNotice,
        'Your account has been suspended.',
      );
    });

    test(
      'authenticated 403 suspended clears via guard once; login does not',
      () async {
        var calls = 0;
        SessionGuard.onAccountSuspended = () async => calls++;
        addTearDown(() {
          SessionGuard.onAccountSuspended = null;
          SessionGuard.reset();
        });
        final adapter = _CapturingAdapter()
          ..statusCode = 403
          ..body =
              '{"code":"account_suspended","message":"This account is suspended."}';
        final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
          ..httpClientAdapter = adapter
          ..interceptors.add(
            AuthInterceptor(TokenStorage(const FlutterSecureStorage())),
          );

        await expectLater(
          dio.get<Object?>(
            '/user',
            options: Options(headers: {'Authorization': 'Bearer token'}),
          ),
          throwsA(isA<DioException>()),
        );
        expect(calls, 1);

        // Latched: a second failing request does not re-run logout.
        await expectLater(
          dio.get<Object?>(
            '/user',
            options: Options(headers: {'Authorization': 'Bearer token'}),
          ),
          throwsA(isA<DioException>()),
        );
        expect(calls, 1);

        // Public login keeps its own handling even after re-arming.
        SessionGuard.reset();
        await expectLater(
          dio.post<Object?>(
            '/login',
            options: Options(extra: {'public': true}),
          ),
          throwsA(isA<DioException>()),
        );
        expect(calls, 1);
      },
    );
  });

  group('Accept-Language follows the UI language', () {
    Future<String?> sentLanguage() async {
      final adapter = _CapturingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AuthInterceptor(TokenStorage(const FlutterSecureStorage())),
        );
      await dio.get<Object?>(
        '/login',
        options: Options(extra: {'public': true}),
      );
      return adapter.captured?.headers['Accept-Language'] as String?;
    }

    test('Arabic UI sends ar, English UI sends en', () async {
      ErrorMessageLocale.languageCode = 'ar';
      expect(await sentLanguage(), 'ar');
      ErrorMessageLocale.languageCode = 'en';
      expect(await sentLanguage(), 'en');
    });
  });
}
