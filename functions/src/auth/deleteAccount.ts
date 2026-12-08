import {HttpsError} from "firebase-functions/v2/https";
import {logger} from "firebase-functions/v2";
import {FieldValue, Query} from "firebase-admin/firestore";
import {auth, db, storage} from "../shared/admin";
import {sendMail} from "../shared/mailer";
import {onCall} from "../shared/monitoring";

/**
 * Permanently deletes the caller's account and the data tied to it.
 *
 * Required by App Store Guideline 5.1.1(v): an app that lets people create an
 * account must let them delete it from inside the app — not "email us".
 *
 * **What goes:** the profile, photos, certificates, swipes (sent and received),
 * quota, notifications, blocks, matches *with their whole chat history*, reviews
 * written by or about them, job applications, and — for an institution — its
 * job cards. A match is deleted for both people: one half of a conversation with
 * a deleted account is not something the other person can use, and the messages
 * are the deleted person's data too.
 *
 * **What stays, deliberately:** `reports/` and `auditLog/`. Deleting your account
 * must not erase a report someone filed against you, or an admin's record of
 * banning you — that is exactly when they matter. The privacy policy has to say so.
 *
 * **Order matters.** Data first, the Firebase Auth user last. If anything fails
 * part-way the user is still signed in and can simply tap Delete again; every
 * step is safe to repeat. Deleting the Auth user first would orphan the rest with
 * nobody able to retry.
 *
 * An App Store / Play subscription is NOT cancelled by this — only the store can
 * do that. The app warns the user before they confirm.
 */
export const deleteAccount = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "You must be signed in.");
  }
  // Admin accounts are created out-of-band and hold the audit trail together;
  // they are not something to delete with one tap from a phone.
  if (request.auth?.token.role === "admin") {
    throw new HttpsError(
      "failed-precondition",
      "Admin accounts cannot be deleted from the app."
    );
  }

  const userRef = db.collection("users").doc(uid);
  // Read before anything is deleted — the address goes with the account.
  const userSnap = await userRef.get();
  const email =
    (userSnap.get("email") as string | undefined) ||
    (request.auth?.token.email as string | undefined) ||
    "";
  const name = (userSnap.get("display_name") as string | undefined) || "";

  // Matches (both sides) + their messages.
  const matches = await db
    .collection("matches")
    .where("participants", "array-contains", uid)
    .get();
  for (const m of matches.docs) await db.recursiveDelete(m.ref);

  // Swipes they sent, and swipes others sent them. The received side uses the
  // same (target_id, liked) collection-group index as getCandidates.
  await db.recursiveDelete(db.collection("swipes").doc(uid));
  for (const liked of [true, false]) {
    await deleteAll(
      db.collectionGroup("sent")
        .where("target_id", "==", uid)
        .where("liked", "==", liked)
    );
  }

  await db.collection("swipeQuotas").doc(uid).delete();
  await db.recursiveDelete(db.collection("notifications").doc(uid));
  await db.recursiveDelete(db.collection("blocks").doc(uid));

  // Reviews by or about them. onReviewWritten moves the other teacher's rating
  // as each one goes, and does nothing for a user doc that no longer exists.
  await deleteAll(db.collection("reviews").where("reviewer_id", "==", uid));
  await deleteAll(db.collection("reviews").where("target_id", "==", uid));

  // A teacher's applications — give the job card its count back.
  const applied = await db
    .collection("applications")
    .where("teacher_id", "==", uid)
    .get();
  for (const a of applied.docs) {
    const jobRef = db.collection("jobCards").doc(a.get("job_id") as string);
    await db.runTransaction(async (tx) => {
      const job = await tx.get(jobRef);
      if (job.exists) {
        tx.update(jobRef, {applicant_count: FieldValue.increment(-1)});
      }
      tx.delete(a.ref);
    });
  }

  // An institution's job cards and the applications made to them.
  await deleteAll(db.collection("applications").where("inst_id", "==", uid));
  await deleteAll(db.collection("jobCards").where("inst_id", "==", uid));

  // Photos and certificates.
  const bucket = storage.bucket();
  for (const prefix of ["avatars", "gallery", "certs"]) {
    await bucket.deleteFiles({prefix: `${prefix}/${uid}/`});
  }

  await userRef.delete();

  try {
    await auth.deleteUser(uid);
  } catch (e) {
    // Already gone (a retry after a timeout) is success, not failure.
    if ((e as {code?: string}).code !== "auth/user-not-found") throw e;
  }

  // Sent only once the deletion has actually succeeded, so it is never a false
  // "it's done". Best effort — the account is already gone either way.
  if (email) {
    try {
      await sendMail({
        to: email,
        subject: "Your EduLinky account has been deleted",
        body:
          `Hi${name ? ` ${name}` : ""},\n\n` +
          "This confirms that your EduLinky account and the data tied to it " +
          "have been permanently deleted.\n\n" +
          "If you had a subscription through the App Store or Google Play, " +
          "deleting your account does not cancel it. Please cancel it in your " +
          "App Store or Google Play account settings so you aren't charged " +
          "again.\n\n" +
          "If you didn't ask for this, reply to this email.\n\n" +
          "— The EduLinky team",
      });
    } catch (e) {
      logger.warn("deleteAccount: confirmation email failed", {uid, e});
    }
  }

  logger.info("deleteAccount", {
    uid,
    role: request.auth?.token.role,
    matches: matches.size,
  });
  return {ok: true};
});

/** Deletes every document a query matches, in batches of 400. */
async function deleteAll(query: Query): Promise<void> {
  for (;;) {
    const snap = await query.limit(400).get();
    if (snap.empty) return;
    const batch = db.batch();
    snap.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
  }
}
