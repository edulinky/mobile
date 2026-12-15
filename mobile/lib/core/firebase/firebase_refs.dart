import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../monitoring/monitoring.dart';

/// Shared singletons for Firebase services, so features import one place instead
/// of reaching for `FirebaseFirestore.instance` etc. directly.
class Fb {
  Fb._();

  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static FirebaseStorage get storage => FirebaseStorage.instance;

  /// Functions that run next to the database, in Singapore; the rest are in
  /// us-central1, where every query adds about 200 ms. Must match the ones
  /// using `NEAR_DATABASE` in `functions/src/shared/regions.ts`.
  static const _nearDatabase = {
    'getCandidates',
    'getSwipeQuota',
    'recordSwipe',
    'getJobCards',
    'markMatchRead',
  };

  /// A Cloud Function, traced: each call's duration and outcome go to Sentry.
  /// Use this rather than `FirebaseFunctions` directly, so no endpoint is
  /// missed and each is called in the right region.
  static TracedCallable callable(String name) {
    final functions = _nearDatabase.contains(name)
        ? FirebaseFunctions.instanceFor(region: 'asia-southeast1')
        : FirebaseFunctions.instance;
    return TracedCallable._(name, functions.httpsCallable(name));
  }

  // Common collection references (expanded as the schema lands in Phase 3+).
  static CollectionReference<Map<String, dynamic>> get users =>
      db.collection('users');
}

/// [HttpsCallable] with monitoring — same `call` signature, so call sites read
/// exactly as before.
class TracedCallable {
  TracedCallable._(this.name, this._inner);

  final String name;
  final HttpsCallable _inner;

  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) =>
      traceCallable(name, () => _inner.call<T>(parameters));
}
