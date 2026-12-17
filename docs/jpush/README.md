# IUQT JPush integration

These notes describe the JPush work that is in the app now. They follow `FLUTTER_JPUSH_GUIDE.md` (the backend guide). That guide is still the source of truth for endpoints, extras, and credentials. These files explain how that guide was applied in this Flutter project.

The Android SDK zip `jpush-android-6.3.1-release.zip` was used as a version check only. Its jars were not copied into the project. The Flutter plugin downloads the same SDK.

| File | What it covers |
|------|----------------|
| [01-how-it-works.md](01-how-it-works.md) | End-to-end path from the server to a tap |
| [02-android-setup.md](02-android-setup.md) | Plugin, Gradle, manifest, ProGuard |
| [03-flutter-architecture.md](03-flutter-architecture.md) | Feature folder, Riverpod, Dio |
| [04-device-registration.md](04-device-registration.md) | Device id, registration id, login and logout |
| [05-notification-handling.md](05-notification-handling.md) | Foreground, background, killed, banners, duplicates |
| [06-navigation.md](06-navigation.md) | Where each `extras.type` opens |
| [07-session-and-privacy.md](07-session-and-privacy.md) | Consent, session replace, what stays unchanged |
| [08-testing-and-manual-setup.md](08-testing-and-manual-setup.md) | What you still configure, and what was verified |

## Credentials used

| Item | Where it lives |
|------|----------------|
| AppKey `e45ecfab284363cbe6e86cca` | `android/app/build.gradle.kts` and `JPushGateway.setup` |
| Channel `developer-default` | Same two places |
| Package `com.pwtool.iuqtapp` | `applicationId` and `JPUSH_PKGNAME` |
| Master Secret | Not in the app. Server only. |

## Dependency

`pubspec.yaml`:

```yaml
jpush_flutter: 3.6.4
```

That plugin’s Android build file depends on `cn.jiguang.sdk:jpush:6.3.1` and `cn.jiguang.sdk:jcore:5.6.0`, which matches the zip.
