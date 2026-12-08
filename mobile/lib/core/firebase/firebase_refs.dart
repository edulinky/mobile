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
  static FirebaseFunctions get functions => FirebaseFunctions.instance;

  /// A Cloud Function, traced: each call's duration and outcome go to Sentry.
  /// Use this rather than `functions.httpsCallable` so no endpoint is missed.
  static TracedCallable callable(String name) =>
      TracedCallable._(name, functions.httpsCallable(name));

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
