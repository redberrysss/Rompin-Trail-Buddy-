const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();
const bucket = admin.storage().bucket();

exports.cleanupDeletedUser = functions.runWith({failurePolicy: true}).auth.user().onDelete(async (user) => {
  const uid = user.uid;

  await Promise.all([
    db.recursiveDelete(db.collection("users").doc(uid)),
    bucket.deleteFiles({prefix: `users/${uid}/`, force: true}),
  ]);

  const collections = [
    "participants",
    "activitySessions",
    "activity_sessions",
    "sessions",
    "observations",
    "observation_records",
    "sensoryRecords",
    "sensory_records",
    "treasureRecords",
    "treasure_records",
    "artworks",
    "artwork_records",
    "discoveries",
    "student_discoveries",
    "uploads",
    "progress",
    "reports",
  ];

  const references = new Map();
  for (const collection of collections) {
    for (const field of ["ownerId", "userId", "participantId"]) {
      const snapshot = await db
        .collectionGroup(collection)
        .where(field, "==", uid)
        .get();
      for (const document of snapshot.docs) {
        references.set(document.ref.path, document.ref);
      }
    }
  }

  const memberSnapshot = await db
    .collectionGroup("members")
    .where("userId", "==", uid)
    .get();
  for (const document of memberSnapshot.docs) {
    references.set(document.ref.path, document.ref);
  }

  const writer = db.bulkWriter();
  // close() drains the queue but does not reject for individual failed writes.
  // Attach handlers immediately so failures are observed and trigger a retry.
  const outcomes = Promise.allSettled(
    Array.from(references.values(), (reference) => writer.delete(reference)),
  );
  await writer.close();
  const failed = (await outcomes).filter((result) => result.status === "rejected");
  if (failed.length > 0) {
    throw new AggregateError(
      failed.map((result) => result.reason),
      "Account cleanup contains failed document deletions",
    );
  }

  functions.logger.info("Deleted all owned data for Firebase Auth user", {
    uid,
    relatedDocuments: references.size,
  });
});
