/// Keys for local storage. Sensitive values (tokens) live in secure
/// storage; everything else lives in SharedPreferences.
abstract final class StorageKeys {
  // Secure storage (flutter_secure_storage)
  static const String accessToken = 'auth.access_token';
  static const String refreshToken = 'auth.refresh_token';

  // Biometric login credentials (secure storage only, opt-in).
  static const String biometricPhone = 'auth.biometric_phone';
  static const String biometricPassword = 'auth.biometric_password';
  static const String biometricConfirmOps = 'auth.biometric_confirm_ops';

  // SharedPreferences
  static const String themeMode = 'settings.theme_mode';
  static const String localeCode = 'settings.locale_code';
  static const String onboardingDone = 'app.onboarding_done';
  static const String cachedUser = 'cache.current_user';

  // Local caches (spec §3.1): notifications, essential account
  // data and shipping prices are kept on-device. Reference data
  // (cities/branches/parcel types) is cached the same way so the
  // forms still open offline; the server stays the source of truth
  // and every cached list is refreshed on the next online load.
  static const String cachedNotifications = 'cache.notifications';
  static const String cachedPrices = 'cache.shipping_prices';
  static const String cachedCities = 'cache.reference_cities';
  static const String cachedBranches = 'cache.reference_branches';
  static const String cachedParcelTypes = 'cache.reference_parcel_types';

  // Unified reference payload + ETag (GET /api/reference).
  static const String cachedReference = 'cache.reference_payload';

  // Offline read caches (last successful live response, served
  // only when the network fails, with the stale notice). All of
  // these are cleared on logout — they are the account's data.
  static const String cachedDashboard = 'cache.dashboard';
  static const String cachedShipments = 'cache.shipments';
  static const String cachedShipmentDetails = 'cache.shipment_details';
  static const String cachedProfile = 'cache.profile';
  static const String cachedAddress = 'cache.address';
  static const String cachedAccountEditRequest = 'cache.account_edit_request';
  static const String cachedSuggestions = 'cache.suggestions';

  /// Every account-data cache key, for logout clearing.
  static const List<String> customerDataCaches = [
    cachedNotifications,
    cachedDashboard,
    cachedShipments,
    cachedShipmentDetails,
    cachedProfile,
    cachedAddress,
    cachedAccountEditRequest,
    cachedSuggestions,
  ];
}
