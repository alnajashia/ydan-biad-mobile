import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad/core/di/injection.dart';
import 'package:ydan_biad/core/errors/error_messages.dart';
import 'package:ydan_biad/core/errors/error_model.dart';
import 'package:ydan_biad/core/errors/exceptions.dart';
import 'package:ydan_biad/core/errors/failure.dart';
import 'package:ydan_biad/core/network/api_client.dart';
import 'package:ydan_biad/core/services/customer_api_service.dart';
import 'package:ydan_biad/core/utils/result.dart';
import 'package:ydan_biad/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ydan_biad/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad/features/auth/domain/entities/phone_verification.dart';
import 'package:ydan_biad/features/auth/domain/entities/registration_data.dart';
import 'package:ydan_biad/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad/features/auth/domain/usecases/send_phone_code_usecase.dart';
import 'package:ydan_biad/features/auth/domain/usecases/verify_phone_code_usecase.dart';
import 'package:ydan_biad/features/auth/presentation/cubit/phone_verification_cubit.dart';
import 'package:ydan_biad/features/shipment_lifecycle/domain/entities/shipment_draft.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/prices_screen.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/screens/shipment_wizard_screen.dart';
import 'package:ydan_biad/features/shipment_lifecycle/presentation/shipment_status_map.dart';
import 'package:ydan_biad/l10n/app_localizations.dart';
import 'package:ydan_biad/l10n/app_localizations_ar.dart';

/// Scripted transport: handlers keyed by `METHOD path`, so every
/// test runs against the repository / ApiClient boundary with no
/// network and no sample data.
class FakeApiClient implements ApiClient {
  final Map<String, Object? Function(Object? data)> handlers = {};
  final List<(String, String, Object?)> calls = [];

  void on(String method, String path, Object? Function(Object? data) fn) {
    handlers['$method $path'] = fn;
  }

  Object? _call(String method, String path, Object? data) {
    calls.add((method, path, data));
    final fn = handlers['$method $path'];
    if (fn == null) throw UnimplementedError('$method $path');
    return fn(data);
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) async => _call('GET', path, queryParameters);

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async => _call('POST', path, data);

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => _call('PUT', path, data);

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => _call('PATCH', path, data);

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => _call('DELETE', path, data);

  @override
  Future<void> putFileToPresignedUrl(
    String url, {
    required String filePath,
    required Map<String, String> headers,
    CancelToken? cancelToken,
  }) async {
    _call('PUT_FILE', url, {'filePath': filePath, 'headers': headers});
  }

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => _call('UPLOAD', path, fields);
}

/// Auth repository stub with scripted phone-verification answers.
class FakePhoneRepository implements AuthRepository {
  int sendFailuresLeft = 0;
  int? sendRetryAfter;
  int sendCalls = 0;
  Duration sendDelay = Duration.zero;
  int verifyFailuresLeft = 0;
  String token = 'tok-123';

  @override
  Future<Result<PhoneCodeSent>> sendPhoneCode(String phone) async {
    sendCalls++;
    if (sendDelay > Duration.zero) await Future<void>.delayed(sendDelay);
    if (sendFailuresLeft > 0) {
      sendFailuresLeft--;
      return ResultFailure(
        ServerFailure(
          'Please wait before requesting a new code.',
          retryAfterSeconds: sendRetryAfter,
        ),
      );
    }
    return const Success(
      PhoneCodeSent(retryAfterSeconds: 0, expiresInSeconds: 900),
    );
  }

  @override
  Future<Result<PhoneVerificationToken>> verifyPhoneCode({
    required String phone,
    required String code,
  }) async {
    if (verifyFailuresLeft > 0) {
      verifyFailuresLeft--;
      return const ResultFailure(
        ServerFailure('The verification code is invalid.'),
      );
    }
    return Success(
      PhoneVerificationToken(token: token, expiresInSeconds: 1800),
    );
  }

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<Result<AppUser>> register(RegistrationData data) async =>
      throw UnimplementedError();

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async =>
      const Success(null);

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<void>> logout() async => throw UnimplementedError();

