import 'error_messages.dart';
import 'error_model.dart';
import 'exceptions.dart';
import 'failure.dart';

/// Converts data-layer [AppException]s into UI-ready [Failure]s in
/// the current UI language (see [ErrorMessageLocale]).
///
/// A backend message written in the UI's language is shown as-is.
/// A message written in the other language is never shown raw —
/// the localized fallback for that error kind replaces it, so an
/// Arabic UI never sees raw English errors (and vice versa).
Failure mapExceptionToFailure(Object error) => _map(error, login: false);

/// Login variant of [mapExceptionToFailure] with the login rules:
///
/// * a wrong phone OR a wrong password always produces the single
///   generic «رقم الهاتف أو كلمة المرور غير صحيحة» (the backend's
///   own Arabic/English generic text is kept as-is when it matches
///   the UI language) — never a hint about which one failed, and
///   never attached to one field only;
/// * a suspended / not-yet-activated account (correct credentials)
///   shows the backend's Arabic message as-is, or the localized
///   suspended fallback when the backend sent none in the UI
///   language;
/// * network and validation errors are localized.
Failure mapLoginExceptionToFailure(Object error) => _map(error, login: true);

Failure _map(Object error, {required bool login}) {
  if (error is Failure) return error;
  // A known refusal the backend named with a stable code is
  // shown with its exact plain-language reason, whatever the
  // status or the language the backend answered in — never as
  // a generic server/validation error.
  if (error is ServerException) {
    final known = _knownCodeFailure(error);
    if (known != null) return known;
  }
  if (error is ValidationException) {
    if (login) {
      final account = _accountFailure(error.errorModel);
      if (account != null) return account;
    }
    return _validationFailure(error);
  }
  if (error is UnauthorizedException) {
    // On the login screen a 401 means the credentials failed; it
    // must not read as an expired session or reveal which field.
    if (login) return UnauthorizedFailure(ErrorMessages.invalidCredentials);
    return UnauthorizedFailure(
      _backendMessage(error) ?? ErrorMessages.sessionExpired,
    );
  }
  if (error is ForbiddenException) {
    // A suspended / inactive account is refused with 403 on
    // authenticated calls (and may be on login too): show the
    // backend's message as-is, else the suspended fallback.
    final account = _accountFailure(error.errorModel);
    if (account != null) return account;
    return ServerFailure(
      _backendMessage(error) ??
          (login ? ErrorMessages.accountSuspended : ErrorMessages.forbidden),
    );
  }
  if (error is NotFoundException) {
    return ServerFailure(_backendMessage(error) ?? ErrorMessages.notFound);
  }
  if (error is ConflictException) {
    return ServerFailure(_backendMessage(error) ?? ErrorMessages.conflict);
  }
  if (error is TooManyRequestsException) {
    // Tell the user exactly how long to wait when the backend
    // said so; never a vague «wait a minute» guess.
    final wait = error.errorModel.retryAfterSeconds;
    return ServerFailure(
      wait != null && wait > 0
          ? ErrorMessages.tooManyRequestsWait(wait)
          : (_backendMessage(error) ?? ErrorMessages.tooManyRequests),
      retryAfterSeconds: wait,
    );
  }
  if (error is ServiceUnavailableException) {
    return ServerFailure(
      _backendMessage(error) ?? ErrorMessages.serviceUnavailable,
    );
  }
  if (error is ServerException) {
    if (error.statusCode == 413) {
      return ServerFailure(ErrorMessages.identityImageTooLarge);
    }
    return ServerFailure(_backendMessage(error) ?? ErrorMessages.server);
  }
  if (error is NoInternetException) {
    return NetworkFailure(ErrorMessages.network);
  }
  if (error is RequestTimeoutException) {
    return NetworkFailure(ErrorMessages.timeout);
  }
  if (error is RequestCancelledException) {
    return NetworkFailure(ErrorMessages.cancelled);
  }
  if (error is CacheException) {
    return CacheFailure(ErrorMessages.cache);
  }
  return ServerFailure(ErrorMessages.unexpected);
}

