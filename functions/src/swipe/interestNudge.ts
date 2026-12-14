import {logger} from "firebase-functions/v2";
import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {distanceBetween} from "geofire-common";
import {db} from "../shared/admin";
import {notify} from "../shared/notify";
import {DEFAULT_RADIUS_KM} from "./getCandidates";

/** At most one nudge per person per day, however many people like them. */
const NUDGE_INTERVAL_MS = 24 * 60 * 60 * 1000;

type Data = FirebaseFirestore.DocumentData;

/** Whether the liker can turn up in the target's deck at its default radius. */
function canSurface(liker: Data, target: Data): boolean {
  // An unapproved teacher has no deck to open.
  if (target.role === "teacher" && target.verified_status !== "approved") {
    return false;
  }
  const a = liker.geo_location;
  const b = target.geo_location;
  if (typeof a?.lat !== "number" || typeof a?.lng !== "number" ||
      typeof b?.lat !== "number" || typeof b?.lng !== "number") {
    return false;
  }
  return distanceBetween([a.lat, a.lng], [b.lat, b.lng]) <= DEFAULT_RADIUS_KM;
}

/**
 * Tells someone they were liked, WITHOUT saying by whom.
 *
 * Who liked you stays private until you like back, so nothing here may identify
 * the liker: no name, and no uid in `data` (the app can read that).
 *
 * Best effort: a failure must never fail the swipe that triggered it.
 */
export async function sendInterestNudge(
  likerId: string,
  targetId: string
): Promise<void> {
  try {
    const [liker, target, blockedByTarget, blockedByLiker] = await Promise.all([
      db.collection("users").doc(likerId).get(),
      db.collection("users").doc(targetId).get(),
      db.collection("blocks").doc(targetId).collection("blocked").doc(likerId)
        .get(),
      db.collection("blocks").doc(likerId).collection("blocked").doc(targetId)
        .get(),
    ]);
    if (blockedByTarget.exists || blockedByLiker.exists) return;
    // Never send someone to a deck that cannot show them the person.
    if (!canSurface(liker.data() ?? {}, target.data() ?? {})) return;

    // Claimed in a transaction, so two likes at once still send one nudge.
    const ref = db.collection("swipeQuotas").doc(targetId);
    const claimed = await db.runTransaction(async (tx) => {
      const last = (await tx.get(ref)).get("interest_nudged_at") as
        | Timestamp
        | undefined;
      if (last && Date.now() - last.toMillis() < NUDGE_INTERVAL_MS) return false;
      tx.set(
        ref,
        {interest_nudged_at: FieldValue.serverTimestamp()},
        {merge: true}
      );
      return true;
    });
    if (!claimed) return;

    const who = target.get("role") === "teacher" ? "students" : "teachers";
    await notify({
      uid: targetId,
      type: "interest",
      title: "Someone is interested in you",
      body: `Open EduLinky to see new ${who}.`,
    });
  } catch (e) {
    logger.warn("interest nudge failed", {targetId, e});
  }
}
