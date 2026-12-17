# 2. Android setup

## Plugin instead of the zip

`jpush-android-6.3.1-release.zip` contains the AAR, JCore, vendor jars (Huawei, Xiaomi, OPPO, vivo, Meizu, Honor, FCM), a demo app, and a sample ProGuard file. The backend guide says to prefer `jpush_flutter` and not to copy those jars. That is what the project does.

Vendor-channel jars were not added. Those need console app ids the guide does not provide.

## Gradle

`android/build.gradle.kts` repositories:

```kotlin
maven { url = uri("https://maven.jiguang.cn/nexus/content/repositories/releases/") }
```

The plugin also adds that repository from its own `build.gradle`. It is repeated at the root so the app module can resolve `cn.jiguang.sdk:jpush:6.3.1`.

`android/app/build.gradle.kts` `defaultConfig`:

```kotlin
applicationId = "com.pwtool.iuqtapp"
minSdk = maxOf(21, flutter.minSdkVersion)
manifestPlaceholders["JPUSH_PKGNAME"] = "com.pwtool.iuqtapp"
manifestPlaceholders["JPUSH_APPKEY"] = "e45ecfab284363cbe6e86cca"
manifestPlaceholders["JPUSH_CHANNEL"] = "developer-default"
```

JPush 6.x requires API 21. `maxOf` keeps Flutter’s higher minimum if the Flutter SDK already requires more than 21.

`JPUSH_PKGNAME` must equal `applicationId`. The JPush console app must use the same package. A build still installed as `com.example.iuqt` will not match this console app.

Release `buildTypes` lists `proguard-rules.pro`. `minifyEnabled` is not turned on, so R8 is not shrinking the release build today. The keep rules are there for the day minify is enabled.

`android/app/proguard-rules.pro`:

```
-dontwarn cn.jpush.**
-keep class cn.jpush.** { *; }
-keep class * extends cn.jpush.android.service.JPushMessageReceiver { *; }
-dontwarn cn.jiguang.**
-keep class cn.jiguang.** { *; }
```

The zip’s own `proguard-rules.pro` and `consumer-rules.pro` were empty templates, so these keeps follow the public JPush rules.

## Manifest

`android/app/src/main/AndroidManifest.xml` adds:

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
```

Android 13 and newer need that permission at runtime. After `setup`, `JPushGateway` calls `requestRequiredPermission()` on Android. If the user denies it, registration can still succeed, but the shade will not show notifications.

The plugin merges its own receivers and `JPushCustomService` (`:pushcore` process). The app manifest does not redeclare them.

## SDK init values

`JPushGateway.start` calls, in this order:

1. `addEventHandler` (handlers exist before any callback)
2. `setAuth(enable: true)` so JPush 6 is allowed to run after consent
3. `setup(appKey: e45ecfab284363cbe6e86cca, channel: developer-default, production: false, debug: kDebugMode)`
4. On iOS only, `applyPushAuthority(sound, alert, badge)`
5. On Android only, `requestRequiredPermission()`
6. `getLaunchAppNotification()` for a tap that started the process

`production: false` matches the guide. iOS APNs production is a server flag (`apns_production`), not this Dart flag.

`start()` returns immediately on desktop. It ignores a second call. A thrown setup is logged and does not crash the app. `_setupDone` stays false so a later boot can try again.

## Channels and sound

The guide’s channel value is `developer-default`. It does not define separate Android notification channels for messages, calls, friends, or groups. The app does not invent those channel ids. Shade sound and importance stay on JPush’s default channel.

The LiveKit call and `CallRingtoneHost` (`incoming.wav` / `outgoing.wav`) are separate. Push handling does not start or stop those players except by dismissing the call state, which the ringtone host already watches.

## iOS

Dart calls `applyPushAuthority` when `Platform.isIOS`. The Xcode Push capability, the APNs key in the JPush console, and `apns_production: true` for store builds are not done. Android can run without them. The guide says the server currently sends `apns_production: false` (sandbox).
