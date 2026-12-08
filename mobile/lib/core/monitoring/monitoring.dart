import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Crash + API monitoring (Sentry).
///
/// Off unless `SENTRY_DSN` is passed via `--dart-define-from-file`, so a local
/// run without it behaves exactly as before.
///
/// **Privacy:** Sentry gets the Firebase uid and role — never a name, email or
/// message text. `sendDefaultPii` stays off, no screenshots or view hierarchy
/// (screens show chat and profiles), and every event and breadcrumb passes
/// through [_scrub] on the way out.
const _kDsn = String.fromEnvironment('SENTRY_DSN');

bool get monitoringEnabled => _kDsn.isNotEmpty;

/// Wraps app start-up: runs [appRunner] inside Sentry when enabled, so
/// uncaught Dart, Flutter-framework and native iOS/Android crashes are caught.
Future<void> runWithMonitoring(FutureOr<void> Function() appRunner) async {
  if (!monitoringEnabled) {
    await appRunner();
    return;
  }
  await SentryFlutter.init(
    (o) {
      o.dsn = _kDsn;
      // The release (edulinky@1.0.0+N) is read from the build, so every crash
      // maps to one TestFlight build.
      o.environment = kReleaseMode
          ? const String.fromEnvironment('SENTRY_ENV', defaultValue: 'beta')
          : 'dev';
      // Every call is traced during the beta; lower this for production.
      o.tracesSampleRate = 1.0;
      o.sendDefaultPii = false;
      // Screens show chat and profiles: no screenshots. (The view-hierarchy
      // attachment is off by default in this SDK version — keep it that way.)
      o.attachScreenshot = false;
      o.beforeSend = (event, hint) {
        for (final ex in event.exceptions ?? const <SentryException>[]) {
          ex.value = _scrub(ex.value);
        }
        event.message?.formatted = _scrub(event.message?.formatted) ?? '';
        return event;
      };
      o.beforeBreadcrumb = (crumb, hint) {
        if (crumb == null) return null;
        crumb.message = _scrub(crumb.message);
        return crumb;
      };
    },
    appRunner: appRunner,
  );
}

final _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+');

/// Removes email addresses from free text (exception messages and logs can
/// carry one, e.g. an auth error quoting the address).
String? _scrub(String? text) => text?.replaceAll(_email, '[email]');

/// Ties events to the signed-in account — uid and role only — or clears it on
/// sign-out so the next person's crashes are not attributed to the last one.
Future<void> setMonitoringUser({String? uid, String? role}) async {
  if (!monitoringEnabled) return;
  await Sentry.configureScope((scope) => scope.setUser(
        uid == null ? null : SentryUser(id: uid, data: {'role': ?role}),
      ));
}

/// Callable error codes that are part of normal use — a quota running out, a
/// form the server rejects, a retry of something already done. They become
/// breadcrumbs (context for a later crash), not issues, or the feed would be
/// all noise. Anything else — internal, unavailable, deadline-exceeded,
/// permission-denied (often App Check) — is reported.
const _expectedCallableCodes = {
  'invalid-argument',
  'failed-precondition',
  'not-found',
  'already-exists',
  'resource-exhausted',
  'cancelled',
  'out-of-range',
};

/// Runs one Cloud Function call inside a Sentry span: name, duration and
/// outcome, so slow or failing endpoints show up per function.
Future<T> traceCallable<T>(String name, Future<T> Function() call) async {
  if (!monitoringEnabled) return call();
  final parent = Sentry.getSpan();
  final span = parent?.startChild('function.call', description: name) ??
      Sentry.startTransaction(name, 'function.call', bindToScope: false);
  try {
    final result = await call();
    span.status = const SpanStatus.ok();
    return result;
  } on FirebaseFunctionsException catch (e, st) {
    span.status = _statusFor(e.code);
    if (_expectedCallableCodes.contains(e.code)) {
      Sentry.addBreadcrumb(Breadcrumb(
        category: 'function.call',
        message: '$name → ${e.code}',
        level: SentryLevel.info,
      ));
    } else {
      Sentry.captureException(e,
          stackTrace: st,
          withScope: (s) => s
            ..setTag('function', name)
            ..setTag('function.code', e.code));
    }
    rethrow;
  } catch (e, st) {
    span.status = const SpanStatus.internalError();
    Sentry.captureException(e,
        stackTrace: st, withScope: (s) => s.setTag('function', name));
    rethrow;
  } finally {
    await span.finish();
  }
}

SpanStatus _statusFor(String code) => switch (code) {
      'invalid-argument' => const SpanStatus.invalidArgument(),
      'failed-precondition' => const SpanStatus.failedPrecondition(),
      'not-found' => const SpanStatus.notFound(),
      'already-exists' => const SpanStatus.alreadyExists(),
      'resource-exhausted' => const SpanStatus.resourceExhausted(),
      'permission-denied' => const SpanStatus.permissionDenied(),
      'unauthenticated' => const SpanStatus.unauthenticated(),
      'deadline-exceeded' => const SpanStatus.deadlineExceeded(),
      'unavailable' => const SpanStatus.unavailable(),
      'cancelled' => const SpanStatus.cancelled(),
      _ => const SpanStatus.internalError(),
    };

/// Reports a provider that fails — e.g. a Firestore listener answering
/// permission-denied. Those errors are shown on screen and never thrown, so
/// without this a whole class of bug (tester feedback #15: every data screen
/// failing after sign-in) is invisible until someone reports it.
final class MonitoringProviderObserver extends ProviderObserver {
  const MonitoringProviderObserver();

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    if (!monitoringEnabled) return;
    Sentry.captureException(error,
        stackTrace: stackTrace,
        withScope: (s) =>
            s.setTag('provider', provider.name ?? provider.runtimeType.toString()));
  }
}
