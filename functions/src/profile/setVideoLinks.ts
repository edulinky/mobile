import {HttpsError} from "firebase-functions/v2/https";
import {logger} from "firebase-functions/v2";
import {db} from "../shared/admin";
import {isAllowedVideoUrl, VIDEO_URL_ERROR} from "../shared/videoUrls";
import {onCall} from "../shared/monitoring";

const MAX_VIDEOS = 4;

// Embedded in a WebView shown to other users, so the host allowlist in
// shared/videoUrls is why video_links is not client-writable in the rules.

/** Replaces the teacher's video links with a validated list. */
export const setVideoLinks = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "You must be signed in.");
  }

  const raw = request.data?.links;
  if (!Array.isArray(raw)) {
    throw new HttpsError("invalid-argument", "links must be an array.");
  }
  const links = raw
    .filter((l): l is string => typeof l === "string")
    .map((l) => l.trim())
    .filter((l) => l.length > 0);

  if (links.length > MAX_VIDEOS) {
    throw new HttpsError(
      "invalid-argument",
      `At most ${MAX_VIDEOS} videos are allowed.`
    );
  }
  const bad = links.find((l) => !isAllowedVideoUrl(l));
  if (bad) {
    throw new HttpsError("invalid-argument", VIDEO_URL_ERROR);
  }

  await db.collection("users").doc(uid).update({video_links: links});
  logger.info("setVideoLinks", {uid, count: links.length});
  return {ok: true, links};
});
