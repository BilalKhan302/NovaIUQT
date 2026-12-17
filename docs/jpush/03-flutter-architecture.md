# 3. Flutter structure

Notification code lives in one feature. It is not piled into `main.dart`.

```
lib/app/modules/chat_module/features/notifications/
  models/device_models.dart      RegisteredDevice, DevicePage
  models/push_payload.dart       extras parser and PushPayload
  apis/device_api.dart           Dio calls
  apis/device_repository.dart    register / unregister rules
  services/jpush_gateway.dart    plugin wrapper
  viewmodels/push_controller.dart  Riverpod Notifier
  widgets/push_banner_host.dart  in-app banner
```

State is Riverpod 3 `Notifier`, same as the rest of the app. HTTP uses the existing `dioProvider`, so the access token interceptor already attaches `Authorization: Bearer`. No second HTTP client and no `http` package were added.

`uuid` was not added. The install id is a version-4 UUID built in `PreferencesService`.

## Who starts the feature

`IuqtApp` puts `PushBannerHost` in the same stack as the router child, above the page and under `CallOverlay` and `CallRingtoneHost`. The host watches `pushControllerProvider`, which keeps the controller alive for the life of the app widget.

The controller, on first build:

- Points `JPushGateway.onDelivery` and `onConnected` at itself
- Listens to `sessionProvider`
- Listens to GoRouter so a queued tap can run after splash
- Schedules `_boot()` on the next microtask

## Small hooks in existing files

These are the only existing files that learned about push:

| File | Change |
|------|--------|
| `lib/app/app.dart` | Host widget in the stack |
| `session_controller.dart` | `unregister()` before logout and before session-replaced clears tokens |
| `phone_screen.dart` | Checking the register terms box calls `onPrivacyAccepted()` |
| `call_controller.dart` | `closeIfMatches(callId)` dismisses that call locally |
| `conversation_list_screen.dart` | If `pushListTabProvider` is the Calls tab, the list selects Calls |
| `api_paths.dart` | `/api/v1/devices` and `device(id)` |
| `storage_keys.dart` / `preferences_service.dart` | `iuqt_device_id`, `privacy_accepted` |
| Android Gradle, manifest, ProGuard | Described in [02-android-setup.md](02-android-setup.md) |

Chat send and receive, socket event names, LiveKit, the call accept/decline bodies, and the database were not changed.

## Models

`RegisteredDevice` reads `id`, `device_id`, `platform`, `token`, `created_at`, `updated_at`.

`DevicePage` reads `items` for `GET /api/v1/devices`. The method exists on `DeviceApi`. Nothing in the UI calls it, because the app has no About / debug-devices screen.

`PushPayload` keeps every extra as a string. Empty and `"null"` values are treated as missing. Title and alert come from the plugin map (`title`, `alert`). If those are empty, the banner falls back to sender, group, user, or caller name, then to `preview`.
