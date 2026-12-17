# 4. Device registration

## Two ids

| Field | Meaning | Stored |
|-------|---------|--------|
| `device_id` | Stable id for this install. The app creates it. | SharedPreferences key `iuqt_device_id`. Survives logout. |
| `token` | JPush Registration ID from `getRegistrationID()`. | Not stored as a preference. Sent to the API. |

Format of `device_id`: `flutter-android-<uuid>` or `flutter-ios-<uuid>`. The platform prefix is chosen once, when the id is first created. Later launches reuse the saved string.

The id is in SharedPreferences, not in the secure session store. Logout clears tokens and the cached profile. It does not clear `iuqt_device_id`. The same phone then updates one server row instead of creating a new device every launch.

## Request

`DeviceApi.register` posts to `/api/v1/devices`:

```json
{
  "device_id": "flutter-android-…",
  "token": "<registration id>",
  "platform": "android"
}
```

`platform` is only `android` or `ios`. Desktop never registers.

The Dio client already sends the bearer access token. The path is not in `ApiPaths.publicPaths`.

## When it runs

`PushController._register` runs when:

- `_boot()` finishes and the session is `ready` or `needsProfile`
- JPush fires `onConnected`

It does nothing if there is no signed-in profile, no mobile platform, or the registration id is still empty.

If the id is empty, it retries once after 2 seconds. `onConnected` can also call `_register` later, which is the normal moment the id becomes available.

## Duplicates

`DeviceRepository` remembers the last successful `userId|registrationId` in memory (`_posted`). The same pair is not posted again in that process. The server upserts on `(user_id, device_id)`, so a new registration id for the same install updates the row.

The memory flag is cleared on unregister. The next login in the same process posts again. A cold start also posts once, which repairs a registration id the server may have deleted.

A failed post does not set `_posted`, so the next `onConnected` can try again. Failures are logged with `debugPrint` and do not surface as a login error.

## Logout and account switch

`SessionController.logout` calls `deviceRepository.unregister()` before the existing refresh-token logout and before `_clearLocalSession`. The bearer token is still present for the DELETE.

`DELETE /api/v1/devices/{device_id}`

A `404` is treated as success (already gone). Any other `AppFailure` is rethrown, and logout still continues because the session method catches it. If the delete fails, `_posted` stays set. The same user will not immediately post again. A different user has a different binding, so their login still posts.

`_replacedElsewhere` (socket `session.replaced`, HTTP session replacement, or the push type `session_replaced`) also unregisters before it clears the local session. The server may already have invalidated the token, so this DELETE can 401. That error is swallowed and the local logout still finishes.

Account switch is logout then login: DELETE for the old user, then POST for the new user with the same `device_id` and the current registration id.
