/// Keys for local storage. Sensitive values (tokens) live in secure
/// storage; everything else lives in SharedPreferences.
abstract final class StorageKeys {
  // Secure storage (flutter_secure_storage)
  static const String accessToken = 'auth.access_token';
  static const String refreshToken = 'auth.refresh_token';

  // SharedPreferences
  static const String themeMode = 'settings.theme_mode';
  static const String localeCode = 'settings.locale_code';
  static const String onboardingDone = 'app.onboarding_done';
  static const String cachedUser = 'cache.current_user';
  static const String guestMode = 'auth.guest_mode';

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
}
