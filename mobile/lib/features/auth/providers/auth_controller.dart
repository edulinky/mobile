import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../models/app_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return const AuthRepository();
});

/// The signed-in uid, or null. Every provider that reads the user's own data —
/// or reads anything the Firestore rules gate on who is asking — must `watch`
/// this, so it is torn down and re-subscribed when the account changes.
///
/// Without it, a provider created during one session outlives it: signing out
/// (or a password reset ending the session) makes its listener fail with
/// permission-denied, and since nothing it depended on changed, it kept showing
/// that error after the next sign-in (tester feedback #15) — or, after switching
/// accounts, kept listening as the previous user.
final currentUidProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider.select((s) => s.valueOrNull?.uid));
});

/// The reactive source of truth for auth state. Emits the current [AppUser]
/// (with the `role` claim resolved) or null when signed out. The router watches
/// this to guard routes.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges().asyncMap((user) async {
    if (user == null) return null;
    final token = await user.getIdTokenResult();
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      role: token.claims?['role'] as String?,
      verifiedStatus: null,
    );
  });
});
