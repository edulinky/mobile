/**
 * Options for the functions people wait on: run next to the database.
 *
 * Firestore is in Singapore (asia-southeast1) and cannot be moved. From the
 * default region, us-central1, every query takes about 200 ms, so a function
 * making five in a row spent over a second just waiting.
 *
 * us-central1 stays in the list because builds up to 1.0.0+6 call it there.
 * Remove it once those are no longer used. The app's side of this list is
 * `_nearDatabase` in `firebase_refs.dart`.
 */
export const NEAR_DATABASE = {region: ["asia-southeast1", "us-central1"]};
