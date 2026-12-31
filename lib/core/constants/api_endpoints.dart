/// Laravel (ydan-biad-backend) API endpoints — 1:1 with `routes/api.php`.
/// Paths only, without the base URL (which already ends in `/api`).
abstract final class ApiEndpoints {
  // Public auth (throttled: register 10/min, login & refresh 5/min)
  static const String register = '/register';
  static const String login = '/login';
  static const String refresh = '/auth/refresh';

  // Password recovery / change (Ahmed, 2026-12-17). Forgot + reset
  // are public (phone is the identity; the reset code arrives by
  // SMS); changing the password (POST /me/password) needs the
  // signed-in session.
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String changePassword = '/me/password';

  // Pre-registration phone verification (Phase 8): the code is
  // stored hashed in the DB only — nothing here sends an SMS.
  static const String sendPhoneCode = '/auth/phone/send-code';
  static const String verifyPhoneCode = '/auth/phone/verify';

  // Direct-to-R2 identity upload before registration (INT-003):
  // requires the verified phone + token; answers either a
  // presigned PUT (`direct_upload: true`) or, when the backend
  // uploads disk is not R2/S3, `direct_upload: false` (HTTP 400),
  // in which case registration falls back to multipart FormData.
  static const String presignRegistrationUpload =
      '/uploads/presign-registration';

  // Unified reference payload (statuses/company/terms/FAQ/
  // limits, ETag-cached; backend PR #123)
  static const String reference = '/reference';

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

  // Terms acceptance (Ahmed, 2027-01-01): a signed-in customer
  // whose `terms_accepted_at` is null must agree in the
  // non-dismissible popup before entering the app.
  static const String acceptTerms = '/auth/terms/accept';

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

  // Phase 8 — recipient lookup + parcel-type requests (customer role)
  static const String recipientSearch = '/customer/recipients/search';
  static const String parcelTypeRequest = '/customer/parcel-types/request';

  // Phase 8 — open pickup dates for a branch (holidays + closed
  // working days excluded server-side).
  static String branchAvailableDates(Object branchId) =>
      '/branches/$branchId/available-dates';

  // The customer's ONE saved address (backend upserts on POST).
  static const String customerAddresses = '/customer/addresses';

  // Account-edit requests: personal data is never changed
  // directly — the customer submits a request and the admin
  // approves or rejects it (with a reason).
  static const String accountEditRequests = '/customer/account-edit-requests';
  static const String myAccountEditRequest =
      '/customer/account-edit-requests/mine';

  // Suggestions & reports to the admin.
  static const String customerSuggestions = '/customer/suggestions';

  // Shipments lifecycle
  static const String customerShipments = '/customer/shipments';
  static String customerShipmentById(Object id) => '/customer/shipments/$id';
  static String trackShipment(String trackingNumber) =>
      '/customer/shipments/track/$trackingNumber';
  static String toggleFavoriteShipment(Object id) =>
      '/customer/shipments/$id/favorite';
  static String verifyShipmentReceipt(Object id) =>
      '/customer/shipments/$id/verify-receipt';

  // Sender actions while awaiting pickup (edit / hard delete /
  // cancel), and reactivating a cancelled shipment.
  static String cancelShipment(Object id) => '/customer/shipments/$id/cancel';
  static String uncancelShipment(Object id) =>
      '/customer/shipments/$id/uncancel';

  // Home delivery (request once at the destination branch, cancel
  // while it still waits there).
  static String requestHomeDelivery(Object id) =>
      '/customer/shipments/$id/request-home-delivery';
  static String cancelHomeDelivery(Object id) =>
      '/customer/shipments/$id/cancel-home-delivery';

  // Notifications
  static const String customerNotifications = '/customer/notifications';
  static String markNotificationRead(Object id) =>
      '/customer/notifications/$id/read';
  static const String markAllNotificationsRead =
      '/customer/notifications/read-all';
}
