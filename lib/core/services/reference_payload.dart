import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/api_endpoints.dart';
import '../constants/storage_keys.dart';
import '../storage/cache_helper.dart';

/// Unified reference payload (`GET /api/reference`, backend
/// PR #123): one backend source for status labels, company,
/// terms, FAQ and limits. `version` is a payload hash and the
/// ETag answers 304 when nothing changed.
///
/// The last good payload is cached on-device and served offline;
/// before the first successful fetch the built-in fallback below
/// (Ahmed's settled labels/terminology) is used, so the app never
/// renders an empty label or invented company contact.
class ReferenceStatus {
  const ReferenceStatus({
    required this.code,
    required this.labelAr,
    required this.labelEn,
    this.color,
    this.order = 0,
  });

  final String code;
  final String labelAr;
  final String labelEn;
  final String? color;
  final int order;

  String label(String languageCode) =>
      languageCode == 'en' && labelEn.trim().isNotEmpty ? labelEn : labelAr;

  factory ReferenceStatus.fromJson(Map<String, dynamic> json) =>
      ReferenceStatus(
        code: json['code']?.toString() ?? '',
        labelAr: json['label_ar']?.toString() ?? '',
        labelEn: json['label_en']?.toString() ?? '',
        color: json['color']?.toString(),
        order: (json['order'] as num?)?.toInt() ?? 0,
      );
}

class ReferenceFaq {
  const ReferenceFaq({
    required this.questionAr,
    required this.answerAr,
    this.questionEn = '',
    this.answerEn = '',
  });

  final String questionAr;
  final String answerAr;
  final String questionEn;
  final String answerEn;

  String question(String languageCode) =>
      languageCode == 'en' && questionEn.trim().isNotEmpty
      ? questionEn
      : questionAr;

  String answer(String languageCode) =>
      languageCode == 'en' && answerEn.trim().isNotEmpty ? answerEn : answerAr;

  factory ReferenceFaq.fromJson(Map<String, dynamic> json) => ReferenceFaq(
    questionAr: (json['question_ar'] ?? json['question'] ?? '')
        .toString()
        .trim(),
    answerAr: (json['answer_ar'] ?? json['answer'] ?? '').toString().trim(),
    questionEn: (json['question_en'] ?? '').toString().trim(),
    answerEn: (json['answer_en'] ?? '').toString().trim(),
  );
}

class ReferenceLimits {
  const ReferenceLimits({
    this.passwordMin = 8,
    this.otpAttempts,
    this.otpTtlMinutes = 10,
    this.maxParcelWeightKg = 5000,
  });

  final int passwordMin;

  /// Null until the backend payload arrives — never guessed.
  final int? otpAttempts;
  final int otpTtlMinutes;
  final num maxParcelWeightKg;

  factory ReferenceLimits.fromJson(Map<String, dynamic> json) =>
      ReferenceLimits(
        passwordMin: (json['password_min'] as num?)?.toInt() ?? 8,
        otpAttempts: (json['otp_attempts'] as num?)?.toInt(),
        otpTtlMinutes: (json['otp_ttl_minutes'] as num?)?.toInt() ?? 10,
        maxParcelWeightKg: (json['max_parcel_weight_kg'] as num?) ?? 5000,
      );
}

class ReferencePayload {
  const ReferencePayload({
    this.version = '',
    this.shipmentStatuses = const [],
    this.taskStatuses = const [],
    this.accountStatuses = const [],
    this.requestStatuses = const [],
    this.companyNameAr = 'يد بيد',
    this.companyNameEn = '',
    this.companyPhone = '',
    this.companyWhatsapp = '',
    this.workingHoursAr = '',
    this.workingHoursEn = '',
    this.termsAr = '',
    this.termsEn = '',
    this.faq = const [],
    this.limits = const ReferenceLimits(),
    this.raw = const {},
  });

  final String version;
  final List<ReferenceStatus> shipmentStatuses;
  final List<ReferenceStatus> taskStatuses;
  final List<ReferenceStatus> accountStatuses;
  final List<ReferenceStatus> requestStatuses;
  final String companyNameAr;
  final String companyNameEn;
  final String companyPhone;
  final String companyWhatsapp;
  final String workingHoursAr;
  final String workingHoursEn;
  final String termsAr;
  final String termsEn;
  final List<ReferenceFaq> faq;
  final ReferenceLimits limits;

  /// The full payload as received (jobs, permissions, vehicle
  /// types, templates) for surfaces that need those lists.
  final Map<String, dynamic> raw;

