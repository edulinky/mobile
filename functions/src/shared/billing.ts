import {HttpsError} from "firebase-functions/v2/https";
import {db} from "./admin";

/**
 * `config/billing` — business switches for payments, changed in the Firestore
 * console (or later the admin panel) with **no app release and no redeploy**.
 *
 * - `institution_subscription_required` (default **false**): when true, an
 *   institution must have an active subscription to publish a job card. Drafts
 *   are always allowed, so a school can write its first post before paying.
 *
 * Whether institutions pay at launch is still an open decision (LAUNCH_TODO), so
 * it is a switch, not code. Signed-in clients may READ this doc (rules) so the
 * app can show or hide the institution subscription card; only the Admin SDK
 * writes it.
 */
export interface BillingConfig {
  institutionSubscriptionRequired: boolean;
}

const DEFAULTS: BillingConfig = {institutionSubscriptionRequired: false};

// A short cache: this is read on every publish, and changes to it are rare.
let cached: {value: BillingConfig; at: number} | null = null;
const TTL_MS = 60_000;

export async function billingConfig(): Promise<BillingConfig> {
  if (cached && Date.now() - cached.at < TTL_MS) return cached.value;
  let value = DEFAULTS;
  try {
    const snap = await db.doc("config/billing").get();
    value = {
      institutionSubscriptionRequired:
        snap.get("institution_subscription_required") === true,
    };
  } catch {
    // Fail open to the default (free). A config read failing must not stop
    // every school from posting.
  }
  cached = {value, at: Date.now()};
  return value;
}

/**
 * Throws `failed-precondition` with `details.reason = "subscription_required"`
 * when an institution without a subscription tries to publish. The app looks
 * for that reason and opens the paywall instead of showing an error.
 */
export async function assertCanPublish(subStatus: unknown): Promise<void> {
  const {institutionSubscriptionRequired} = await billingConfig();
  if (!institutionSubscriptionRequired) return;
  if (subStatus === "premium") return;
  throw new HttpsError(
    "failed-precondition",
    "Subscribe to publish job posts. You can still save drafts.",
    {reason: "subscription_required"}
  );
}
