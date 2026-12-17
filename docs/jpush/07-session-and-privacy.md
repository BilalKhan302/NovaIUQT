# 7. Privacy, session, and what was left alone

## When JPush is allowed to start

The guide says to call `setup` only after the user accepts the privacy policy.

The register screen already has `AuthTermsConsent`. Checking that box now:

1. Saves `privacy_accepted` in SharedPreferences
2. Calls `PushController.onPrivacyAccepted()`, which starts JPush

Unchecking the box does not turn the SDK off. The register button’s own rule is unchanged: the box must be checked to submit.

Login does not show that checkbox. A signed-in session (`ready` or `needsProfile`) is treated as consent already given, because the account passed registration. `_boot` then saves `privacy_accepted` so the next cold start does not depend on reading the session first.

A signed-out first launch does not call `setup`.

`privacy_accepted` is not cleared on logout. The SDK may stay initialized. Pushes stop for that account because `DELETE /api/v1/devices/{device_id}` runs before the tokens are removed. The next account posts its own registration.

## Session replaced

Three existing paths already log the user out through `SessionEvents.notifyReplaced()`:

- Socket `session.replaced`
- HTTP interceptor when the API says the session was replaced
- Refresh failure that reports the same condition

The push type `session_replaced` is sent to the previous session's devices. This phone keeps the same registration id after a new login, so that alert can arrive here while the new token is still valid. The app calls `GET /me` first. A successful profile response clears that notification and stays signed in. A response that says the session was replaced or revoked uses the existing notifier. `_replacedElsewhere` sets the existing notice, tries to unregister the device, then clears the local session. A second call while `_ending` is true returns immediately, so a push and a socket event together do not log out twice.

## What was not changed

- Auth request bodies, OTP, and profile setup rules
- Chat send, upload, edit, delete, and socket event names
- LiveKit connect, accept, decline, and the ringtone files
- sqflite version and chat tables
- Conversation routes, other than a tap that pushes a route the app already had
- The Master Secret (it is not in Dart, Gradle, or the manifest)

`closeIfMatches` only clears the on-screen call when the id matches. It does not end the call on the server.

## Message privacy

No existing setting hides notification preview text. The banner uses the server title and alert. It does not read message content from the local database.