/// Exact display text for a backend `code`, or null when the
/// code is absent/unknown and ordinary mapping should run.
Failure? _knownCodeFailure(ServerException error) {
  final model = error.errorModel;
  final message = switch (model.code) {
    'phone_already_registered' => ErrorMessages.phoneAlreadyRegistered,
    'identity_already_registered' => ErrorMessages.identityAlreadyRegistered,
    'phone_code_wrong' => ErrorMessages.phoneCodeWrong,
    'phone_code_expired' => ErrorMessages.phoneCodeExpired,
    'phone_code_locked' => ErrorMessages.phoneCodeLocked,
    'phone_not_verified' => ErrorMessages.phoneNotVerified,
    'identity_image_too_large' => ErrorMessages.identityImageTooLarge,
    'identity_image_upload_failed' => ErrorMessages.identityImageUploadFailed,
    'invalid_credentials' => ErrorMessages.invalidCredentials,
    'account_suspended' => ErrorMessages.accountSuspended,
    'account_pending_activation' => ErrorMessages.accountPendingActivation,
    'account_not_active' => ErrorMessages.accountNotActive,
    'receiver_branch_same_district' ||
    'delivery_branch_same_district' ||
    'same_district_delivery_branch' => ErrorMessages.sameDistrictDeliveryBranch,
    _ => null,
  };
  if (message == null) return null;
  // Keep the field attachment (localized) so the form can pin
  // the reason to its field as well as showing the banner.
  final fieldErrors = <String, List<String>>{
    for (final entry in model.fieldErrors.entries)
      entry.key: [
        for (final raw in entry.value)
          ErrorMessages.backendInUiLanguage(raw) ??
              ErrorMessages.fieldFallback(entry.key, raw),
      ],
  };
  return ServerFailure(
    message,
    fieldErrors: fieldErrors,
    retryAfterSeconds: model.retryAfterSeconds,
    code: model.code,
  );
}

/// The backend message when it may be shown as-is in the UI
/// language. Technical placeholders (malformed payloads, the
/// framework's bare "Unauthenticated.") never reach the user.
String? _backendMessage(ServerException error) {
  final raw = error.errorModel.message;
  final lower = raw.trim().toLowerCase();
  if (lower.startsWith('malformed') ||
      lower == 'unauthenticated' ||
      lower == 'unauthenticated.') {
    return null;
  }
  return ErrorMessages.backendInUiLanguage(raw);
}