  @override
  Future<Result<AppUser?>> restoreSession() async => throw UnimplementedError();

  @override
  Future<Result<void>> enterGuestMode() async => throw UnimplementedError();

  @override
  Future<bool> get isGuest async => false;

  @override
  Future<Result<void>> exitGuestMode() async => throw UnimplementedError();
}

void main() {
  final l10n = AppLocalizationsAr();

  group('Phone verification contract (Phase 8)', () {
    test('ErrorModel parses retry_after_seconds from a 422 body', () {
      final model = ErrorModel.fromResponse(422, {
        'message': 'Please wait before requesting a new code.',
        'errors': {
          'phone': ['Please wait before requesting a new code.'],
        },
        'retry_after_seconds': 873,
      });
      expect(model.retryAfterSeconds, 873);
      expect(model.firstErrorFor('phone'), contains('wait'));
    });

    test('sendCode success sets a 15-minute resend deadline', () async {
      final cubit = PhoneVerificationCubit(
        SendPhoneCodeUseCase(FakePhoneRepository()),
        VerifyPhoneCodeUseCase(FakePhoneRepository()),
      );
      await cubit.sendCode('771234567');
      expect(cubit.state.status, PhoneVerificationStatus.codeSent);
      expect(cubit.state.canResend, isFalse);
      expect(cubit.state.resendDelaySeconds(DateTime.now()), greaterThan(800));
      await cubit.close();
    });

    test('sendCode 422 carries the server retry wait into the state', () async {
      final repo = FakePhoneRepository()
        ..sendFailuresLeft = 1
        ..sendRetryAfter = 600;
      final cubit = PhoneVerificationCubit(
        SendPhoneCodeUseCase(repo),
        VerifyPhoneCodeUseCase(repo),
      );
      await cubit.sendCode('771234567');
      expect(cubit.state.status, PhoneVerificationStatus.failure);
      expect(
        cubit.state.resendDelaySeconds(DateTime.now()),
        inInclusiveRange(590, 600),
      );
      await cubit.close();
    });

    test('a second sendCode while sending does not call again', () async {
      final repo = FakePhoneRepository()
        ..sendDelay = const Duration(milliseconds: 50);
      final cubit = PhoneVerificationCubit(
        SendPhoneCodeUseCase(repo),
        VerifyPhoneCodeUseCase(repo),
      );
      final first = cubit.sendCode('771234567');
      expect(cubit.state.status, PhoneVerificationStatus.sending);
      await cubit.sendCode('771234567');
      await first;
      expect(repo.sendCalls, 1);
      expect(cubit.state.status, PhoneVerificationStatus.codeSent);
      await cubit.close();
    });

    test('send-code phone refusals keep their specific reason', () {
      expect(
        ErrorMessages.fieldFallback(
          'phone',
          'This phone number is already registered.',
        ),
        contains('مسجل مسبقاً'),
      );
      expect(
        ErrorMessages.fieldFallback(
          'phone',
          'Please wait before requesting a new code.',
        ),
        contains('انتظر'),
      );
    });

    test('wrong code shows an inline error and stays on screen', () async {
      final repo = FakePhoneRepository()..verifyFailuresLeft = 1;
      final cubit = PhoneVerificationCubit(
        SendPhoneCodeUseCase(repo),
        VerifyPhoneCodeUseCase(repo),
      );
      await cubit.verifyCode(phone: '771234567', code: '000000');
      expect(cubit.state.status, PhoneVerificationStatus.failure);
      expect(cubit.state.error, contains('invalid'));
      expect(cubit.state.wrongAttempts, 1);
      expect(cubit.state.codeLocked, isFalse);
      await cubit.close();
    });

    test('5 wrong attempts lock the code; resend becomes available', () async {
      final repo = FakePhoneRepository()..verifyFailuresLeft = 5;
      final cubit = PhoneVerificationCubit(
        SendPhoneCodeUseCase(repo),
        VerifyPhoneCodeUseCase(repo),
      );
      for (var i = 0; i < 5; i++) {
        await cubit.verifyCode(phone: '771234567', code: '000000');
      }
      expect(cubit.state.wrongAttempts, 5);
      expect(cubit.state.codeLocked, isTrue);
      expect(cubit.state.canResend, isTrue);
      // A locked code short-circuits instead of calling verify again.
      await cubit.verifyCode(phone: '771234567', code: '123456');
      expect(cubit.state.wrongAttempts, 5);
      await cubit.close();
    });

    test('correct code returns the registration token', () async {
      final cubit = PhoneVerificationCubit(
        SendPhoneCodeUseCase(FakePhoneRepository()),
        VerifyPhoneCodeUseCase(FakePhoneRepository()),
      );
      await cubit.verifyCode(phone: '771234567', code: '123456');
      expect(cubit.state.status, PhoneVerificationStatus.verified);
      expect(cubit.state.token?.token, 'tok-123');
      await cubit.close();
    });
  });

  group('Recipient lookup + parcel-type request', () {
    test('searchRecipient returns the registered customer', () async {
      final client = FakeApiClient();
      client.on('GET', '/customer/recipients/search', (_) {
        return {
          'recipient': {
            'name': 'محمد عبدالله',
            'phone': '771234567',
            'city': 'تعز',
            'district': 'القاهرة',
          },
        };
      });
      final api = CustomerApiService(client);
      final found = await api.searchRecipient('771234567');
      expect(found?.name, 'محمد عبدالله');
      expect(found?.city, 'تعز');
      expect(found?.district, 'القاهرة');
    });

    test('searchRecipient returns null on 404 (not registered)', () async {
      final client = FakeApiClient();
      client.on('GET', '/customer/recipients/search', (_) {
        throw NotFoundException(
          const ErrorModel(statusCode: 404, message: 'Not found'),
        );
      });
      final api = CustomerApiService(client);
      expect(await api.searchRecipient('770000000'), isNull);
    });

    test('requestParcelType posts name + description', () async {
      final client = FakeApiClient();
      client.on('POST', '/customer/parcel-types/request', (_) {
        return {
          'parcel_type_request': {'id': 1, 'status': 'pending'},
        };
      });
      final api = CustomerApiService(client);
      await api.requestParcelType(
        requestedName: 'أجهزة منزلية',
        description: 'ثلاجات وغسالات',
      );
      final call = client.calls.single;
      expect(call.$1, 'POST');
      expect(call.$2, '/customer/parcel-types/request');
      final body = call.$3 as Map<String, dynamic>;
      expect(body['requested_name'], 'أجهزة منزلية');
      expect(body['description'], 'ثلاجات وغسالات');
    });
  });

  group('Pickup options + available dates', () {
    test('getAvailableDates parses the open dates with hours', () async {
      final client = FakeApiClient();
      client.on('GET', '/branches/3/available-dates', (_) {
        return {
          'branch_id': 3,
          'dates': [
            {
              'date': '2026-12-12',
              'weekday': 6,
              'open_time': '08:00',
              'close_time': '16:00',
            },
            {
              'date': '2026-12-13',
              'weekday': 0,
              'open_time': '08:00',
              'close_time': '16:00',
            },
          ],
        };
      });
      final api = CustomerApiService(client);
      final dates = await api.getAvailableDates(3);
      expect(dates, hasLength(2));
      expect(dates.first.date, '2026-12-12');
      expect(dates.first.openTime, '08:00');
      expect(dates.first.closeTime, '16:00');
      // Only the server's list is offered — no client-side guessing.
      expect(dates.map((d) => d.date), isNot(contains('2026-12-11')));
    });

    test('getCities parses nested districts for the address step', () async {
      final client = FakeApiClient();
      client.on('GET', '/customer/reference/cities', (_) {
        return {
          'data': [
            {
              'id': 2,
              'name_ar': 'تعز',
              'districts': [
                {'id': 5, 'city_id': 2, 'name_ar': 'القاهرة'},
                {'id': 6, 'city_id': 2, 'name_ar': 'المظفر'},
              ],
            },
          ],
        };
      });
      final api = CustomerApiService(client);
      final cities = await api.getCities();
      expect(cities.single.districts.map((d) => d.nameAr), [
        'القاهرة',
        'المظفر',
      ]);
    });

    test('createShipment sends receiver branch id + type_code', () async {
      final client = FakeApiClient();
      client.on('POST', '/customer/shipments', (_) {
        return {
          'shipment': {
            'id': 9,
            'tracking_number': 'YB-ABC123',
            'status': 'pending',
            'recipient_name': 'محمد',
            'recipient_phone': '771234567',
          },
        };
      });
      final api = CustomerApiService(client);
      const draft = ShipmentDraft(
        recipientName: 'محمد',
        recipientPhone: '771234567',
        pickupBranch: 'فرع تعز - المدينة',
        pickupBranchId: 3,
        parcels: [
          Parcel(
            id: 1,
            type: ParcelType.other,
            typeCode: 'aghz_mnzly',
            typeNameAr: 'أجهزة منزلية',
          ),
        ],
        pickupDate: null,
      );
      final created = await api.createShipment(
        draft.copyWith(pickupDate: DateTime(2026, 12, 12)),
      );
      expect(created.trackingNumber, 'YB-ABC123');
      final body = client.calls.single.$3 as Map<String, dynamic>;
      expect(body['receiver_branch_id'], 3);
      expect(body['pickup_branch'], 'فرع تعز - المدينة');
      final parcels = body['parcels'] as List;
      expect(parcels.single['type_code'], 'aghz_mnzly');
      expect(parcels.single.containsKey('type'), isFalse);
    });
  });

  group("Ahmed's 9-status mapping", () {
    test('every backend status maps to his label verbatim', () {
      const expected = {
        'awaiting_pickup': 'بانتظار مندوب استلام الشحنة',
        'to_source_branch': 'في طريقها إلى فرع الإرسال',
        'at_source_branch': 'في فرع الإرسال',
        'in_transit': 'في الطريق إلى فرع الوجهة',
        'at_destination_branch': 'في فرع الوجهة',
        'out_for_delivery': 'في طريقها إلى المستلم',
        'delivered': 'تم التسليم',
        'cancelled': 'ملغاة',
        'on_hold': 'معلقة',
      };
      expect(allShipmentStatuses, expected.keys.toList());
      for (final entry in expected.entries) {
        expect(shipmentStatusLabel(entry.key, l10n), entry.value);
        expect(
          shipmentStatusDescription(entry.key, l10n),
          isNotEmpty,
          reason: entry.key,
        );
      }
    });

    test('the journey has 7 stages with the right current step', () {
      const currentIndex = {
        'awaiting_pickup': 0,
        'to_source_branch': 1,
        'at_source_branch': 2,
        'in_transit': 3,
        'at_destination_branch': 4,
        'out_for_delivery': 5,
        'delivered': 6,
      };
      for (final entry in currentIndex.entries) {
        final steps = shipmentJourneySteps(entry.key, l10n);
        expect(steps, hasLength(7));
        final current = steps.indexWhere(
          (s) => s.state == ShipmentJourneyStepState.current,
        );
        expect(current, entry.value, reason: entry.key);
        expect(
          steps.where((s) => s.state == ShipmentJourneyStepState.done).length,
          entry.value,
        );
      }
    });

    test('cancelled/on_hold sit outside the journey', () {
      for (final status in ['cancelled', 'on_hold']) {
        final steps = shipmentJourneySteps(status, l10n);
        expect(
          steps.where((s) => s.state == ShipmentJourneyStepState.current),
          isEmpty,
          reason: status,
        );
      }
    });

    test('edit/delete/cancel only while awaiting pickup', () {
      expect(shipmentIsWithCustomer('awaiting_pickup'), isTrue);
      expect(shipmentIsWithCustomer('to_source_branch'), isFalse);
      expect(shipmentIsWithCustomer('cancelled'), isFalse);
      expect(shipmentIsCancelled('cancelled'), isTrue);
      expect(shipmentIsAtDestinationBranch('at_destination_branch'), isTrue);
      expect(shipmentIsAtDestinationBranch('in_transit'), isFalse);
    });
  });

  group('Prices from live reference data', () {
    test('getPrices parses routes with flat + per-kg prices', () async {
      final client = FakeApiClient();
      client.on('GET', '/customer/reference/prices', (_) {
        return {
          'data': [
            {
              'source_city_id': 1,
              'destination_city_id': 2,
              'source_city': {'name_ar': 'صنعاء'},
              'destination_city': {'name_ar': 'تعز'},
              'price': 3500,
              'price_per_kg': 500,
            },
          ],
        };
      });
      final api = CustomerApiService(client);
      final prices = await api.getPrices();
      expect(prices.single.routeLabel, 'صنعاء ← تعز');
      expect(prices.single.price, 3500);
      expect(prices.single.pricePerKg, 500);
    });
  });

  group('Pickup OTP + verify-receipt code', () {
    test(
      'fetchPickupCode reads the code from the creation notification',
      () async {
        final client = FakeApiClient();
        client.on('GET', '/customer/notifications', (_) {
          return {
            'data': [
              {
                'id': 1,
                'title': 'تم إنشاء الشحنة #YB-ABC123',
                'body':
                    'تم استلام طلب الشحنة للمستلم محمد. رمز التحقق عند الاستلام: 482910',
                'created_at': '2026-12-09T07:00:00Z',
                'is_read': false,
              },
            ],
          };
        });
        final api = CustomerApiService(client);
        expect(await api.fetchPickupCode('YB-ABC123'), '482910');
        expect(await api.fetchPickupCode('YB-OTHER'), isNull);
      },
    );

    test('verifyReceipt returns the same pickup code, no BR- prefix', () async {
      final client = FakeApiClient();
      client.on('POST', '/customer/shipments/9/verify-receipt', (_) {
        return {
          'message': 'Shipment receipt verified successfully.',
          'branch_confirmation_code': '482910',
          'shipment': {
            'id': 9,
            'tracking_number': 'YB-ABC123',
            'status': 'to_source_branch',
            'recipient_name': 'محمد',
            'recipient_phone': '771234567',
            'total_weight': 2.0,
            'total_price': 3500,
            'parcels_count': 1,
          },
        };
      });
      final api = CustomerApiService(client);
      final outcome = await api.verifyReceipt(shipmentId: 9, code: '482910');
      expect(outcome.branchConfirmationCode, '482910');
      expect(outcome.branchConfirmationCode, isNot(startsWith('BR-')));
    });

    test('verifyReceipt with no code in the response stays empty', () async {
      final client = FakeApiClient();
      client.on('POST', '/customer/shipments/9/verify-receipt', (_) {
        return {
          'shipment': {
            'id': 9,
            'tracking_number': 'YB-ABC123',
            'status': 'to_source_branch',
            'recipient_name': 'محمد',
            'recipient_phone': '771234567',
          },
        };
      });
      final api = CustomerApiService(client);
      final outcome = await api.verifyReceipt(shipmentId: 9, code: '482910');
      expect(outcome.branchConfirmationCode, isEmpty);
    });
  });

  group('Registration payload (Phase 8)', () {
    test('register sends the token + normalized address', () async {
      final client = FakeApiClient();
      // INT-003: direct R2 upload unavailable on this backend
      // (`direct_upload: false`) — the one FormData fallback.
      client.on('POST', '/uploads/presign-registration', (_) {
        return {'direct_upload': false};
      });
      client.on('POST', '/register', (data) {
        expect(data, isA<FormData>());
        final fields = Map.fromEntries((data as FormData).fields);
        expect(fields['phone_verification_token'], 'tok-123');
        expect(fields['city_id'], '2');
        expect(fields['district_id'], '5');
        expect(fields['residence_address'], 'شارع جمال، عمارة 4');
        // No city/district name strings are sent anymore — IDs only.
        expect(fields.containsKey('city'), isFalse);
        expect(fields.containsKey('district'), isFalse);
        return {
          'user': {
            'id': 2,
            'full_name': 'أحمد',
            'phone': '771234567',
            'status': 'suspended',
            'role': 'customer',
          },
        };
      });
      // Identity images must exist as files for the multipart body.
      // The data source reads them via MultipartFile.fromFile, so
      // point at this test file itself as a stand-in.
      final remote = AuthRemoteDataSource(client);
      final user = await remote.register(
        const RegistrationData(
          fullName: 'أحمد',
          phone: '771234567',
          password: 'secret123',
          phoneVerificationToken: 'tok-123',
          identityNumber: '123',
          identityExpiryDate: '2030-01-01',
          identityFrontImagePath: 'assets/images/logo_ydan_biad.png',
          identityBackImagePath: 'assets/images/logo_ydan_biad.png',
          cityId: 2,
          districtId: 5,
          residenceAddress: 'شارع جمال، عمارة 4',
          addressLine: 'شارع جمال، عمارة 4',
        ),
      );
      expect(user.id, 2);
    });
  });

  group('ShipmentDraft branch id', () {
    test('copyWith carries the receiver branch id', () {
      const draft = ShipmentDraft(pickupBranchId: 3);
      expect(draft.pickupBranchId, 3);
      final changed = draft.copyWith(pickupBranchId: 5);
      expect(changed.pickupBranchId, 5);
      expect(changed.pickupBranch, draft.pickupBranch);
    });
  });

  group('Wizard lookup + prices widgets', () {
    late FakeApiClient client;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await sl.reset();
      client = FakeApiClient();
      client.on('GET', '/customer/reference/branches', (_) {
        return {
          'data': [
            {'id': 3, 'name': 'فرع تعز - المدينة'},
          ],
        };
      });
      client.on('GET', '/customer/reference/parcel-types', (_) {
        return {
          'data': [
            {'code': 'documents', 'name_ar': 'مستندات'},
            {'code': 'parcel', 'name_ar': 'طرد'},
          ],
        };
      });
      client.on('GET', '/customer/profile', (_) {
        return {
          'customer': {
            'city': 'تعز',
            'district': 'القاهرة',
            'current_address': 'شارع جمال',
          },
        };
      });
      client.on('GET', '/customer/reference/prices', (_) {
        return {
          'data': [
            {
              'source_city_id': 1,
              'destination_city_id': 2,
              'source_city': {'name_ar': 'صنعاء'},
              'destination_city': {'name_ar': 'تعز'},
              'price': 3500,
              'price_per_kg': 500,
            },
          ],
        };
      });
      sl.registerSingleton<CustomerApiService>(CustomerApiService(client));
    });

    Future<void> pumpWizard(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('ar'),
          supportedLocales: [Locale('ar'), Locale('en')],
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: ShipmentWizardScreen(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lookup step shows first; skip opens the recipient form', (
      tester,
    ) async {
      await pumpWizard(tester);
      expect(find.text('رقم المستلم'), findsOneWidget);
      expect(find.text('تخطي'), findsOneWidget);
      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();
      expect(find.text('الاسم الكامل'), findsOneWidget);
      // «فرع التسليم» mandatory with no default (Ahmed, 2026-12-27):
      // the customer chooses it, nothing is preselected for him.
      expect(find.text('فرع التسليم *'), findsOneWidget);
      expect(find.text('فرع تعز - المدينة'), findsNothing);
    });

    testWidgets('prices page renders the live route price', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('ar'),
          supportedLocales: [Locale('ar'), Locale('en')],
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: PricesScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('صنعاء ← تعز'), findsOneWidget);
      expect(find.textContaining('3,500'), findsOneWidget);
    });
  });
}
