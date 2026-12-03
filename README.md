# J&J Messenger (Flutter + Firebase)

Chat • Connect • Stay Close.

Accounts, chats, messages, contacts, call history, photos and voice messages are stored in
**Firebase** (Authentication, Realtime Database, Cloud Storage, Cloud Messaging), so people on
different phones can really chat with each other.

## Setup (once)

1. **Firebase console** (https://console.firebase.google.com)
   - Create a project. Name it **without special characters**: `JJ Messenger` (not `J&J ...`).
     Its Project ID looks like `jj-messenger-xxxxx` (lowercase letters, numbers, hyphens).
   - *Build > Authentication > Get started > Email/Password > Enable*
   - *Build > Realtime Database > Create Database* (Singapore, **locked mode**). Do this BEFORE step 2.
   - *(optional)* *Build > Storage > Get started* for photos, voice messages and files.
2. **Run the script** in the project folder (it installs the tools, connects the app and deploys the rules):

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File .\setup.ps1                      # only if android/ and web/ folders do not exist yet
powershell -ExecutionPolicy Bypass -File .\firebase_setup.ps1 -ProjectId jj-messenger-xxxxx
#   add  -DeployStorage  if you enabled Storage,  -DeployFunctions  for push notifications (Blaze plan)
```

```bash
# Mac / Linux
./setup.sh
./firebase_setup.sh jj-messenger-xxxxx          # add --storage and/or --functions
```

3. **Run the app**

```bash
flutter pub get
flutter run -d chrome        # or any Android emulator / phone
```

The script does these steps (you can also run them by hand):

```bash
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
flutter pub get
dart pub global run flutterfire_cli:flutterfire configure --project=jj-messenger-xxxxx --platforms=android,web --android-package-name=com.jj.messenger --yes
firebase use jj-messenger-xxxxx
firebase deploy --only database          # + storage / functions
```

Until `flutterfire configure` has been run, `lib/firebase_options.dart` is a placeholder and the app shows
a "Firebase is not set up yet" screen.

### Good to know

- **Photos, voice messages and files without Firebase Storage**: by default (`AppConfig.useStorage = false`) they are kept in the
  Realtime Database (limit about 700 KB per file, pictures are shrunk automatically). After you enable Storage (Blaze plan) set
  `useStorage` to `true` (or run with `--dart-define=USE_FIREBASE_STORAGE=true`) and deploy `storage.rules`.
- **Voice and video calls are real** (WebRTC, 1-to-1). The sound/picture goes phone to phone; Firebase only helps the two
  find each other (`calls/` and `incoming/` in the database). Add the package once: `flutter pub add flutter_webrtc`.
  On Android add the permissions listed in README_CALLS below. Some mobile networks block direct calls: then fill the
  TURN settings in `lib/core/config.dart` (`turnUrls`, `turnUsername`, `turnCredential`). Group calls are still a demo screen.

- **Forgot password** now sends Firebase's reset **link** to the email (6-digit OTP is still used when creating an account).
- **Photos on Chrome**: Chrome needs CORS on the Storage bucket to download pictures.
  Create `cors.json` with `[{"origin":["*"],"method":["GET"],"maxAgeSeconds":3600}]` and run
  `gsutil cors set cors.json gs://YOUR-BUCKET`. Android needs nothing.
- If the app says it cannot find the database, run it with
  `--dart-define=FIREBASE_DATABASE_URL=https://jj-messenger-xxxxx-default-rtdb.asia-southeast1.firebasedatabase.app`
  (or fill `AppConfig.databaseUrl`).

## Database layout

```
users/{uid}                  profile (name, username, photoUrl, online, lastSeen, ...)
usernames/{username} = uid   unique usernames
emailIndex/{email}   = uid   "email already registered" check
fcmTokens/{uid}      = token push token (clients can only write their own)
contacts/{uid}/{contactUid} = true
chats/{chatId}               isGroup, groupName, lastMessage, lastTime, members/{uid}, pinned/{msgId}, reactions/{msgId}
messages/{chatId}/{msgId}    senderId, senderName, type, text, url, fileName, duration, time, read
userChats/{uid}/{chatId}     MY settings for a chat: unread, pinned, archived, trashed, archivedAt, clearedAt, theme, prefs, nicks
callLogs/{uid}/{id}          call history
```

One-to-one chat ids are `uidA_uidB` (sorted). Rules are in `database.rules.json` and `storage.rules`;
push notifications are in `functions/index.js`.

## What works

- Login, registration, logout
- Chat list (Chats / Groups / Calls), unread badges, timestamps
- One-to-one and group chat; friends auto-reply so you can see the flow
- Emoji, stickers, image and file sharing, voice messages (hold the mic)
- Profile with photo, account / privacy / notification settings, help and about
- Contacts, Discover and user search, create group
- **Chat info screen** (tap the name in a chat, or the ⓘ icon): media preview, View all media/files/links, Pinned messages, Customize, Create group with this person, Auto-save photos, Mute, Share contact (QR), Delete chat
- **Customize chat**: Themes (100), **Quick reaction** (pick any emoji; double-tap a message to react) and **Word effects** (pair words like "queen" 👑 or "facts" 💯 with an emoji animation that plays when the word is sent)
- **Message actions**: press and hold a message to react, copy, pin or delete it; pinned messages show a banner at the top of the chat
- **QR code for every user**: Profile → My QR Code to show yours, Profile/Contacts → Scan QR Code to add a friend (camera, or paste the copied code)
- **Profile**: Profile tab has **View Profile** and **Edit Profile** buttons; any 1-to-1 chat has **View profile** in its info page. Register now also asks for username, birthday, phone, gender and city (username and birthday required). Others can't see your email, phone or birthday.
- **Chat screen like Messenger**: + button, message pill with photo / mic / emoji, and a like button. **Voice message: tap the mic once to start, tap the red stop button to send, or the trash to delete.**
- **Like button = your quick reaction**: it shows the emoji you picked in Customize > Quick reaction (tap to send it, hold to change). The chat's icons and send button use the chat theme color.
- **Stays signed in**: the session and your settings are saved (browser Local Storage on the web, phone storage on Android): quick reaction, chat themes, mute/auto-save/word effects and your profile photo come back after a restart. The session lasts 30 days; Log Out clears it. Chat messages are not saved yet.
- **App icon + website icon**: the J&J logo (crown, two chat bubbles) is now the Android launcher icon (`android/app/src/main/res/mipmap-*`) and the browser tab / installed web app icon (`web/favicon.png`, `web/icons/`, `web/manifest.json`). Copy the `android` and `web` folders of this zip into your project (replace files). In Chrome press Ctrl+Shift+R to refresh the tab icon. A 1024 px master is in `assets/icon/icon.png`.
- **Real data only**: no made-up people, chats, messages or auto-replies. The app starts empty; people appear when they register. Chats are stored in Firebase, so they work between different phones and stay after a restart. Deleting a chat only deletes it for you.
- **Camera in chat**: + → Camera opens a live camera (selfie by default, Switch camera for the back one), then Retake or Send.
- **Chat menu** (tap a chat's profile picture, or long-press the chat): Pin, Archive, Mute, Add members, Mark as unread, Leave group, Delete. **Delete moves the chat to Archive first**; only deleting it again inside Archive (dashboard menu ⋮ → Archive) removes it for good. Pins, archive and deleted chats are saved too.
- **Chat info page like Messenger**: buttons under the name — Profile, Nicknames, Search, Customize (groups: Add, Nicknames, Search, Customize), then a Chat info section. Nicknames show in the chat title, the chat list and the member list; Search finds words in the conversation.
- **Dashboard**: your profile picture (tap to open your profile), search pill, and a row of profile pictures with green online dots (tap to chat, long-press to see profile).
- Register also asks for **Province** (all Philippine provinces) and City.
- **Group calls**: group chats now have voice and video call buttons in the top bar. The call shows everyone in a grid (the others pick up one by one, simulated) and YOUR REAL CAMERA on video calls. Group calls also appear in the Calls tab.
- Voice/video call screens (menu ⋮ → "Demo: incoming call"). Video calls show YOUR REAL CAMERA (tap the small picture to swap, Video = camera on/off, Flip = front/back). The other person is still simulated until a calling backend is added.
- In-app notification banner for new messages
- **Loading screen** when the app opens (logo, ribbon, progress bar), then the login/home
- **100 chat themes** per conversation in 12 groups (Celebrations, Trending 2026, Holidays, Aesthetics, Nature, Sports, Food, Travel, Cute, Music, Fun) with search: tap the palette icon in a chat. Friends Group starts with the Birthday theme.
- **Dark mode** (default). Change it in Profile → Appearance, or menu ⋮ → "Switch light / dark mode". Your choice is remembered.

## Where the data lives

`lib/services/db_service.dart` is the only data layer. Screens never talk to Firebase directly: the
class keeps a live copy of the data (filled by Firebase listeners) and every stream the screens use
comes from that copy.

## Android notes

Voice messages need the microphone permission on Android:
`<uses-permission android:name="android.permission.RECORD_AUDIO"/>` in `AndroidManifest.xml`
(`setup.sh` adds it when generating a new project).

## QR scanning notes

- Android: works out of the box (camera permission is requested).
- Chrome: add this line inside `<head>` of `web/index.html`, then restart:
  `<script src="https://unpkg.com/@zxing/library@0.21.3" type="application/javascript"></script>`
  If the camera is blocked, use **Enter code** and paste the code from **Copy my code**.
- A scanned person is added to your contacts and you can message them right away.

## Sign-up OTP and forgot password

**Create account (6-digit OTP, only here)**
1. Fill in the form, tap **Send verification code**: a random 6-digit code is emailed to the address.
2. Type the code. It is valid for 5 minutes, 5 wrong tries lock it, a code works once,
   and **Resend code** is available every 30 seconds.
   When the code **expires**, the app automatically generates a new one and emails it
   (up to 3 automatic renewals; after that tap **Resend code**). A countdown shows the time left.
3. Only after the code is correct is the account created (`AuthService.register` refuses otherwise).
The logic is documented in `lib/services/otp_service.dart`.

**Forgot password**: Login -> Forgot password -> type your email -> Firebase emails a reset link ->
open it, choose a new password -> log in.

### Sending real emails (EmailJS, free, no server)
1. Create an account at https://www.emailjs.com and add an **Email Service** (e.g. Gmail).
2. Create a **Template**: To = `{{to_email}}`, Subject = `{{subject}}`, Content = `{{message}}`.
3. Account -> Security: allow API calls from non-browser apps (needed for Android).
4. Run with your ids:
   `flutter run --dart-define=EMAILJS_SERVICE_ID=service_xxx --dart-define=EMAILJS_TEMPLATE_ID=template_xxx --dart-define=EMAILJS_PUBLIC_KEY=your_public_key`

Codes are sent only to the user's own email and never shown on screen (showCodeIfEmailFails = false). Set it to true only for testing: if the EMAILJS values are missing or wrong, the app
shows no error: it shows a marked **Demo mode** code on screen so everything still works, plus the
reason (for example the EmailJS 404 message). For production set `showCodeIfEmailFails = false`
in `lib/core/config.dart` so a code is never shown on screen.



## Deploy the web app to GitHub Pages

The workflow `.github/workflows/deploy-web.yml` builds the Flutter web app and publishes it
every time you push to `main`. The site address is `https://YOUR-USERNAME.github.io/jj-messenger/`.

```powershell
# one time: tell Git who you are
git config --global user.name "Your Name"
git config --global user.email "you@example.com"

# in the project folder (after firebase_setup.ps1 has created lib/firebase_options.dart)
git init
git add .
git commit -m "J&J Messenger Flutter + Firebase"
git branch -M main
git remote add origin https://github.com/YOUR-USERNAME/jj-messenger.git
git push -u origin main
```

Then on GitHub: **Settings > Pages > Source: GitHub Actions**. In Firebase: **Authentication > Settings >
Authorized domains > Add domain** `YOUR-USERNAME.github.io`. To update the site later:
`git add .`, `git commit -m "update"`, `git push`.


## README_CALLS (Android permissions for calls)

Inside `<manifest>` of `android/app/src/main/AndroidManifest.xml` (setup.ps1 / setup.sh add them on a fresh project):

```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
<uses-permission android:name="android.permission.CHANGE_NETWORK_STATE"/>
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
```
