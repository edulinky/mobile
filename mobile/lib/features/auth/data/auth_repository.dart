import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/firebase/firebase_refs.dart';

/// Thin wrapper over FirebaseAuth + the auth Cloud Functions. Keeps Firebase
/// types out of the UI layer.
class AuthRepository {
  const AuthRepository();

  /// We only need the email scope for Firebase auth; the iOS/Android client id
  /// is read from `GoogleService-Info.plist` / `google-services.json`, so it is
  /// not passed here.
  static final GoogleSignIn _google = GoogleSignIn(scopes: const ['email']);

  /// Emits on sign-in/out AND on token refresh — the latter is how a freshly set
  /// role claim reaches the app after [completeRegistration].
  Stream<User?> authStateChanges() => Fb.auth.userChanges();

  User? get currentUser => Fb.auth.currentUser;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return Fb.auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> createAccount({
    required String email,
    required String password,
  }) {
    return Fb.auth
        .createUserWithEmailAndPassword(email: email, password: password);
  }

  /// Calls the `completeRegistration` Cloud Function, then force-refreshes the
  /// ID token so the new `role` claim is immediately available.
  Future<void> completeRegistration({
    required String role,
    required String displayName,
    required String city,
    required double lat,
    required double lng,
    required String placeId,
    required bool termsAccepted,
    String primarySubject = '',
  }) async {
    final callable = Fb.callable('completeRegistration');
    await callable.call<Object?>({
      'role': role,
      'displayName': displayName,
      'city': city,
      'lat': lat,
      'lng': lng,
      'placeId': placeId,
      'termsAccepted': termsAccepted,
      'primarySubject': primarySubject,
    });
    await Fb.auth.currentUser?.getIdToken(true);
  }

  /// Runs the native Google account picker and signs the user into Firebase.
  ///
  /// Returns `null` when the user backs out of the picker — a cancellation, not
  /// an error, so callers stay silent. A brand-new Google user is signed in but
  /// has **no `role` claim**; the caller must route them through role selection
  /// (`/register/2`) so `completeRegistration` can finish the account.
  Future<UserCredential?> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) return null; // user dismissed the picker
    final auth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: auth.accessToken,
      idToken: auth.idToken,
    );
    return Fb.auth.signInWithCredential(credential);
  }

  /// Sign in with Apple.
  ///
  /// Hands the whole flow to the Firebase SDK: it presents the native sheet,
  /// generates and validates the nonce, and exchanges the credential internally.
  /// We deliberately do NOT build the credential by hand from
  /// `sign_in_with_apple` + `OAuthProvider('apple.com')`: that path reproducibly
  /// failed against this project with `invalid-credential` / "Invalid OAuth
  /// response from apple.com" even though the identity token was valid (correct
  /// `aud`, matching nonce) and every Firebase/Apple config value was verified.
  /// `signInWithProvider` just works — see the Apple provider config in the
  /// Firebase console (Services ID + Team ID + Key ID + private key are required,
  /// and are correct).
  ///
  /// Returns `null` when the user cancels — not an error. A brand-new Apple user
  /// is signed in with **no `role` claim** and must be routed through role
  /// selection (`/register/2`). The `name` scope makes Firebase populate
  /// `displayName` on the first sign-in (Apple only sends the name once).
  Future<UserCredential?> signInWithApple() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    try {
      return await Fb.auth.signInWithProvider(provider);
    } on FirebaseAuthException catch (e) {
      // The user dismissing the native sheet is a cancel, not an error.
      if (e.code == 'canceled' ||
          e.code == 'web-context-canceled' ||
          e.code == 'user-cancelled') {
        return null;
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    // Sign out of Google too, so the next person on this phone gets the account
    // picker instead of being silently signed back into the previous account.
    try {
      await _google.signOut();
    } catch (_) {
      // Not worth failing a sign-out over.
    }
    await Fb.auth.signOut();
  }

  /// Permanently deletes the signed-in account via the `deleteAccount` Cloud
  /// Function, which removes the user's data and then the Auth user.
  ///
  /// For an Apple account we first revoke the Sign in with Apple token — Apple
  /// requires it on account deletion, or the app stays listed under the user's
  /// Apple ID. Revoking needs a fresh authorization code, so the Apple sheet is
  /// shown once more. Returns `false` if the user cancels that sheet.
  Future<bool> deleteAccount() async {
    final user = Fb.auth.currentUser;
    if (user == null) return false;

    if (user.providerData.any((p) => p.providerId == 'apple.com')) {
      final UserCredential cred;
      try {
        cred = await user.reauthenticateWithProvider(AppleAuthProvider());
      } on FirebaseAuthException catch (e) {
        if (e.code == 'canceled' ||
            e.code == 'web-context-canceled' ||
            e.code == 'user-cancelled') {
          return false;
        }
        rethrow;
      }
      final code = cred.additionalUserInfo?.authorizationCode;
      if (code != null) await Fb.auth.revokeTokenWithAuthorizationCode(code);
    }

    await Fb.callable('deleteAccount').call<Object?>();
    return true;
  }

  Future<void> sendPasswordReset(String email) =>
      Fb.auth.sendPasswordResetEmail(email: email);

  /// Rolls back a half-finished registration (auth account created but
  /// `completeRegistration` failed) so the user can retry cleanly.
  Future<void> deleteCurrentUser() async {
    try {
      await Fb.auth.currentUser?.delete();
    } catch (_) {
      // Best-effort cleanup; ignore (e.g. requires-recent-login).
    }
  }
}
