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

  /// POST /register (multipart) — 201 `{user, message}`, NO
  /// session: new accounts start suspended pending activation,
  /// so a successful register leads to the waiting screen.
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

  /// POST /logout (best effort) + clears the local session.
  Future<Result<void>> logout();

  /// The user from a previous session, if tokens still exist:
  /// cached copy first, refreshed from GET /user when possible.
  Future<Result<AppUser?>> restoreSession();

  /// Guest mode: no account, the shell opens read-only-ish and
  /// the account tab invites signing in.
  Future<Result<void>> enterGuestMode();
  Future<bool> get isGuest;
  Future<Result<void>> exitGuestMode();
}