  bool get isFallback => version.isEmpty;

  String? statusLabel(String group, String code, String languageCode) {
    final list = switch (group) {
      'shipment' => shipmentStatuses,
      'task' => taskStatuses,
      'account' => accountStatuses,
      'request' => requestStatuses,
      _ => const <ReferenceStatus>[],
    };
    for (final status in list) {
      if (status.code == code && status.label(languageCode).trim().isNotEmpty) {
        return status.label(languageCode);
      }
    }
    return null;
  }

  String terms(String languageCode) =>
      languageCode == 'en' && termsEn.trim().isNotEmpty ? termsEn : termsAr;

  String companyName(String languageCode) =>
      languageCode == 'en' && companyNameEn.trim().isNotEmpty
      ? companyNameEn
      : companyNameAr;

  String workingHours(String languageCode) =>
      languageCode == 'en' && workingHoursEn.trim().isNotEmpty
      ? workingHoursEn
      : workingHoursAr;

  factory ReferencePayload.fromJson(Map<String, dynamic> json) {
    List<ReferenceStatus> statuses(String group) {
      final groups = json['statuses'];
      final list = groups is Map ? groups[group] : null;
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => ReferenceStatus.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.code.isNotEmpty)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
    }

    final company = json['company'] is Map
        ? Map<String, dynamic>.from(json['company'] as Map)
        : const <String, dynamic>{};
    final terms = json['terms'] is Map
        ? Map<String, dynamic>.from(json['terms'] as Map)
        : const <String, dynamic>{};
    final rawFaq = json['faq'];
    return ReferencePayload(
      version: json['version']?.toString() ?? '',
      shipmentStatuses: statuses('shipment'),
      taskStatuses: statuses('task'),
      accountStatuses: statuses('account'),
      requestStatuses: statuses('request'),
      companyNameAr: (company['name_ar']?.toString().trim().isNotEmpty ?? false)
          ? company['name_ar'].toString().trim()
          : 'يد بيد',
      companyNameEn: company['name_en']?.toString().trim() ?? '',
      companyPhone: company['phone']?.toString().trim() ?? '',
      companyWhatsapp: company['whatsapp']?.toString().trim() ?? '',
      workingHoursAr: company['working_hours_ar']?.toString().trim() ?? '',
      workingHoursEn: company['working_hours_en']?.toString().trim() ?? '',
      termsAr: terms['ar']?.toString() ?? '',
      termsEn: terms['en']?.toString() ?? '',
      faq: rawFaq is List
          ? rawFaq
                .whereType<Map>()
                .map((e) => ReferenceFaq.fromJson(Map<String, dynamic>.from(e)))
                .where((f) => f.questionAr.isNotEmpty && f.answerAr.isNotEmpty)
                .toList()
          : const [],
      limits: json['limits'] is Map
          ? ReferenceLimits.fromJson(
              Map<String, dynamic>.from(json['limits'] as Map),
            )
          : const ReferenceLimits(),
      raw: json,
    );
  }

  /// Built-in fallback before the first fetch / when the cache is
  /// empty: Ahmed's settled labels (فرع الإرسال / فرع التسليم).
  /// Company contacts and terms stay empty — never invented; the
  /// screens then show their built-in copy.
  static const ReferencePayload fallback = ReferencePayload(
    shipmentStatuses: [
      ReferenceStatus(
        code: 'awaiting_pickup',
        labelAr: 'عند المرسل',
        labelEn: 'With the Sender',
        order: 1,
      ),
      ReferenceStatus(
        code: 'to_source_branch',
        labelAr: 'في طريقها إلى فرع الإرسال',
        labelEn: 'On Its Way to the Sending Branch',
        order: 2,
      ),
      ReferenceStatus(
        code: 'at_source_branch',
        labelAr: 'في فرع الإرسال',
        labelEn: 'At the Sending Branch',
        order: 3,
      ),
      ReferenceStatus(
        code: 'in_transit',
        labelAr: 'في الطريق إلى فرع التسليم',
        labelEn: 'On Its Way to the Delivery Branch',
        order: 4,
      ),
      ReferenceStatus(
        code: 'at_destination_branch',
        labelAr: 'في فرع التسليم',
        labelEn: 'At the Delivery Branch',
        order: 5,
      ),
      ReferenceStatus(
        code: 'out_for_delivery',
        labelAr: 'في طريقها إلى المستلم',
        labelEn: 'On Its Way to the Recipient',
        order: 6,
      ),
      ReferenceStatus(
        code: 'delivered',
        labelAr: 'تم التسليم',
        labelEn: 'Delivered',
        order: 7,
      ),
      ReferenceStatus(
        code: 'cancelled',
        labelAr: 'ملغاة',
        labelEn: 'Cancelled',
        order: 8,
      ),
      ReferenceStatus(
        code: 'on_hold',
        labelAr: 'معلقة',
        labelEn: 'On Hold',
        order: 9,
      ),
    ],
    taskStatuses: [
      ReferenceStatus(
        code: 'scheduled',
        labelAr: 'لم تُنجز',
        labelEn: 'Not Done',
      ),
      ReferenceStatus(
        code: 'in_progress',
        labelAr: 'قيد الإنجاز',
        labelEn: 'In Progress',
      ),
      ReferenceStatus(code: 'completed', labelAr: 'منجزة', labelEn: 'Done'),
      ReferenceStatus(
        code: 'cancelled',
        labelAr: 'ملغاة',
        labelEn: 'Cancelled',
      ),
      ReferenceStatus(code: 'on_hold', labelAr: 'معلقة', labelEn: 'On Hold'),
    ],
    accountStatuses: [
      ReferenceStatus(code: 'active', labelAr: 'مفعّل', labelEn: 'Active'),
      ReferenceStatus(
        code: 'inactive',
        labelAr: 'غير مفعّل',
        labelEn: 'Inactive',
      ),
      ReferenceStatus(
        code: 'suspended',
        labelAr: 'موقوف / بانتظار التفعيل',
        labelEn: 'Suspended / Pending',
      ),
    ],
    requestStatuses: [
      ReferenceStatus(
        code: 'pending',
        labelAr: 'بانتظار المراجعة',
        labelEn: 'Pending Review',
      ),
      ReferenceStatus(code: 'approved', labelAr: 'معتمدة', labelEn: 'Approved'),
      ReferenceStatus(code: 'rejected', labelAr: 'مرفوضة', labelEn: 'Rejected'),
    ],
  );
}

