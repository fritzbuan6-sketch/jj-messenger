const { onValueCreated } = require("firebase-functions/v2/database");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.database();

function preview(msg) {
  switch (msg.type) {
    case "image": return "📷 Photo";
    case "file": return "📎 File";
    case "voice": return "🎤 Voice message";
    case "sticker": return "🙂 Sticker";
    default: return msg.text || "";
  }
}

// Sends one push notification, unless the person turned them off or muted the chat.
async function pushTo(uid, chatId, notification, data) {
  const [userSnap, tokenSnap, muteSnap] = await Promise.all([
    db.ref(`users/${uid}`).get(),
    db.ref(`fcmTokens/${uid}`).get(),
    chatId ? db.ref(`userChats/${uid}/${chatId}/prefs/m`).get() : Promise.resolve(null),
  ]);
  const user = userSnap.val();
  const token = tokenSnap.val();
  if (!token || (user && user.notificationsEnabled === false)) return;
  if (muteSnap && muteSnap.val() === true) return;
  try {
    await admin.messaging().send({
      token,
      notification,
      data,
      android: { priority: "high" },
    });
  } catch (e) {
    console.warn("FCM send failed for", uid, e.code || e.message);
    if (e.code === "messaging/registration-token-not-registered") {
      await db.ref(`fcmTokens/${uid}`).remove();
    }
  }
}

// New chat message -> push notification to the other members of the chat.
exports.onNewMessage = onValueCreated("/messages/{chatId}/{msgId}", async (event) => {
  const msg = event.data.val();
  if (!msg || msg.type === "system") return;
  const chatId = event.params.chatId;

  const chatSnap = await db.ref(`chats/${chatId}`).get();
  if (!chatSnap.exists()) return;
  const chat = chatSnap.val();
  const isGroup = chat.isGroup === true;
  const groupName = chat.groupName || "";
  const members = Object.keys(chat.members || {});

  const body = preview(msg);
  const notification = {
    title: isGroup ? groupName : msg.senderName,
    body: isGroup ? `${msg.senderName}: ${body}` : body,
  };
  const data = {
    chatId,
    isGroup: String(isGroup),
    senderId: msg.senderId || "",
    groupName,
  };

  await Promise.all(
    members
      .filter((u) => u !== msg.senderId)
      .map((u) => pushTo(u, chatId, notification, data))
  );
});

// Someone is calling -> push notification to the person who is called.
exports.onIncomingCall = onValueCreated("/incoming/{uid}/{callId}", async (event) => {
  const call = event.data.val();
  if (!call) return;
  await pushTo(
    event.params.uid,
    null,
    {
      title: call.callerName || "Incoming call",
      body: call.video ? "Incoming video call" : "Incoming voice call",
    },
    { type: "call", callId: event.params.callId, callerId: call.callerId || "" }
  );
});
