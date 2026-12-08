import * as Sentry from "@sentry/node";
import {logger} from "firebase-functions/v2";
import * as https from "firebase-functions/v2/https";
import * as firestore from "firebase-functions/v2/firestore";

// Error monitoring (Sentry) for every function.
//
// Functions import their trigger (`onCall`, `onRequest`, `onDocument*`) from
// HERE instead of firebase-functions. Each is the real trigger with the handler
// wrapped: an unexpected failure is reported to Sentry, then rethrown, so the
// function behaves exactly as before. Off when SENTRY_DSN is unset.
//
// Expected HttpsErrors — validation, quota, "not your card" — are a normal
// answer to a request, not a fault, and are not reported.
//
// Privacy: the caller's uid at most. No request data (it carries chat text,
// names and emails) and no default PII.

const DSN = process.env.SENTRY_DSN ?? "";

if (DSN) {
  Sentry.init({
    dsn: DSN,
    environment: process.env.SENTRY_ENVIRONMENT ?? "production",
    // Collect nothing from requests: bodies carry chat text, names and
    // emails; headers carry the RevenueCat secret; the unsubscribe link's
    // query carries its token. The uid is set explicitly in report().
    dataCollection: {
      userInfo: false,
      cookies: false,
      httpHeaders: false,
      httpBodies: [],
      urlQueryParams: false,
    },
    // Errors only. Client-side tracing already times every call.
    tracesSampleRate: 0,
  });
}

const EXPECTED_CODES = new Set<string>([
  "invalid-argument",
  "failed-precondition",
  "not-found",
  "already-exists",
  "resource-exhausted",
  "cancelled",
  "out-of-range",
  "permission-denied",
  "unauthenticated",
]);

async function report(error: unknown, uid?: string): Promise<void> {
  if (!DSN) return;
  if (error instanceof https.HttpsError && EXPECTED_CODES.has(error.code)) {
    return;
  }
  try {
    Sentry.withScope((scope) => {
      // FUNCTION_TARGET is the exported function's name on 2nd-gen functions.
      scope.setTag("function", process.env.FUNCTION_TARGET ?? "unknown");
      if (uid) scope.setUser({id: uid});
      Sentry.captureException(error);
    });
    // The instance may be frozen as soon as the handler returns; send now.
    await Sentry.flush(2000);
  } catch (e) {
    logger.warn("monitoring: could not report to Sentry", e);
  }
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
type Handler = (...args: any[]) => any;

function wrap<H extends Handler>(handler: H): H {
  return (async (...args: Parameters<H>) => {
    try {
      return await handler(...args);
    } catch (e) {
      const uid = (args[0] as {auth?: {uid?: string}} | undefined)?.auth?.uid;
      await report(e, uid);
      throw e;
    }
  }) as H;
}

/** Wraps the last argument (the handler) of a trigger's (opts?, handler). */
function wrapTrigger<T extends Handler>(trigger: T): T {
  return ((...args: unknown[]) => {
    const i = args.length - 1;
    const wrapped = [...args];
    wrapped[i] = wrap(args[i] as Handler);
    return trigger(...wrapped);
  }) as T;
}

export const onCall = wrapTrigger(https.onCall);
export const onRequest = wrapTrigger(https.onRequest);
export const onDocumentCreated = wrapTrigger(firestore.onDocumentCreated);
export const onDocumentUpdated = wrapTrigger(firestore.onDocumentUpdated);
export const onDocumentWritten = wrapTrigger(firestore.onDocumentWritten);
