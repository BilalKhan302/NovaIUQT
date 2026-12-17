# 5. How each app state is handled

## Callbacks

`JPushGateway` registers handlers before `setup`.

| Plugin callback | Treated as |
|-----------------|------------|
| `onReceiveNotification` | Arrived. `opened: false` |
| `onReceiveMessage` | Same extras on the custom-message channel. `opened: false` |
| `onOpenNotification` | User tapped the shade notification. `opened: true` |
| `onInAppMessageClick` | Tap. `opened: true` |
| `onConnected` | Refresh the device registration |
| `getLaunchAppNotification` | Process was started from a tap. `opened: true` |

Empty handlers are registered for the other plugin events so a callback the app does not use cannot hit a null handler inside the plugin.

## Foreground

`opened: false` shows the in-app banner when the payload has a title, alert, or fallback name. The banner sits at the top, uses `AppColors.brandGradient` on a 5px rail, the IUQT logo, `toneCard` / `toneInk` / `toneMuted` for light and dark, and 18px corners. It dismisses itself after 4 seconds. The close button dismisses it. A tap dismisses it and runs the same route as a shade tap.

The banner is skipped when:

- The type is `session_replaced` (confirm the session, then log out only if the server rejected it)
- The type is `incoming_call` (the existing call screen is the UI)
- The type is `call_cancelled` or `call_ended` (the call is dismissed, no banner)
- `new_message` and that conversation is already on screen
- Title and body are both empty

The app does not schedule its own Android notification. JPush posts the shade notification. This plugin’s `setUnShowAtTheForeground` returns immediately on Android, so the shade can still appear while the app is open. The banner is the in-app layer. It is not a second local notification.

There is no app setting that hides message preview text. The banner shows the title and alert the server already built.

## Background

JPush displays the system notification. The Flutter handler for a tap is `onOpenNotification`. Routing waits until the session status is `ready` and the route is not splash, onboarding, phone, OTP, or profile setup. One pending action is kept. A newer tap replaces it. The router listener and the session listener both try to flush that action.

## Killed / cold start

`getLaunchAppNotification()` runs once after a successful setup. A non-empty map is handled as a tap. The same tap may also arrive as `onOpenNotification`. The duplicate guard below drops the second one.

## Duplicates

A key is `open|type|call_id|message_id|request_id|conversation_id` or the same with `receive`. The same key inside 4 seconds is ignored. A receive and a later tap are different keys, so the tap still navigates.

`new_message` is only pushed when the socket did not deliver the message. If both ever arrive, the open chat already updates from the socket, and the banner is hidden while that conversation is visible.

## Incoming calls

`incoming_call` does not build a second call screen and does not call accept or decline.

1. If `ringing_expires_at` is in the past, a tap opens the Calls tab. A foreground delivery does nothing.
2. Otherwise `CallController.restore()` runs. That is the existing `GET /api/v1/calls/active` path. If the user is still ringing, the current incoming UI and `CallRingtoneHost` take over.
3. `restore()` returns immediately if a call is already outgoing, incoming, or active, so a push plus the socket `call.incoming` event do not stack two calls.
4. If the user tapped and restore did not land on incoming or active, the Calls tab opens.

`call_cancelled`, `call_ended`, and `call_missed` call `closeIfMatches(callId)`. That method only clears local call state when the current call id matches. It does not call the end, cancel, or leave API. Clearing the phase stops the ringtone host. A missed-call tap also opens the Calls tab.

## Permission and failures

- Notification permission denial: `requestRequiredPermission` is best-effort. Setup and device registration continue.
- JPush setup failure: logged, app keeps running, a later `_boot` can retry because setup is not marked done.
- Device POST failure: logged, login is unchanged, the in-memory “already posted” flag is not set.
- Network loss on DELETE: logout still clears the local session.
- Unknown `extras.type`, or a payload with no `type`: ignored.
- Missing ids (`conversation_id`, `call_id`, `user_id`): that destination is skipped. Friend-accepted with no `user_id` opens the contacts list.
