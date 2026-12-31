import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';
import '../entities/phone_verification.dart';
import '../entities/registration_data.dart';

/// The auth contract the presentation layer depends on. The data
/// layer implements it against the Laravel backend; swapping the
/// backend (or adding an offline mode) touches nothing above it.
abstract interface class AuthRepository {
  /// POST /login — flat session response; tokens are persisted
  /// by the repository, the user is returned.
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  });

  /// POST /register (identity images direct to R2, INT-003) — 201 `{user, message}`, NO
  /// session: new accounts start pending activation; the flow
  /// signs in automatically and opens the normal shell in its
  /// disabled pending state (no waiting screen).
  /// Requires the phone-verification token from
  /// [verifyPhoneCode] (Phase 8).
  Future<Result<AppUser>> register(RegistrationData data);

  /// POST /auth/phone/send-code — stores a fresh 6-digit code for
  /// [phone] (hashed, DB only; nothing sends an SMS). A resend
  /// inside 15 minutes fails with the remaining wait.
  Future<Result<PhoneCodeSent>> sendPhoneCode(String phone);

  /// POST /auth/phone/verify — checks the code the user typed
  /// against the stored hash; returns the registration token.
  /// A wrong code is a failure the UI shows inline, on the same
  /// screen; five wrong attempts lock the code until a new one
  /// is requested.
  Future<Result<PhoneVerificationToken>> verifyPhoneCode({
    required String phone,
    required String code,
  });

  /// POST /auth/forgot-password {phone} — public. Asks the backend
  /// to store a reset code for the account and text it by SMS.
  /// Returns the backend's display message when it sends one.
  Future<Result<String?>> forgotPassword({required String phone});

  /// POST /auth/reset-password {phone, code, new_password,
  /// new_password_confirmation} — public. Sets a new password using
  /// the SMS code from [forgotPassword]; no session is created,
  /// the user signs in with the new password afterwards.
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  });

  /// POST /me/password {current_password, new_password,
  /// new_password_confirmation} — authenticated. The signed-in
  /// customer changes their own password (profile editing stays
  /// as it is; this only rotates the credential).
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  });

  /// POST /logout (best effort) + clears the local session.
  Future<Result<void>> logout();

  /// The user from a previous session, if tokens still exist:
  /// cached copy first, refreshed from GET /user when possible.
  Future<Result<AppUser?>> restoreSession();

  /// Re-reads the signed-in user from the server (GET /user) and
  /// caches it — how a pending-activation account unlocks once
  /// the admin activates it. Null when the session is gone.
  Future<Result<AppUser?>> refreshCurrentUser();
}

/// Terms acceptance, kept as its own contract beside
/// [AuthRepository]: POST /auth/terms/accept records the
/// agreement server-side and returns the updated user (with
/// `terms_accepted_at` set), who may then enter the app.
abstract interface class TermsRepository {
  Future<Result<AppUser>> acceptTerms();
}
