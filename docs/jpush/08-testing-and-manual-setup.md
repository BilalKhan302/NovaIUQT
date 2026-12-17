# 8. Manual setup and what was checked

## You still need to do this

1. Full rebuild and reinstall. The plugin and the package name are native. Hot restart is not enough.
2. In the JPush console, the Android package must be exactly `com.pwtool.iuqtapp`. An older install used `com.example.iuqt`.
3. Confirm the console app key is `e45ecfab284363cbe6e86cca`.
4. Leave the Master Secret on the server.
5. On Android 13+, allow notifications when the system asks.
6. For iOS later: Push capability in Xcode, APNs key in the JPush console, and the server must set `apns_production` for TestFlight or the store. The guide says the server currently sends sandbox (`false`).
7. Separate shade channels (messages, calls, friends, groups) and Huawei / Xiaomi / OPPO / vivo apps are not in the backend guide. They were not added. Ask the backend for channel ids before adding them.

## Suggested device checks

Use two accounts. The sender stays online or triggers the event. The receiver is the device under test.

1. Cold start while logged in. Logcat / debug console should show a JPush registration id, then `POST /api/v1/devices` → 200.
2. Log out. `DELETE /api/v1/devices/{device_id}` should run before the session is cleared. The next account on that phone should get its own POST, not the previous user’s pushes.
3. Foreground message while the chat is closed: banner, and the shade may also show. Open that chat and send again: no banner for that conversation.
4. Background the app, send a message, tap the shade: that conversation opens, and `message_id` highlights when present.
5. Force-stop the app, send a message, tap the notification: after splash and session restore, the same conversation opens.
6. Friend request, friend accepted, group added, group removed: destinations in [06-navigation.md](06-navigation.md).
7. Incoming call while the app is open: existing incoming screen and ringtone, not a second call UI. After `ringing_expires_at`, a tap opens the Calls tab.
8. Cancel, end, and missed: the matching call leaves the screen. Missed also opens Calls.
9. Sign in on a second device: the first device logs out with the existing “signed in elsewhere” notice.
10. Deny notification permission: the app still opens and can register. The shade stays empty until the user allows notifications in system settings.
11. Airplane mode during register: login still completes. The next `onConnected` can post the device.

Online users should get chat messages on the socket, not as `new_message` pushes. Test message pushes with the receiver’s socket disconnected (app backgrounded or killed).

## What was verified here

- `dart analyze` on the notification feature and the touched Dart files: no issues, after adding the missing `_viewing` helper.
- `flutter build apk --debug` did not finish in this environment. The Gradle wrapper timed out connecting to `services.gradle.org` before it compiled the app. That was a network failure, not a JPush manifest error. Run the build on your machine.

No device received a real JPush during this work, so registration, taps, and each push type still need the checks above.
