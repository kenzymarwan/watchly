// Server-side logic (Cloud Functions, 2nd gen).
// Trigger: a new chat message is created in Firestore.
// Action: send an FCM push notification to everyone subscribed to the
// movie's topic (the app subscribes when a user opens that movie's chat).
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

exports.onChatMessage = onDocumentCreated(
  "chats/{movieId}/messages/{messageId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const m = snap.data();
    const movieId = event.params.movieId;
    const text = String(m.text || "").slice(0, 100);

    await getMessaging().send({
      topic: `movie_${movieId}`,
      notification: {
        title: m.movieTitle ? `New message: ${m.movieTitle}` : "New movie chat message",
        body: `${m.name || "Someone"}: ${text}`,
      },
      data: { movieId: String(movieId), senderUid: String(m.uid || "") },
      android: { priority: "high" },
    });
  }
);