/// Holds the current [ReferencePayload]: cached copy first (so
/// labels/terms/FAQ render offline and before login), then a
/// conditional refresh with `If-None-Match` — a 304 keeps the
/// cached payload and only the fetch time moves.
class ReferenceStore {
  ReferenceStore(this._dio, this._cache) {
    instance = this;
    _loadCached();
  }

  final Dio _dio;
  final CacheHelper _cache;

  static ReferenceStore? instance;

  /// Current payload for static label lookups; the fallback
  /// until a cached/fetched payload replaces it.
  static ReferencePayload get current =>
      instance?.payload.value ?? ReferencePayload.fallback;

  final ValueNotifier<ReferencePayload> payload = ValueNotifier(
    ReferencePayload.fallback,
  );

  String? _etag;
  bool _refreshing = false;

  void _loadCached() {
    final stored = _cache.getJson(StorageKeys.cachedReference);
    if (stored == null) return;
    _etag = stored['etag']?.toString();
    final data = stored['data'];
    if (data is Map) {
      payload.value = ReferencePayload.fromJson(
        Map<String, dynamic>.from(data),
      );
    }
  }

  /// Conditional refresh. Never throws: offline or a server
  /// error keeps the cached/fallback payload.
  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.reference,
        options: Options(
          extra: const {'public': true},
          headers: {if (_etag != null) 'If-None-Match': _etag},
          validateStatus: (status) =>
              status != null &&
              (status == 304 || (status >= 200 && status < 300)),
        ),
      );
      if (response.statusCode == 304) return;
      final data = response.data;
      if (data is! Map) return;
      final map = Map<String, dynamic>.from(data);
      final etag = response.headers.value('etag') ?? _etag;
      _etag = etag;
      payload.value = ReferencePayload.fromJson(map);
      await _cache.setJson(StorageKeys.cachedReference, {
        'etag': etag,
        'version': map['version'],
        'fetched_at': DateTime.now().toIso8601String(),
        'data': map,
      });
    } catch (_) {
      // Offline / unreachable: cached or fallback payload stands.
    } finally {
      _refreshing = false;
    }
  }
}

/// App-wide offline notice state: set when a read was served
/// from the on-device cache because the network failed, cleared
/// by the next successful live read. The shell banner also
/// watches live connectivity.
abstract final class OfflineState {
  static final ValueNotifier<bool> staleServed = ValueNotifier(false);

  static void markStale() => staleServed.value = true;
  static void clearStale() => staleServed.value = false;
}
