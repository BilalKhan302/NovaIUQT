# IUQT Flutter — JPush Implementation Guide

Easy step-by-step guide for the Flutter developer.  
**Scope: JPush only** (how to install it, register the device with IUQT API, and handle every push type the backend sends).

---

## Table of contents

1. [What you need](#1-what-you-need)
2. [How the system works (big picture)](#2-how-the-system-works-big-picture)
3. [Credentials](#3-credentials)
4. [Install JPush in Flutter](#4-install-jpush-in-flutter)
5. [Android setup](#5-android-setup)
6. [iOS setup (when needed)](#6-ios-setup-when-needed)
7. [Init SDK + get Registration ID](#7-init-sdk--get-registration-id)
8. [Register device with IUQT API](#8-register-device-with-iuqt-api)
9. [Device API reference](#9-device-api-reference)
10. [When the server sends a push](#10-when-the-server-sends-a-push)
11. [Push payload (extras) — all types](#11-push-payload-extras--all-types)
12. [Notification title & body (what user sees)](#12-notification-title--body-what-user-sees)
13. [Handle receive / tap in Flutter](#13-handle-receive--tap-in-flutter)
14. [Suggested app flow](#14-suggested-app-flow)
15. [Checklist & common mistakes](#15-checklist--common-mistakes)
16. [Quick test plan](#16-quick-test-plan)

---

## 1. What you need

| Item | Notes |
|------|--------|
| Flutter app | Android first (iOS later is fine) |
| JPush AppKey | See [§3](#3-credentials) |
| Zip file | `jpush-android-6.3.1-release.zip` (shared with you — Android SDK package / reference) |
| IUQT API base URL | `https://iuqt.novainpk.com` |
| User access token | Same JWT you already use for chat APIs (`Authorization: Bearer …`) |

**Important:** IUQT does **not** use FCM for this flow.  
The value you POST as `token` must be the **JPush Registration ID**.

---

## 2. How the system works (big picture)

```
┌─────────────┐     1. SDK init + getRegistrationID()
│ Flutter App │ ──────────────────────────────────────► JPush cloud
└──────┬──────┘
       │
       │ 2. POST /api/v1/devices
       │    { device_id, token: <registration_id>, platform }
       ▼
┌─────────────┐
│  IUQT API   │  stores registration_id for that user+device
└──────┬──────┘
       │
       │ 3. When something happens (message / call / friend / …)
       │    and recipient needs a background alert
       ▼
┌─────────────┐     4. JPush REST push by registration_id
│  IUQT API   │ ──────────────────────────────────────► phone notification
└─────────────┘         (title + body + extras)
```

Your job on Flutter:

1. Init JPush after the user accepts privacy/notifications.
2. Read `registrationId`.
3. Call IUQT `POST /api/v1/devices` with that ID.
4. Listen for notification receive / open, read `extras["type"]`, navigate.

You do **not** call JPush’s server push API from the app. The backend does that.

---

## 3. Credentials

| Credential | Who uses it | Value |
|------------|-------------|--------|
| **AppKey** | Flutter app + JPush console | `e45ecfab284363cbe6e86cca` |
| **Master Secret** | **Server only** | Never put this in the Flutter app |

- Put **AppKey** in Android `manifestPlaceholders` / `jpush.setup(appKey: …)`.
- **Master Secret** is already configured on the IUQT server. Do not ask for it in client code.

JPush console package name must match your Android `applicationId` exactly.

---

## 4. Install JPush in Flutter

### Recommended: official Flutter plugin

In `pubspec.yaml`:

```yaml
dependencies:
  jpush_flutter: ^3.6.4
```

Then:

```bash
flutter pub get
```

Plugin docs:

- https://pub.dev/packages/jpush_flutter  
- https://github.com/jpush/jpush-flutter-plugin/blob/master/documents/APIs.md  

### About `jpush-android-6.3.1-release.zip`

You will receive **`jpush-android-6.3.1-release.zip`**.

- Prefer **`jpush_flutter`** for a Flutter app (it already wraps the native Android/iOS SDKs).
- Use the zip as:
  - reference / demo if you integrate native Android pieces manually, or
  - vendor-channel docs / jars if your lead asks for native packaging.
- If you use the Flutter plugin, you usually **do not** manually copy jars from the zip into the project (Gradle pulls the SDK). Keep the zip handy for version matching (`6.3.1`) and official Android samples.

---

## 5. Android setup

### 5.1 `android/app/build.gradle` (or `.kts` equivalent)

Inside `defaultConfig`:

```groovy
defaultConfig {
    applicationId "YOUR.PACKAGE.NAME"   // must match JPush console app package

    minSdkVersion 21   // JPush 6.x requires API 21+

    manifestPlaceholders = [
        JPUSH_PKGNAME : applicationId,
        JPUSH_APPKEY  : "e45ecfab284363cbe6e86cca",
        JPUSH_CHANNEL : "developer-default",
    ]
}
```

### 5.2 Maven repo (if not already present)

If Android dependencies are managed in `settings.gradle` / `dependencyResolutionManagement`, add Jiguang Maven (plugin README may already include this):

```groovy
maven { url "https://maven.aliyun.com/repository/public" }
// and/or the repo listed in the current jpush_flutter README
```

### 5.3 Permissions & notification permission

- Android 13+ needs runtime **POST_NOTIFICATIONS**.
- Ask the user before expecting tray notifications.
- For China compliance: only call JPush `setup` / enable push **after** the user agrees to the privacy policy.

### 5.4 ProGuard (release builds)

If you minify, keep JPush rules from the official Android guide / zip `proguard` samples so Registration ID and receivers are not stripped.

---

## 6. iOS setup (when needed)

When you enable iOS:

1. Create the iOS app in the same JPush application (or linked iOS AppKey if separate — use what the team gives you).
2. Upload APNs Auth Key / certificates in JPush console.
3. Enable Push Notifications capability in Xcode.
4. Call `applyPushAuthority` after init.
5. Note: **server currently sends** `"apns_production": false` (APNs sandbox). For TestFlight/App Store production, the backend must flip this — tell API team before store release.

Android can be completed without finishing iOS.

---

## 7. Init SDK + get Registration ID

Call **`addEventHandler` before `setup`**. Other APIs after `setup`.

```dart
import 'package:jpush_flutter/jpush_flutter.dart';
import 'package:jpush_flutter/jpush_interface.dart';

final JPushFlutterInterface jpush = JPush.newJPush();

Future<void> initJPush() async {
  jpush.addEventHandler(
    onReceiveNotification: (Map<String, dynamic> message) async {
      // App in foreground / notification arrived
      final extras = _readExtras(message);
      _handlePushExtras(extras, opened: false);
    },
    onOpenNotification: (Map<String, dynamic> message) async {
      // User tapped the notification
      final extras = _readExtras(message);
      _handlePushExtras(extras, opened: true);
    },
    onReceiveMessage: (Map<String, dynamic> message) async {
      // Custom message channel (IUQT also sends a "message" alongside notification)
      final extras = _readExtras(message);
      _handlePushExtras(extras, opened: false);
    },
    onConnected: (Map<String, dynamic> message) async {
      // SDK connected — good place to refresh registration ID
      await registerDeviceWithApi();
    },
  );

  jpush.setup(
    appKey: 'e45ecfab284363cbe6e86cca',
    channel: 'developer-default',
    production: false, // match your build; iOS APNs mode is also controlled server-side
    debug: true,       // turn off in production builds
  );

  // iOS only — request alert/sound/badge
  jpush.applyPushAuthority(
    const NotificationSettingsIOS(sound: true, alert: true, badge: true),
  );

  final rid = await jpush.getRegistrationID();
  // rid is what IUQT stores as "token"
  print('JPush registrationId = $rid');
}
```

### Reading extras safely

On Android, extras often live under `extras` as a **JSON string** or a map. Normalize:

```dart
Map<String, String> _readExtras(Map<String, dynamic> message) {
  final raw = message['extras'];
  if (raw is Map) {
    return raw.map((k, v) => MapEntry('$k', '$v'));
  }
  if (raw is String && raw.isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry('$k', '$v'));
      }
    } catch (_) {}
  }
  // Some plugin versions flatten keys onto the root map
  final out = <String, String>{};
  for (final e in message.entries) {
    if (e.value == null) continue;
    out['${e.key}'] = '${e.value}';
  }
  return out;
}
```

Always branch on:

```dart
final type = extras['type']; // e.g. "new_message", "incoming_call"
```

---

## 8. Register device with IUQT API

After login (you have access JWT) **and** you have a non-empty Registration ID:

### Request

```http
POST https://iuqt.novainpk.com/api/v1/devices
Authorization: Bearer <ACCESS_TOKEN>
Content-Type: application/json

{
  "device_id": "flutter-android-<stable-uuid>",
  "token": "<JPUSH_REGISTRATION_ID>",
  "platform": "android"
}
```

| Field | Required | Rules |
|-------|----------|--------|
| `device_id` | yes | Stable ID **you** generate per install (e.g. UUID saved in secure storage). Same phone → same `device_id` so upsert updates the token. |
| `token` | yes | **JPush Registration ID** from `getRegistrationID()` |
| `platform` | yes | `"android"` or `"ios"` only (lowercase) |

### Success response — `200 OK`

```json
{
  "id": "665f…",
  "device_id": "flutter-android-8f3a…",
  "platform": "android",
  "token": "1a2b3c4d5e6f…",
  "created_at": "2026-12-16T10:00:00Z",
  "updated_at": "2026-12-16T10:00:00Z"
}
```

### Error examples

| HTTP | Body idea | Cause |
|------|-----------|--------|
| `401` | missing / invalid auth | Not logged in or expired JWT |
| `400` | `device_id is required` | Empty `device_id` |
| `400` | `token is required` | Empty registration ID |
| `400` | `platform must be ios or android` | Wrong platform string |

### Example Dart

```dart
Future<void> registerDeviceWithApi() async {
  final rid = await jpush.getRegistrationID();
  if (rid.isEmpty) return;

  final deviceId = await loadOrCreateDeviceId(); // persist UUID
  final accessToken = await loadAccessToken();

  final res = await http.post(
    Uri.parse('https://iuqt.novainpk.com/api/v1/devices'),
    headers: {
      'Authorization': 'Bearer $accessToken',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'device_id': deviceId,
      'token': rid,
      'platform': Platform.isIOS ? 'ios' : 'android',
    }),
  );

  if (res.statusCode != 200) {
    // log body — fix auth / fields
  }
}
```

### When to call register

| Moment | Action |
|--------|--------|
| After successful login | Register (or re-register) |
| `onConnected` from JPush | Re-register if RID changed |
| RID refreshed / app reinstall | Register again |
| Logout | Unregister (below) |

Server **upserts** by `(user_id, device_id)` — calling again with a new RID is correct and expected.

---

## 9. Device API reference

Base: `https://iuqt.novainpk.com`  
All routes require: `Authorization: Bearer <access_token>`

### 9.1 Register / update — `POST /api/v1/devices`

See [§8](#8-register-device-with-iuqt-api).

### 9.2 List my devices — `GET /api/v1/devices`

**Response `200`:**

```json
{
  "items": [
    {
      "id": "665f…",
      "device_id": "flutter-android-8f3a…",
      "platform": "android",
      "token": "1a2b3c4d5e6f…",
      "created_at": "2026-12-16T10:00:00Z",
      "updated_at": "2026-12-16T12:00:00Z"
    }
  ]
}
```

Useful for debug screens (“About → Registration ID”).

### 9.3 Unregister — `DELETE /api/v1/devices/{device_id}`

```http
DELETE https://iuqt.novainpk.com/api/v1/devices/flutter-android-8f3a…
Authorization: Bearer <ACCESS_TOKEN>
```

**Response `200`:**

```json
{ "status": "ok" }
```

**`404`** if that `device_id` is not registered for this user.

Call this on **logout** so the old phone stops receiving that user’s pushes.

---

## 10. When the server sends a push

| Event | Push type (`extras.type`) | Who gets it | Notes |
|-------|---------------------------|-------------|--------|
| New chat message (private/group) | `new_message` | Recipient | Only if **no** WebSocket delivery on the API instance (user offline / no active socket). Online WS users get `message.new` over socket instead. |
| Friend request received | `friend_request` | Receiver | Always attempted (async JPush) |
| Friend request accepted | `friend_accepted` | Original sender | Accepter already knows |
| Added to group | `group_added` | Added user(s) | Actor who added is skipped |
| Removed from group | `group_removed` | Removed user(s) | |
| Incoming call (private/group/invite) | `incoming_call` | Callee / invitees | |
| Call cancelled | `call_cancelled` | Participants | |
| Call ended | `call_ended` | Participants | |
| Missed call | `call_missed` | Relevant party | |
| Logged in elsewhere | `session_replaced` | Previous session’s user devices | Security alert |

If the user has **no** registered devices (never called `POST /devices`), the server has nothing to push to — no crash, just silent skip.

Invalid Registration IDs reported by JPush may be deleted server-side; client should register again on next launch.

---

## 11. Push payload (extras) — all types

Every push includes:

- A **notification** (title + alert text for the system tray)
- The same data in **extras** (string map) — **this is what you parse in Flutter**
- Also a JPush custom **message** with the same extras (useful in some foreground cases)

All extra values are **strings**.

Always present:

| Key | Description |
|-----|-------------|
| `type` | One of the type strings below |

### 11.1 `new_message`

| Key | Example | Meaning |
|-----|---------|---------|
| `type` | `new_message` | |
| `conversation_id` | `6b2…` | Open this chat |
| `message_id` | `6b2…` | Optional deep link / highlight |
| `message_type` | `text` / `image` / `video` / `audio` / `document` / `contact` | |
| `preview` | `Hello` / `Photo` / `Voice message` / filename | Short body text |
| `sender_id` | `6b2…` | |
| `sender_name` | `Ali` | |
| `group_name` | `Family` | **Only for group chats** (absent on private) |

**Suggested UI:** open conversation `conversation_id`.

### 11.2 `friend_request`

| Key | Example | Meaning |
|-----|---------|---------|
| `type` | `friend_request` | |
| `request_id` | `6b2…` | Friend request id |
| `user_id` | `6b2…` | Sender user id |
| `user_name` | `Sara` | Display name |

**Suggested UI:** friend requests / profile of `user_id`.

### 11.3 `friend_accepted`

| Key | Example | Meaning |
|-----|---------|---------|
| `type` | `friend_accepted` | |
| `request_id` | `6b2…` | |
| `user_id` | `6b2…` | User who accepted |
| `user_name` | `Sara` | |

**Suggested UI:** friends list / chat with `user_id`.

### 11.4 `group_added` / `group_removed`

| Key | Example | Meaning |
|-----|---------|---------|
| `type` | `group_added` or `group_removed` | |
| `conversation_id` | `6b2…` | Group conversation id |
| `group_name` | `Family` | |
| `user_id` | `6b2…` | Actor (who added/removed) |

**Suggested UI:** open group `conversation_id` (for added); refresh inbox (for removed).

### 11.5 `incoming_call`

| Key | Example | Meaning |
|-----|---------|---------|
| `type` | `incoming_call` | |
| `call_id` | `6b2…` | Use for accept/decline APIs |
| `media_mode` | `voice` or `video` | |
| `call_type` | `private` or `group` | |
| `caller_id` | `6b2…` | |
| `caller_name` | `Ali` | |
| `ringing_expires_at` | `2026-12-16T10:05:00Z` | RFC3339 UTC — stop ringing after this |
| `conversation_id` | `6b2…` | Present for group / conversation-linked calls |

**Suggested UI:** full-screen incoming call; if `ringing_expires_at` is past, show missed / ignore.

### 11.6 `call_cancelled` / `call_ended` / `call_missed`

| Key | Example | Meaning |
|-----|---------|---------|
| `type` | `call_cancelled` / `call_ended` / `call_missed` | |
| `call_id` | `6b2…` | Dismiss UI for this call |

Other call fields may be omitted on end/cancel — rely on `type` + `call_id`.

### 11.7 `session_replaced`

| Key | Example | Meaning |
|-----|---------|---------|
| `type` | `session_replaced` | Signed in on another device |

**Suggested UI:** force logout / show “signed in elsewhere” and clear local session.

---

## 12. Notification title & body (what user sees)

Server builds tray text from the same payload. You normally do **not** rebuild this — but knowing it helps QA.

| `type` | Title | Alert body |
|--------|-------|------------|
| `incoming_call` | `Incoming call` | Caller name (or `Incoming call`) |
| `call_cancelled` | `Call` | `Call cancelled` |
| `call_ended` | `Call` | `Call ended` |
| `call_missed` | `Missed call` | `Missed call` |
| `new_message` (private) | Sender name (or `New message`) | Preview (or `New message`) |
| `new_message` (group) | Group name | `Sender: preview` |
| `friend_request` | `Friend request` | `{name} sent you a friend request` |
| `friend_accepted` | `Friend request` | `{name} accepted your friend request` |
| `group_added` | `Group` | `You were added to {name}` |
| `group_removed` | `Group` | `You were removed from {name}` |
| `session_replaced` | `Security` | `Signed in on another device` |

Message preview helpers:

| `message_type` | Preview |
|----------------|---------|
| `image` | `Photo` |
| `video` | `Video` |
| `audio` | `Voice message` |
| `document` | filename or `Document` |
| `contact` | content or `Contact` |
| text / other | truncated content (max ~120 chars) |

---

## 13. Handle receive / tap in Flutter

```dart
void _handlePushExtras(Map<String, String> extras, {required bool opened}) {
  final type = extras['type'] ?? '';

  switch (type) {
    case 'new_message':
      final conversationId = extras['conversation_id'];
      if (opened && conversationId != null) {
        // Navigator → chat screen(conversationId)
      }
      break;

    case 'friend_request':
      // Navigator → requests; use extras['request_id'], extras['user_id']
      break;

    case 'friend_accepted':
      // Navigator → friends / chat with extras['user_id']
      break;

    case 'group_added':
      // Navigator → group extras['conversation_id']
      break;

    case 'group_removed':
      // Refresh inbox; leave group UI if open
      break;

    case 'incoming_call':
      // Show incoming call UI with extras['call_id'], media_mode, caller_name…
      // Check ringing_expires_at
      break;

    case 'call_cancelled':
    case 'call_ended':
    case 'call_missed':
      // Dismiss call UI for extras['call_id']
      break;

    case 'session_replaced':
      // Logout locally
      break;

    default:
      // Unknown / future types — ignore safely
      break;
  }
}
```

### Foreground vs killed

| App state | Typical path |
|-----------|----------------|
| Foreground | `onReceiveNotification` / `onReceiveMessage` |
| Background | System tray → user tap → `onOpenNotification` |
| Killed | Cold start; plugin may deliver cached open event after `setup` — keep handlers registered **before** `setup` |

If the user is online on WebSocket, they may get chat updates over WS **and** sometimes still see pushes depending on delivery path — for messages, server pushes only when WS delivery count is `0`. Still make UI idempotent (opening same chat twice is fine).

---

## 14. Suggested app flow

```
App start
  └─ (optional) wait for privacy accept
       └─ initJPush()  // handlers → setup → getRegistrationID
            └─ if logged in → POST /api/v1/devices

Login success
  └─ POST /api/v1/devices again (ensure RID bound to this user)

Logout
  └─ DELETE /api/v1/devices/{device_id}
  └─ clear local tokens

Notification tap
  └─ read extras["type"] → navigate
```

Stable `device_id` example:

```dart
Future<String> loadOrCreateDeviceId() async {
  final prefs = await SharedPreferences.getInstance();
  var id = prefs.getString('iuqt_device_id');
  if (id == null || id.isEmpty) {
    id = const Uuid().v4();
    await prefs.setString('iuqt_device_id', id);
  }
  return id;
}
```

---

## 15. Checklist & common mistakes

### Must do

- [ ] JPush console package name == Android `applicationId`
- [ ] AppKey `e45ecfab284363cbe6e86cca` in Gradle + `setup`
- [ ] `token` sent to API is **Registration ID**, not FCM, not JWT
- [ ] Register **after** login with Bearer access token
- [ ] Unregister on logout
- [ ] Parse `extras["type"]` for navigation
- [ ] Ask notification permission on Android 13+
- [ ] Init JPush only after privacy consent (compliance)

### Do not

- [ ] Put Master Secret in the app
- [ ] Use a new random `device_id` every launch (breaks upsert / duplicates)
- [ ] Expect message pushes while the same user has an active WS connection that already received `message.new`
- [ ] Block UI waiting forever on empty Registration ID — retry on `onConnected`

### Debug tips

1. Log Registration ID on a hidden “About” screen.
2. `GET /api/v1/devices` — confirm your RID is stored for the logged-in user.
3. Kill the app, send a message from another account → tray notification.
4. Tap notification → confirm `onOpenNotification` extras match §11.
5. Logcat / JPush debug: look for login succeed after `setup`.

---

## 16. Quick test plan

| # | Steps | Expect |
|---|-------|--------|
| 1 | Init JPush, print RID | Non-empty string |
| 2 | Login → `POST /devices` | `200` + same `token` as RID |
| 3 | `GET /devices` | Your device in `items` |
| 4 | App killed; other user sends text | Notification: sender title + preview; extras `type=new_message` |
| 5 | Tap notification | Opens that `conversation_id` |
| 6 | Send image while killed | Preview `Photo` |
| 7 | Friend request while killed | `friend_request` extras |
| 8 | Incoming call while killed | `incoming_call` + `call_id` |
| 9 | Login on another device | `session_replaced` on previous device |
| 10 | Logout → `DELETE /devices/{id}` | No more pushes for that user on this phone |

---

## Appendix A — Full example extras (copy for mocks)

### Private text message

```json
{
  "type": "new_message",
  "conversation_id": "6b2000000000000000000001",
  "message_id": "6b2000000000000000000099",
  "message_type": "text",
  "preview": "Are you free?",
  "sender_id": "6b2000000000000000000002",
  "sender_name": "Ali"
}
```

### Group image message

```json
{
  "type": "new_message",
  "conversation_id": "6b2000000000000000000010",
  "message_id": "6b2000000000000000000098",
  "message_type": "image",
  "preview": "Photo",
  "sender_id": "6b2000000000000000000002",
  "sender_name": "Ali",
  "group_name": "Family"
}
```

### Incoming private voice call

```json
{
  "type": "incoming_call",
  "call_id": "6b2000000000000000000200",
  "media_mode": "voice",
  "call_type": "private",
  "caller_id": "6b2000000000000000000002",
  "caller_name": "Ali",
  "ringing_expires_at": "2026-12-16T10:05:00Z"
}
```

### Session replaced

```json
{
  "type": "session_replaced"
}
```

---

## Appendix B — Links

| Resource | URL |
|----------|-----|
| IUQT API (prod) | `https://iuqt.novainpk.com` |
| jpush_flutter | https://pub.dev/packages/jpush_flutter |
| Plugin API docs | https://github.com/jpush/jpush-flutter-plugin/blob/master/documents/APIs.md |
| JPush Android guide | https://docs.jiguang.cn/jpush/client/Android/android_guide |
| Local zip | `jpush-android-6.3.1-release.zip` (shared by team) |

---

**Questions for API team (not Flutter):** Master Secret rotation, flipping `apns_production` for iOS store builds, vendor channels (Huawei/Xiaomi/OPPO/Vivo) if kill-state delivery is weak on those OEMs.