/// Classifies a login refusal carried in a 422/403 payload —
/// wrong credentials, pending activation, or a suspended /
/// inactive account — into one banner message with no field
/// errors, or null when the payload is ordinary validation.
Failure? _accountFailure(ErrorModel model) {
  final candidates = <String>[
    model.message,
    for (final messages in model.fieldErrors.values) ...messages,
  ].where((text) => text.trim().isNotEmpty).toList();

  bool any(bool Function(String lower, String raw) test) =>
      candidates.any((raw) => test(raw.toLowerCase(), raw));

  // The backend's own generic text, kept as-is when it is already
  // in the UI language; a one-sided hint ("password is incorrect")
  // is never echoed — the generic text replaces it.
  String? genericAsIs() {
    for (final raw in candidates) {
      final inUiLanguage = ErrorMessages.backendInUiLanguage(raw);
      if (inUiLanguage == null) continue;
      final lower = raw.toLowerCase();
      final namesBoth =
          raw.contains('رقم الهاتف أو كلمة المرور') ||
          (lower.contains('phone') && lower.contains('password'));
      if (namesBoth) return inUiLanguage;
    }
    return null;
  }

  String? firstInUiLanguage(bool Function(String lower, String raw) test) {
    for (final raw in candidates) {
      if (!test(raw.toLowerCase(), raw)) continue;
      final inUiLanguage = ErrorMessages.backendInUiLanguage(raw);
      if (inUiLanguage != null) return inUiLanguage;
    }
    return null;
  }

  bool isCredentials(String lower, String raw) =>
      raw.contains('رقم الهاتف أو كلمة المرور غير صحيحة') ||
      raw.contains('كلمة المرور غير صحيحة') ||
      raw.contains('رقم الهاتف غير صحيح') ||
      lower.contains('credentials are incorrect') ||
      lower.contains('invalid credentials') ||
      lower.contains('phone number or password is incorrect') ||
      // A one-sided hint ("The password is incorrect.") is still
      // a credentials failure — the generic text replaces it so
      // the UI never reveals which field failed.
      (lower.contains('password') &&
          (lower.contains('incorrect') ||
              lower.contains('invalid') ||
              lower.contains('wrong'))) ||
      (lower.contains('phone') &&
          (lower.contains('incorrect') ||
              lower.contains('wrong') ||
              lower.contains('not found'))) ||
      lower.contains('user not found') ||
      lower.contains('account not found');
  if (any(isCredentials)) {
    return UnauthorizedFailure(
      genericAsIs() ?? ErrorMessages.invalidCredentials,
    );
  }

  bool isPendingActivation(String lower, String raw) =>
      raw.contains('بانتظار تأكيد') ||
      raw.contains('بانتظار تفعيل') ||
      lower.contains('awaiting admin confirmation') ||
      lower.contains('awaiting activation') ||
      lower.contains('awaiting confirmation') ||
      lower.contains('pending activation');
  if (any(isPendingActivation)) {
    return ServerFailure(
      firstInUiLanguage(isPendingActivation) ??
          ErrorMessages.accountPendingActivation,
    );
  }

  bool isSuspendedOrInactive(String lower, String raw) =>
      raw.contains('موقوف') ||
      raw.contains('تم إيقاف') ||
      raw.contains('غير مفعّل') ||
      raw.contains('غير مفعل') ||
      lower.contains('suspended') ||
      lower.contains('not active') ||
      lower.contains('inactive') ||
      lower.contains('account is disabled') ||
      lower.contains('account has been disabled') ||
      lower.contains('deactivated');
  if (any(isSuspendedOrInactive)) {
    return ServerFailure(
      firstInUiLanguage(isSuspendedOrInactive) ??
          ErrorMessages.accountSuspended,
    );
  }

  return null;
}

/// A 422 with per-field messages: backend field texts in the UI
/// language stay as-is; any in the other language are replaced by
/// a localized per-field fallback.
Failure _validationFailure(ValidationException error) {
  final model = error.errorModel;
  final fieldErrors = <String, List<String>>{
    for (final entry in model.fieldErrors.entries)
      entry.key: [
        for (final message in entry.value)
          // A delivery-branch refusal naming the pickup district
          // is Ahmed's same-district rule: show its exact plain
          // wording, whatever phrasing the backend used.
          if (entry.key == 'phone' &&
              (message.toLowerCase().contains('already been taken') ||
                  message.toLowerCase().contains('already registered') ||
                  message.contains('مسجل مسبقاً')))
            // Duplicate phone without a backend code: still the
            // exact plain reason, never the raw field text.
            ErrorMessages.phoneAlreadyRegistered
          else if (entry.key == 'identity_number' &&
              (message.toLowerCase().contains('already been taken') ||
                  message.toLowerCase().contains('already registered') ||
                  message.contains('مسجل مسبقاً')))
            ErrorMessages.identityAlreadyRegistered
          else if (entry.key == 'receiver_branch_id' &&
              (message.contains('مديرية الاستلام') ||
                  message.contains('نفس المديرية') ||
                  message.toLowerCase().contains('same district') ||
                  message.toLowerCase().contains('pickup district')))
            ErrorMessages.sameDistrictDeliveryBranch
          else
            ErrorMessages.backendInUiLanguage(message) ??
                ErrorMessages.fieldFallback(entry.key, message),
      ],
  };
  final firstFieldMessage = fieldErrors.values
      .expand((messages) => messages)
      .firstOrNull;
  return ServerFailure(
    // The exact field reason first — never a generic banner
    // when the backend named the failing field.
    firstFieldMessage ?? _backendMessage(error) ?? ErrorMessages.validation,
    fieldErrors: fieldErrors,
    retryAfterSeconds: error.errorModel.retryAfterSeconds,
    code: error.errorModel.code,
  );
}
