const { initializeApp } = require("firebase-admin/app");
const { FieldValue, getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const { setGlobalOptions } = require("firebase-functions/v2");
const {
  onDocumentCreated,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");

initializeApp();

// Admin messaging reaches the real FCM service even from the emulator.
const EMULATED =
  process.env.FUNCTIONS_EMULATOR === "true" ||
  (process.env.GCLOUD_PROJECT ?? "").startsWith("demo-");
setGlobalOptions({ maxInstances: 10 });

const db = getFirestore();
const ALREADY_EXISTS = 6;
const MAX_EVENT_AGE_MS = 60 * 60 * 1000;
const DEAD_TOKEN_CODES = [
  "messaging/registration-token-not-registered",
  "messaging/invalid-registration-token",
];

exports.onTrackAdded = onDocumentCreated(
  { document: "rooms/{roomId}/tracks/{trackId}", retry: true },
  async (event) => {
    const { roomId, trackId } = event.params;
    const track = event.data.data();
    // The ID depends only on the track, so redelivery cannot add a second alert.
    const alert = db.doc(`rooms/${roomId}/alerts/trackAdded_${trackId}`);
    try {
      await alert.create({
        type: "trackAdded",
        trackId,
        title: track.title,
        addedBy: track.addedBy,
        createdAt: FieldValue.serverTimestamp(),
        delivery: "pending",
      });
    } catch (error) {
      if (error.code !== ALREADY_EXISTS) throw error;
    }
    // Stop retrying once the news is old.
    if (Date.now() - Date.parse(event.time) > MAX_EVENT_AGE_MS) return;
    await deliver(alert, roomId, trackId, track.addedBy);
  },
);

// delivery moves from pending to sending to sent. Claiming it first stops a
// concurrent or repeated event from sending again.
async function deliver(alert, roomId, trackId, addedBy) {
  const claimed = await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(alert);
    if (snapshot.data()?.delivery !== "pending") return false;
    transaction.update(alert, { delivery: "sending" });
    return true;
  });
  if (!claimed) return;
  try {
    const sentCount = await notifyMembers(roomId, trackId, addedBy);
    await alert.update({
      delivery: EMULATED ? "emulated" : "sent",
      sentCount,
    });
  } catch (error) {
    await alert.update({ delivery: "pending" });
    throw error;
  }
}

// Recipients are read at send time, so removed members get nothing.
async function notifyMembers(roomId, trackId, addedBy) {
  const room = await db.doc(`rooms/${roomId}`).get();
  const members = (room.data()?.memberIds ?? []).filter((id) => id !== addedBy);
  const devices = [];
  await Promise.all(
    members.map(async (uid) => {
      const user = db.doc(`users/${uid}`);
      const [settings, tokens] = await Promise.all([
        user.collection("settings").doc("notifications").get(),
        user.collection("tokens").get(),
      ]);
      if (settings.data()?.newTracks === false) return;
      devices.push(...tokens.docs.map((doc) => doc.ref));
    }),
  );

  if (EMULATED) return 0;

  let sent = 0;
  let failed = 0;
  for (let start = 0; start < devices.length; start += 500) {
    const batch = devices.slice(start, start + 500);
    // The text names no room or track: it can appear on a lock screen.
    const result = await getMessaging().sendEachForMulticast({
      tokens: batch.map((ref) => ref.id),
      notification: {
        title: "Vibzcheck",
        body: "A new track was added to one of your rooms.",
      },
      data: { type: "trackAdded", roomId, trackId },
      // A repeat replaces the earlier notification on the device.
      android: { notification: { tag: trackId } },
    });
    sent += result.successCount;
    await Promise.all(
      result.responses.map((response, index) => {
        if (response.success) return null;
        if (DEAD_TOKEN_CODES.includes(response.error.code)) {
          return batch[index].delete();
        }
        failed++;
        return null;
      }),
    );
  }
  // Retry only when nothing got through, to avoid notifying twice.
  if (sent === 0 && failed > 0) throw new Error("No notification was sent.");
  return sent;
}

exports.onVoteChanged = onDocumentWritten(
  { document: "rooms/{roomId}/votes/{voteId}", retry: true },
  async (event) => {
    const { roomId } = event.params;
    const before = event.data.before.data();
    const after = event.data.after.data();
    const trackIds = new Set(
      [before?.trackId, after?.trackId].filter(
        (id) => typeof id === "string" && /^[A-Za-z0-9]{20}$/.test(id),
      ),
    );
    for (const trackId of trackIds) {
      await recount(db.doc(`rooms/${roomId}`), trackId);
    }
  },
);

// Totals come from the current votes, never from the event, so duplicate and
// out-of-order deliveries settle on the same result.
async function recount(room, trackId) {
  const trackRef = room.collection("tracks").doc(trackId);
  const query = room.collection("votes").where("trackId", "==", trackId);
  await db.runTransaction(async (transaction) => {
    const track = await transaction.get(trackRef);
    if (!track.exists) return;
    const votes = await transaction.get(query);
    let upvotes = 0;
    let downvotes = 0;
    for (const vote of votes.docs) {
      const { userId, value } = vote.data();
      if (vote.id !== `${trackId}_${userId}`) continue;
      if (value === 1) upvotes++;
      else if (value === -1) downvotes++;
    }
    transaction.update(trackRef, {
      upvotes,
      downvotes,
      voteScore: upvotes - downvotes,
    });
  });
}
