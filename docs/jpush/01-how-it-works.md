# 1. How a notification travels

IUQT does not use FCM for this flow. The phone token stored by the API is the JPush Registration ID.

```
App start
  → privacy already accepted, or a saved session exists
  → JPushGateway.start()
       addEventHandler   (before setup)
       setAuth(true)
       setup(appKey, channel, production: false)
       Android: request POST_NOTIFICATIONS
       iOS: applyPushAuthority
  → getRegistrationID()
  → if the user is signed in and the id is not empty
       POST /api/v1/devices
       { device_id, token: registrationId, platform }

Later, the server decides a user should be alerted
  → server calls JPush with that registration id
  → phone shows the system notification (JPush)
  → Flutter receives extras.type and routes it
```

The app never calls JPush’s server push API. It never sees the Master Secret.

## When the server pushes

From the backend guide:

| Event | `extras.type` | When |
|-------|----------------|------|
| Chat message, private or group | `new_message` | When the app reports `background`, when it is viewing a different chat, or when the socket is gone. Foreground in that chat, or foreground with no chat reported, stays on the socket only. |
| Friend request | `friend_request` | Always attempted |
| Friend request accepted | `friend_accepted` | Sent to the original sender |
| Added to a group | `group_added` | Added users. The actor is skipped. |
| Removed from a group | `group_removed` | Removed users |
| Incoming call | `incoming_call` | Callee or invitees. Private, group, and mid-call invite use this one type. |
| Call cancelled | `call_cancelled` | Participants |
| Call ended | `call_ended` | Participants |
| Missed call | `call_missed` | Relevant party |
| Signed in elsewhere | `session_replaced` | Previous session’s devices |

There is no separate type for group voice versus group video. Both are `incoming_call`, with `call_type` (`private` or `group`) and `media_mode` (`voice` or `video`).

If the user has never called `POST /api/v1/devices`, the server has no registration id and skips the push.

## What the phone parses

Every push has:

- A notification title and alert. The server builds that text. The app shows it. It does not rebuild the tray copy.
- `extras`, a string map. `type` is always present. The other keys depend on the type.
- A JPush custom message with the same extras. The app treats that as a second delivery of the same event and drops the duplicate.

Android often nests the server map under `cn.jpush.android.EXTRA`, either as a map or as a JSON string. `readPushExtras` in `push_payload.dart` unwraps that before the controller looks at `type`.
