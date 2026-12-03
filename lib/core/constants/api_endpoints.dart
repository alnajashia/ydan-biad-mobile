/// Laravel (ydan-biad-backend) API endpoints — 1:1 with `routes/api.php`.
/// Paths only, without the base URL (which already ends in `/api`).
abstract final class ApiEndpoints {
  // Public auth (throttled: register 10/min, login & refresh 5/min)
  static const String register = '/register';
  static const String login = '/login';
  static const String refresh = '/auth/refresh';

  // Public customer reference data
  static const String refCities = '/customer/reference/cities';
  static const String refBranches = '/customer/reference/branches';
  static const String refPrices = '/customer/reference/prices';
  static const String refParcelTypes = '/customer/reference/parcel-types';

  // Authenticated (Sanctum)
  static const String logout = '/logout';
  static const String logoutAll = '/logout-all';
  static const String currentUser = '/user';
  static const String me = '/me';

  // Users — admin only (role:admin), accounts must be active
  static const String users = '/users';
  static String userById(Object id) => '/users/$id';
  static String activateUser(Object id) => '/users/$id/activate';
  static String suspendUser(Object id) => '/users/$id/suspend';

  // Customers CRUD
  static const String customers = '/customers';
  static String customerById(Object id) => '/customers/$id';

  // Customer mobile app feature endpoints
  static const String customerDashboard = '/customer/dashboard';
  static const String customerProfile = '/customer/profile';
  static const String customerSendOtp = '/customer/phone/send-otp';
  static const String customerVerifyOtp = '/customer/phone/verify-otp';

  // Saved addresses
  static const String customerAddresses = '/customer/addresses';
  static String customerAddressById(Object id) => '/customer/addresses/$id';

  // Shipments lifecycle
  static const String customerShipments = '/customer/shipments';
  static String customerShipmentById(Object id) => '/customer/shipments/$id';
  static String trackShipment(String trackingNumber) =>
      '/customer/shipments/track/$trackingNumber';
  static String toggleFavoriteShipment(Object id) =>
      '/customer/shipments/$id/favorite';
  static String verifyShipmentReceipt(Object id) =>
      '/customer/shipments/$id/verify-receipt';

  // Notifications
  static const String customerNotifications = '/customer/notifications';
  static String markNotificationRead(Object id) =>
      '/customer/notifications/$id/read';
  static const String markAllNotificationsRead =
      '/customer/notifications/read-all';
}
