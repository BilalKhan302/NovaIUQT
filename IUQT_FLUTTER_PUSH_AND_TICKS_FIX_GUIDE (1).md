# IUQT Flutter — Push notifications and message tick repair guide

**Audience:** Flutter developer and Cursor  
**Scope:** JPush registration, Android/iOS notification delivery, sockets, local message persistence and delivery/read receipts.  
**Source reviewed:** [NovaIUQT — main](https://github.com/BilalKhan302/NovaIUQT) snapshot `522e15a8788e4d46d4a6460a9374aca759c55203` (17 December 2026).  
**Companion:** `IUQT_BACKEND_PUSH_AND_TICKS_FIX_GUIDE.md`.

Revision 4 adds the verified backend commit review and concrete integration contract in section 0. It supersedes any earlier instruction to wait for a hypothetical backend contract. Revision 3 adds the callback and notification-tap/cold-start repair (F9). Revision 2 includes a static inspection of the actual pre-fix Android APK supplied on 17 December 2026, a real-device/JPush console test procedure, and an explicit backend-to-Flutter handoff. This is a source-code and compiled APK audit, not a claim that a repaired APK has been tested. The deployed backend, JPush console, installed/running device configuration and production logs were not accessible. Recheck line numbers against your current branch before editing. Do not paste production secrets into Cursor or logs.

## 0. Latest backend verification — READ FIRST (17 December 2026)

The backend owner pushed [commit 5632093f2f82dea8861e66072f6b7fdd3c70a56d](https://github.com/mahzaz1/apis.iuqt/commit/5632093f2f82dea8861e66072f6b7fdd3c70a56d) to main at 19:19 China/Singapore time, entitled "Harden JPush push and tick confirmation per backend fix guide." The GitHub ZIP's embedded commit identity matches that hash. I compared the actual new source with the previous backend snapshot 5d0cb3d0d5ce76a9087ea47a8fd5eefb6150c9df; the source changes are real. This is static review, not confirmation that the updated commit is deployed, compiling, or passing live tests. No usable Go compiler or real Android devices were available for this review. Obtain the deployed commit/environment and actual backend test logs before final sign-off. If either repository changes subsequent to these snapshots, compare the latest code rather than applying outdated line numbers verbatim.

### 0.1 What was implemented and what remains

| Backend area | Status at 5632093 | Flutter implication |
|---|---|---|
| B1 JPush configuration | Production defaults to requiring real credentials unless JPUSH_REQUIRED explicitly overrides. Startup logs masked app key, APNs mode and callback state. Credential presence is checked; actual provider authorization still requires runtime test. | No Flutter API change. Ensure the installed app uses same existing JPush app identity and actual release config. |
| B2 push results and token errors | Per-batch provider msg_id/RIDs, explicit accepted/partial/failed/no target results, no mass RID deletion on 1011. Device repository unchanged; token ownership uniqueness across accounts, durable failed-send retries/outbox not implemented. | F2 registration retry/refresh/logout is still needed. Never call undocumented endpoints or assume stale token ownership fixed. Backend must address cross-account ownership. |
| B3 delayed push | New PushFallbackScheduler uses 4-second in-process per-message/per-recipient timer for apparently viewing target chat in both HTTP/WS send paths. REST delivered ACK cancels timer. | F4/F5 mandatory; use authenticated REST ACK after local commit (existing socket ACK may be additional). Accurate visibility avoids redundant suppress/fallback. |
| B3 residual | WS-only ACK handler and both read handlers do not call CancelFallback in the compared commit. Provider delivery marker cancels, but timer is not durable and does not re-check DB/visibility before firing. | REST ACK helps avoid redundant fallback; it does not justify lying about delivery or visibility. Backend follow-up for WS/read cancellation, verified active view, concurrent/duplicate sends, restart-safe scheduling. |
| B4 provider report | Push-response IDs use UseNumber; explicit report status 0 for targeted RID only, checks due times and poll backoff; 15s worker tick, first attempt due 8s, then 15/30/60/120/300s delays. | Sender may receive verified device receipt asynchronously, if actual JPush account/channel provides it. Never use a client timer to manufacture ticks. |
| B4 callback | Existing callback validates Basic Auth when configured and now requires a pending row; however it accepts missing provider msg_id or missing/unparseable recipient and only checks msg_id mismatch when supplied. No exact delivered event/status / targeted registration_id validation. json.Unmarshal on callback uses float64 for numeric msg_id; pending lookup selects first row by message and optional recipient, not exact provider batch. | Backend correction and real provider sample/entitlement verification still necessary for trustworthy offline two-grey ticks. App durable ACK is reliable evidence; never use the callback result as proof the actual Flutter DB already contains content. |
| B5 persisted read status | MongoDB update pipeline sets delivered_at if transitioning directly sent→read, in private/group. No new status replay/lookup endpoint or durable sender event outbox. | F5–F8 still necessary. Reconcile old outgoing statuses using existing authoritative history/around route as below until server offers an additive batch-status/receipt-replay contract. |
| B6 group history | AggregateOutgoingGroupStatuses now returns read if all stored recipient receipts are read; delivered if all are delivered/read; otherwise sent. Uses existing send-time receipt records. Both normal history and around enrich outgoing group items. | Treat server history as authoritative aggregate. Live events remain per-member (user_id), not overall group status; NEVER mark an entire group delivered/read when first recipient ACKs. |
| B7 multi-instance | Hub/fan-out topology unchanged. | Conditional backend/DevOps follow-up if multiple replicas; use reconciliation on sender reconnect. |
| B8 console/native settings | Better startup mode/logs. Provider push body still visible notification plus custom message with same extras; no evidence that console or OEM/APNs config was actually completed. | F1/F3 vendor SDK and iOS/APNs settings remain Flutter + console work. |
| B9 notification tap | API payload helper and JPush notification body format unchanged; delayed fallback does not populate group_name as normal push path does. No new verified native click handling. | F9 mandatory. Resolve actual conversation kind from authenticated metadata/local trusted records or existing group lookup; group_name is only presentation, not a reliable type discriminator. Coordinate backend filling group name/kind consistently; test warm/cold taps. |

**Bottom line:** Start Flutter F1–F9 now. Server-facing REST routes, event names and payload shapes have NOT undergone a breaking change in this commit; the work is primarily internal backend behavior plus group status returned in existing history. Do not rewrite API models or invent endpoints just because the backend guide proposed future ones. The remaining backend issues cannot all be fixed by Flutter and are not reasons to delay independent client fixes.

### 0.2 Exact confirmed backend contracts for Cursor

These contracts are from `internal/websocket/protocol.go`, `internal/websocket/client.go`, `internal/modules/chat/handler/handler.go`, `internal/modules/chat/service/service.go` and related repository in the reviewed latest commit. Example IDs below are placeholders to illustrate shape. Do not use them as actual ObjectIDs.

**Visibility (client → WS)**: `client.visibility`

Foreground while genuinely viewing target chat:
```json
{"type":"client.visibility","data":{"app_state":"foreground","conversation_id":"<conversation_id>"}}
```
Foreground but inbox, another page, or no chat:
```json
{"type":"client.visibility","data":{"app_state":"foreground","clear_conversation":true}}
```
Background:
```json
{"type":"client.visibility","data":{"app_state":"background","clear_conversation":true}}
```
Server trusts a visibility report for 30 seconds. Omitting conversation_id does NOT clear old state; empty string without clear_conversation also leaves the old one. Send explicit clear and actual app_state when leaving chat/entering background/resuming without active chat. Refresh valid foreground visibility before 30 seconds (e.g. every 10–15 seconds while truly foreground; recommended interval, not newly defined server mandate). Invalidate on route coverage/app lifecycle/session switch and report current visibility after connection.ready. Do not try to keep a zombie socket alive.

**Delivery acknowledgement (authenticated client → REST)**:
`POST /api/v1/chat/conversations/{conversation_id}/delivered`
```json
{"message_ids":["<stored_incoming_message_id>"]}
```
1–100 unique valid server message IDs per request, same authorized conversation and actual recipient. After durable local DB commit, enqueue persistent ACK; send/retry REST until confirmed success, treating a 200 response with empty message_ids as normal idempotency (already delivered/read). Response:
```json
{"conversation_id":"<conversation_id>","message_ids":["<newly_transitioned_id>"],"delivered_at":"<UTC timestamp>","user_id":"<recipient_user_id>"}
```
The response list represents **only newly transitioned messages**, not all input IDs. A WS send is not a commit acknowledgement. The existing optional socket event has same IDs:
```json
{"type":"message.ack_delivered","data":{"conversation_id":"<conversation_id>","message_ids":["<stored_incoming_message_id>"]}}
```
This commit cancels fallback in REST delivered handler only (plus verified provider path), so use REST even if the same ACK was sent via socket, and do not remove pending record just because a frame was enqueued. Retry with backoff and active account guard; handle per-batch failure and invalid/deleted IDs without permanently blocking valid ones.

**Read acknowledgement:** existing `POST /api/v1/chat/conversations/{conversation_id}/read` or socket `message.read` with conversation_id and message_ids array, max 100 unique IDs. Only when recipient is foreground with the intended chat visible and the applicable messages actually displayed/read; no read on push receive or general catch-up. ACK delivery even if unread. Preserve auth and outgoing/self handling.

**Sender events (server → WS):**
```json
{"type":"message.delivered","data":{"conversation_id":"<conversation_id>","message_id":"<message_id>","delivered_at":"<UTC timestamp>","user_id":"<recipient_user_id>"}}
```
```json
{"type":"message.read","data":{"conversation_id":"<conversation_id>","message_ids":["<message_id>"],"read_at":"<UTC timestamp>","unread_count":0,"user_id":"<reader_user_id>"}}
```
Note delivered is singular message_id; read is plural message_ids. For private chats, persist monotonic sent→delivered→read and merge all status sources by ID. For group chats user_id is an individual recipient; don't treat it as an aggregate or calculate against current membership alone. No new aggregate field in these events. Trigger coalesced authoritative history/around reconciliation after receipt events on outgoing group messages.

**Recovery via already-existing APIs:** `GET /api/v1/chat/conversations/{conversation_id}/messages` for normal history and direction=after miss-content catch-up. An old outgoing message's status may change without a new message, so do not rely solely on direction=after for receipts. For particularly old pending outgoing message IDs, use the existing authenticated `GET /api/v1/chat/conversations/{conversation_id}/messages/around/{message_id}?before=1&after=1` (side values must be positive; max 100), already wrapped in Flutter ChatRepository.around. It enriches returned items with group aggregate and private authoritative status. Coalesce/bound requests, merge by message ID, reconcile on reconnect/resume and group receipt events, preserve local pagination cursor. Use ordinary latest history for visible recent pending rows to avoid one request per message; around is a bounded targeted fallback. If many old pending items need updating, ask backend for additive authenticated batch status or durable receipt cursor; do NOT implement imaginary route. Merge monotonically, protect against stale response racing newer read, then update both thread and list.

**Device registration** remains POST /api/v1/devices with device_id, token (RID), platform; refresh authenticated association appropriately. Device GET/DELETE unchanged. Do not handle JPush MasterSecret/provider callbacks on Flutter.

**Push extras**: current server uses notification and custom message, both with string extra fields type=new_message, conversation_id, message_id, message_type, sender_id, sender_name, preview, user_id (recipient), and group_name when present in ordinary group push. Fallback group's name can be missing. Use canonical ID and authorized conversation metadata, not group_name presence alone. Keep existing friend, group, call/security types. Correct both onOpenNotification and getLaunchAppNotification path (F9). Real direct console push without business IDs is not expected to open a specific chat. Preserve all other working features.

### 0.3 Backend follow-up to request in parallel (do not make Flutter fake delivery)

1. Confirm 5632093 (or newer corrected commit) has been built, tested and deployed to the environment used by Flutter; show redacted startup logs with real JPush ready, APNs mode, exact private test push accepted and provider delivery proof for RID. Code pushed to GitHub is not deployment.
2. Finish B4 callback: parse with UseNumber, require exact non-empty valid provider msg_id, intended recipient and verified delivered event/target registration ID; lookup exact batch. If callback only signals a potential event, query authenticated report for actual targeted status before advancing. Confirm callback authentication matches actual JPush protocol and plan. Confirm optional status-report date/schema per provider; current query has no date. No false ticks.
3. Finish B3 ACK/read cancellation across WS/HTTP paths; revalidate delivery/visibility before firing, make schedule restart-safe/idempotent. Fix fallback group metadata. Do not inadvertently suppress alerts for background ACK.
4. Finish B2 RID ownership atomic reassignment/revocation with uniqueness and stale cleanup. Confirm no wrong-account private alerts after switching accounts. Add durable bounded push retry handling.
5. For scalable B5/B6 add authoritative batch status or replay, and optionally additive group aggregate in sender events, not a breaking route change. Until then Flutter reconciliation above is a supported workaround.
6. Confirm console/OEM/APNs registration, callback/report plan/coverage and two-physical-device results; ask for backend test execution output. Do not declare runtime fixes complete simply because changes compile or commit mentions the guide.

## 1. Executive conclusion

Your two symptoms are related but are not the same failure.

1. A notification appears only when IUQT is open. The Flutter project integrates the basic JPush SDK through a Flutter package, but it has not integrated manufacturer offline push channels. When the app's own connection stops running, the native OS/vendor notification path must operate independently. An open-app banner is not evidence of that path working. Registration reliability, Android notification settings and the iOS signed configuration also need attention. The backend has a separate notification-suppression and receipt problem.
2. One grey tick remains when the receiving application is closed. A socket cannot guarantee reception by a suspended or killed app. The current app also has gaps in persisting and acknowledging messages, syncing missed messages and reconciling old receipt statuses. Backend JPush device-delivery confirmation is needed if IUQT wants two grey ticks after a push has verifiably reached the recipient device even while Flutter is not running.

Do not solve these by keeping a Flutter socket alive indefinitely, marking messages delivered merely because the recipient has mobile data, or simulating successful delivery.

## 2. Is the JPush SDK ZIP being used?

**No — the archive itself is not wired into the Gradle build.** It is present in the root of the Flutter repository:

`jpush-android-6.3.1-release.zip`

The application actually obtains the standard SDK using:

- `pubspec.yaml`: `jpush_flutter: 3.6.4`.
- `pubspec.lock`: hosted package dependency.
- `android/app/build.gradle.kts`: JPush placeholders for the existing application ID, app key and channel; no dependency on the archive or its local AARs.
- `android/build.gradle.kts`: Maven repository configuration.
- `android/app/src/main/AndroidManifest.xml`: permissions and JPush service configuration.
- `docs/jpush/02-android-setup.md`: expressly documents the missing vendor channel integrations.

I inspected the archive contents and verified its integrity. It contains the Android core SDK (JPush 6.3.1 and JCore 5.6.0), sample projects and manufacturer/channel SDK components. The published Flutter plugin already specifies the same standard Android SDK versions. Gradle does not compile a ZIP simply because it sits in the repository.

| Component | Current implementation | Required action |
|---|---|---|
| JPush standard Android SDK | Via `jpush_flutter` | Keep one copy; confirm resolved release dependencies. |
| ZIP file itself | Not referenced by the build | Do not import it wholesale. Retain as reference or remove from tracked source once no longer needed. |
| Huawei, Xiaomi, OPPO, Vivo, Honor, Meizu channels | Not configured/integrated in the reviewed app | Configure only relevant manufacturers, using supported matching SDKs. |
| FCM channel | Not integrated in reviewed app | Assess for Google-enabled devices/markets; follow the JPush-supported channel integration. |
| Android vendor console credentials | Not verifiable from source | Set up each relevant manufacturer, package/signature and JPush console mapping. |
| iOS push | Flutter plugin exists; signed push entitlement configuration not established in reviewed source | Verify APNs and Xcode capability/provisioning separately. The Android ZIP cannot fix iOS. |

### Correct SDK integration route (P0)

1. Keep `jpush_flutter: 3.6.4` unless a tested upgrade is required. Do not mix plugin-provided core AARs with manual copies from the ZIP.
2. Inspect the resolved dependencies for every actual distribution variant. From `android/`, run:

   ```bash
   ./gradlew :app:dependencies --configuration releaseRuntimeClasspath
   ./gradlew :app:dependencyInsight --dependency jpush --configuration releaseRuntimeClasspath
   ./gradlew :app:dependencyInsight --dependency jcore --configuration releaseRuntimeClasspath
   ```

   If using flavors, use their real runtime classpath names. Inspect the merged manifest and APK/AAB, not just the source manifest. Confirm exactly one compatible JPush/JCore version and each intended vendor SDK.
3. Prefer Jiguang's documented native Maven integration for supported third-party Android channels. A companion package such as `jpush_flutter_android` 1.1.6 claims compatibility with the 3.6.1+ plugin family, but it is a separate package with an unverified publisher on pub.dev. Do not install it blindly. Audit its source, dependency versions and provenance first; if approved, use it as the integration route instead of duplicating the vendor SDKs manually. Its listed setup does not establish FCM integration; use the correct Jiguang FCM guide if needed.
4. Register the existing package `com.pwtool.iuqtapp` in the relevant vendor services, using the actual release signing fingerprint where required. Configure the vendor app ID/keys and correct service configuration files according to that vendor, and configure the JPush console. Do not paste server secrets into Flutter. Do not change the existing application ID or theme.
5. Make a signed release build and use the JPush console's registration/channel troubleshooting to confirm the vendor token is successfully acquired and mapped on real phones. A dependency existing in Gradle is not proof that its route is active.
6. If the official Maven/vendor instructions explicitly require a local vendor AAR, extract only the specified matching component and declare it according to that guide. Never copy the entire SDK demo, both core AARs, unrelated demo credentials or sample manifest into IUQT.
7. Check supported OS/market/device behavior. Android normal backgrounding or swiping the task away is not the same as force-stop from system settings. Android/iOS restrictions, blocked notifications, expired tokens, vendor policies and network conditions can prevent timely delivery; no SDK can guarantee delivery in every state.

References: [jpush_flutter 3.6.4](https://pub.dev/packages/jpush_flutter/versions/3.6.4), [plugin changelog](https://pub.dev/packages/jpush_flutter/changelog), [candidate Android companion](https://pub.dev/packages/jpush_flutter_android/versions/1.1.6), [official Android manufacturer-channel guide](https://docs.jiguang.cn/en/jpush/client/Android/android_3rd_guide), [JPush console integration](https://docs.jiguang.cn/en/jpush/console/push_setting/integration_set), [JPush quick checks](https://docs.jiguang.cn/jpush/quickstart/quick_check).

## 2A. Verification of your existing compiled Android APK (before fixes)

I inspected the APK provided by the project owner, rather than assuming it matched GitHub. This was a static inspection of the ZIP contents, binary AndroidManifest, DEX class definitions, SDK version metadata and native library paths. The archive passed its CRC test; this is not a signing certificate verification or a runtime test.

| APK property | Verified result |
|---|---|
| Android package | com.pwtool.iuqtapp |
| Version name / code | 1.0.0 / 2001 |
| Minimum / target Android API | 24 / 36 |
| ABI | arm64-v8a only |
| APK SHA-256 | 3d411c53ba68702e7d7364b3b98cb42ac20c994918fac9592f0ed0f5b73a188f |
| JPush core | 6.3.1 (manifest metadata and DEX) |
| JCore | 5.6.0 (manifest metadata and DEX) |
| AppKey | Present; matches the AppKey string in reviewed gateway source (not printed here) |
| JPush service and plugin components | Present; native PushService, custom service, receiver, provider, pushcore process and libjutils.so |
| Internet and POST_NOTIFICATIONS declarations | Present in final merged manifest |
| Huawei, Xiaomi, OPPO/Heytap, Vivo, Honor, Meizu push SDKs | No corresponding SDK implementations found in DEX class definitions |
| FCM | No Firebase Messaging or Google cloud messaging SDK implementations found; other Firebase component libraries appear, which do not establish FCM support |

This confirms the same missing manufacturer integrations observed in source. A Huawei badge permission or Firebase components library alone is not an integrated push channel. Do not reinstall core SDK from the archive. The APK's source commit cannot be proven from metadata: no supported VCS metadata was embedded. The APK demonstrates packaged dependencies, not actual registration, enabled notification permission, channel success or device delivery. Check the compiled fixed APK again after changes. For emulator tests, use a compatible ARM64 image or rebuild for the intended architecture; the current APK cannot be assumed to work on a conventional x86_64 emulator. Native vendor-channel behavior must be verified on the actual manufacturer device.

## 2B. JPush console: real-device baseline BEFORE either team rewrites code

JPush console is the provider's web dashboard, not the IUQT backend admin. Go to [Aurora/Jiguang official website](https://www.jiguang.cn/en), sign in and open Console. Ask the person who originally created the JPush app to provide appropriately scoped team access to the existing IUQT app. Do not create a second app/key just to run a test. Do not share account passwords or MasterSecret.

### Obtain the actual receiver's Registration ID (RID)

- Install the existing APK on real Android phone B; enable notifications when asked and confirm Android Settings > Apps > IUQT > Notifications. Open and log in to an authorized development test account. Use phone A with a different authorized development test account for end-to-end chat; two accounts logged in successively on one installation are not two devices.
- An RID belongs to a JPush app installation/device after successful registration with JPush servers. It is not the IUQT user ID, device_id, OTP, AppKey or the provider's per-push msg_id. The backend cannot generate a valid RID by inventing a string.
- The reviewed Flutter app already calls getRegistrationID() in JPushGateway.registrationId(), then DeviceRepository.register sends authenticated POST /api/v1/devices with device_id, token (RID) and platform. The backend developer can inspect the receiving test user's current device row, or the Flutter developer can obtain the RID through a **developer-only** diagnostic screen/log after SDK initialization. In development, GET /api/v1/devices under that user's authenticated session also uses the existing DeviceApi.list() contract; check returned fields and use backend DB if RID is not returned.
- With the phone connected via USB, enable USB debugging temporarily and check `adb devices`. Capture relevant logs with `adb logcat -v time` and filter for JPush/JCore/registration/device errors. The existing gateway sets debug from kDebugMode and does not deliberately print the full RID, so a release APK might not show it. Do not assume log absence proves no registration. Use the backend row or a controlled dev debug build as above; keep full RID private, and redact it in shared logs.
- A network-capable compatible emulator may register for standard JPush when supported; it cannot validate the target OEM's actual background restrictions and channels. Use real Android phone(s) for baseline and final sign-off. No real device/emulator was available in the APK review session. No accounts were created or messages sent.

### Test JPush independently of backend chat/socket code

1. In JPush console open the existing app matching the APK's package and AppKey.
2. Go to Message Push / Push Management / Create Push / Notification Message (消息推送 > 推送管理 > 创建推送 > 通知消息).
3. Choose Android, visible notification (not custom data-only), title `IUQT message`, body `You have a new message`, audience type Registration ID, and paste ONLY phone B's development RID. Use targeted test delivery, not broadcast; confirm the intended audience before sending.
4. Repeat one separately identifiable push while B is foreground, after B presses Home/locks screen, and after normal task dismissal. Explicit Android Force stop is a separate OS-restricted case and should not be used as a guarantee test. Check system tray as well as the app banner. Record manufacturer/model, Android version, permission settings, timestamps and actual display.
5. Preserve each provider msg_id. Open 配置管理 > 排查工具 > 消息查询 (Configuration Management > Troubleshooting > Message Query) and enter msg_id and RID; check lifecycle, vendor registration, notification permission, online state and error details where the account plan exposes them. Push Records (推送记录) is another place for provider results, but access to targeted records/status/callbacks may depend on plan; use server response and supported troubleshooting when unavailable.
6. Then send a real chat message from A to B with the same lifecycle states. Match the chat message ID, provider msg_id, push decision and receipt/DB transition. A direct console notification does not change IUQT message ticks because there is no stored IUQT chat message behind it.

Interpretation: If a direct visible console notification fails in background, fix native/console/OS setup independent of chat sockets. If direct notification works but chat notification fails, focus on backend's target/suppression/payload decision and exact provider results. If backend DB delivered but A's UI still has one tick, inspect receipt event and Flutter state merge/reconciliation. If no valid RID, fix registration before attempting either test.

Official instructions: [Create a push task](https://docs.jiguang.cn/en/jpush/quickstart/creat_push), [Android registration API](https://docs.jiguang.cn/jpush/client/Android/android_api), [message lifecycle troubleshooting](https://docs.jiguang.cn/jpush/quickstart/quick_check), [push records and access restrictions](https://docs.jiguang.cn/en/jpush/console/push_manage/record).

## 3. Agree on what ticks mean before changing code

| Indicator | Proposed product meaning | Required evidence |
|---|---|---|
| One grey tick — sent | The backend accepted and durably stored the message. | Successful send acknowledgement with server message ID. |
| Two grey ticks — delivered | The recipient app durably received the message, **or**, if the team explicitly adopts this product definition, the push provider verified delivery to the intended device. | App's authenticated delivery ACK after persistence, or backend's verified provider receipt for this exact recipient/message. |
| Two blue ticks — read | Recipient viewed the message in the active visible chat. | Authenticated read event/endpoint with IDs actually read. |

A device's internet connectivity is not a delivery receipt. A JPush request ID, an accepted push HTTP response, registered device ID, an open socket, or a message placed in a socket queue are not evidence of delivery. Provider notification arrival does not prove full chat contents are in local SQLite, nor does it prove a person saw the message. Use the second grey-tick definition if device-level delivery is desired; otherwise wait for the app to persist the message. Never make the icon's meaning dependent on a timer.

The existing icon selection in `lib/app/modules/chat_module/features/messages/widgets/chat_message_bubble.dart` (locate by `chat_message_bubble.dart`, status rendering around lines 308–323) is not the primary bug. Fix the evidence that reaches its status model.

## 4. Issue-by-issue Flutter repair

Paths below are relative to `lib/app/modules/chat_module/` unless specified. Frequently referenced files abbreviated below: `features/messages/individual/viewmodels/thread_controller.dart`, `features/messages/individual/views/chat_screen.dart`, `features/notifications/viewmodels/push_controller.dart`, `shared/services/chat_store.dart` and `shared/models/ws_events.dart`. Use the original Riverpod/MVVM architecture.

### F1 — P0: Foreground callbacks work, native background delivery not established

**Files:** `features/notifications/services/jpush_gateway.dart` (32–85); `features/notifications/viewmodels/push_controller.dart` (foreground routing around 205–215); Android files in section 2. Locate the controller by filename if its directory has moved.

**Before:** The native plugin receives callbacks; notification and custom-message callbacks share routing; the application renders an in-app banner when active. Background notification logic expects the native JPush tray. A local tray helper exists, but there is no need to execute Dart to show a valid remote visible notification. Missing manufacturer integration makes the app's own connection an unreliable background-only route.

**Change:**
- First run a console-generated visible notification to the exact registered RID, bypassing IUQT backend and sockets. Try foreground, home-screen background and normal task dismissal. Record OS settings and JPush channel. This isolates native setup from backend issues.
- Implement the channels in section 2. Confirm Android 13+ runtime POST_NOTIFICATIONS permission result, OS notification enablement, selected notification channel/importance, and device/vendor push-channel restrictions. Provide an understandable settings route if permission is denied; never silently claim notifications are enabled.
- Use the backend's native notification payload for background/terminated display. Keep the existing foreground themed banner, but avoid duplicate tray notifications or duplicate banners if both custom and notification callbacks fire. Do not launch Dart timers/foreground services as a workaround for OS termination.
- Make callback handling idempotent by message/event ID with an appropriate retention window; the current roughly four-second de-duplication window is too short for retry redeliveries. Separate display deduplication from the user's intentional tap navigation.
- Do not alter existing call functionality or UI to fix chat notifications.

**Why it works:** Visible remote notifications can be presented by the OS/vendor route without the Flutter process running. Foreground and background display are different mechanisms.

### F2 — P0: Registration ID retry and backend device mapping are unreliable

**Files:** `features/notifications/viewmodels/push_controller.dart` (registration around 133–159), `features/notifications/services/jpush_gateway.dart`, `features/notifications/apis/device_repository.dart` (24–42).

**Before:** Retry state is set once and not reset in its delayed retry path. A RID not ready at that time may never be linked until another lifecycle/connection event. Backend POST failures are not retried robustly; the repository's in-memory posted-registration cache can skip a necessary refresh even if the backend mapping was deleted. Device-token callbacks are not used to drive all necessary recovery.

**Change:**
- Initialize the SDK after the applicable privacy/consent and session prerequisites. Listen for SDK registration/connection/token changes and obtain the current RID.
- POST the authenticated registration through the existing device API. Treat only a successful backend response as registration success. Log status, masked RID, stable device identifier, platform/build and current user reference (no secret or full token).
- Replace the one-shot flag with a bounded retry/backoff state machine for RID readiness and HTTP failures; reset on success or a fresh session, cancel on logout/dispose, and retry when network/session becomes available.
- Revalidate on login, app restart/resume and relevant token change, with sensible debounce. Do not rely on an in-memory cache as permanent proof of backend registration.
- Guard every asynchronous result against the current account/session generation. Unregister the previous association on logout using the existing backend contract; coordinate atomic ownership replacement with backend. Keep the stable device ID; don't create multiple IDs for the same installation. A per-user alias is not necessary if registration_id addressing is working.
- Test login on the same phone with another account and confirm no old-account messages leak.

**Why it works:** The backend must have the exact currently valid RID for the current recipient to target the device. A successful push SDK initialization alone does not establish that mapping.

### F3 — P0 if iOS is supported: Complete native APNs configuration

**Files:** `ios/Runner/AppDelegate.swift`, `ios/Runner/Info.plist`, `ios/Runner.xcodeproj/project.pbxproj`, `jpush_gateway.dart`.

**Before:** The reviewed repository does not establish a configured signed Push Notifications entitlement/capability. Gateway initializes with `production: false`. The existing iOS guide also signals missing setup. This is a risk for actual iOS background delivery; only the signed build demonstrates whether it is present.

**Change:**
- Enable Push Notifications capability for Runner in Xcode with the correct existing bundle ID, Apple signing team and provisioning. Inspect the signed entitlements on the real build to confirm the correct `aps-environment`.
- Configure the correct APNs key/certificate, app ID and environment in JPush console. Coordinate backend `apns_production` for the target build; development/sandbox is different from TestFlight/App Store production.
- Verify authorization, APNs device token and JPush registration. Follow plugin-specific AppDelegate setup if required; do not blindly add handlers that conflict with the plugin.
- Enable Remote notifications background mode only if silent/background content processing is intentionally needed. Visible remote alerts do not require silent processing; iOS does not guarantee background execution or delivery timing of silent pushes.
- Test on a real device with signed development and distribution builds.

References: [JPush iOS FAQ](https://docs.jiguang.cn/en/jpush/client/iOS/ios_faq), [Apple push notification capability](https://developer.apple.com/documentation/usernotifications/registering-your-app-with-apns).

### F4 — P0: Socket presence doesn't reliably indicate the visible chat

**Files:** `shared/services/chat_socket_service.dart` (63–105, 204–224, 270–284), `chat_screen.dart` (90–125), chat route/controller.

**Before:** The lifecycle code sends background/foreground signals, but resume can omit the conversation ID rather than explicitly clear the old chat. Chat visibility is largely inferred from init/dispose, not whether that route is topmost. No continuing visibility freshness is guaranteed. If the process dies, Flutter may not emit another lifecycle event.

**Change:**
- Derive presence from actual app lifecycle plus actual topmost route (private/group chat and exact ID). Send an explicit no-chat/clear state when leaving chat, covering it with a different route, moving to background or resuming elsewhere. Confirm exact null/clear semantics with backend; do not invent an incompatible event field.
- On reconnect/ready, publish the latest real state, never an outdated chat from before disconnect. Refresh it periodically while foreground/visible, using an interval agreed with the backend's freshness window; stop refresh as soon as not visible.
- Stop trying to maintain an immortal socket in background. Disconnect if appropriate without breaking call-specific behavior; rely on valid native push and catch-up. On resume, reconnect once and trigger durable sync/ACK replay.
- Backend must expire stale visibility and schedule an ACK-based fallback push. Even a flawless Flutter lifecycle observer cannot guarantee a final packet when the OS kills the process.

**Why it works:** The server will not incorrectly suppress a notification because it believes the recipient is still looking at a chat that is actually closed.

Reference: [Flutter AppLifecycleState](https://api.flutter.dev/flutter/dart-ui/AppLifecycleState.html).

### F5 — P0: Delivery ACK may run before local database commit

**Files:** `features/conversations/viewmodels/conversation_list_controller.dart` (854–859, 957–1009), `shared/services/delivery_receipts.dart` (17–67).

**Before:** The global conversation handler can return when its list state is null. Incoming message handling may persist asynchronously and acknowledge concurrently. This couples correct delivery detection to a screen/provider being initialized. If the application crashes or the database write fails after ACK, the sender may see two grey ticks although no content was stored.

**Change:**
1. Initialize the authenticated account database and global message-inbox handler before connecting the socket or buffering incoming events.
2. For every `message.new`, validate the active recipient/account and stable server message/conversation ID. Deduplicate/upsert into local storage in a transaction; commit.
3. Create the pending delivery ACK record durably alongside that commit, or establish equivalent atomic retry behavior. ACK only the committed incoming IDs. Then update UI independently of whether the conversation list or chat is mounted.
4. Replay outstanding ACKs after network restoration, app startup, reconnect and resume. Use existing authenticated REST `POST /api/v1/chat/conversations/{conversation_id}/delivered` with `message_ids`; the existing socket `message.ack_delivered` may be used for low latency as well. A socket enqueue is not confirmation that the server committed the ACK. Use HTTP successful response or an explicitly coordinated server confirmation to remove pending ACKs.
5. Handle duplicates, transient errors and session changes. Do not ignore failures with a bare catch. Make the queue scoped to the correct account, use bounded backoff, and allow the server's existing idempotency to handle duplicate transport attempts.
6. For a notification tap, do not submit the notification's message ID as delivered merely because that ID appeared in the payload. Fetch/store the actual message first.

**Why it works:** A receipt will accurately represent successful local receipt and will survive temporary network or UI/provider failures.

### F6 — P0: Missed messages and ACKs aren't reliably recovered

**Files:** `shared/services/chat_sync.dart` (20–90), `shared/services/delivery_receipts.dart` (17–67), `thread_controller.dart` (1089–1104), conversation list prefetch around 229–247, `push_controller.dart` (281–309).

**Before:** Catch-up throttles for about 20 seconds and fetches bounded pages (20 pages at 20 items); ACK helper looks only at the latest 20 and may ACK an extra notification ID without proof of persistence. Selecting the latest local message as a cursor can skip earlier gaps if a newer socket message comes in first.

**Change:**
- Preserve existing local-first presentation and API pagination. On startup, resume, reconnect and valid notification tap, merge the missed messages with stable server IDs. Read from a stable confirmed synchronization watermark or coordinate a server cursor; do not derive it only from the largest ID/timestamp observed in a live event.
- Persist each confirmed page; handle out-of-order live events and duplicate messages without corrupting the cursor. If the work cap is reached, retain the continuation and schedule another pass. Distinguish throttling a successful refresh from throttling a previously failed gap recovery.
- Queue all newly committed incoming IDs, not merely the newest 20. Send in backend-accepted bounded batches. More than 20, 50 or 400 missed messages must not permanently leave older ones undelivered.
- On a notification tap, wait for authentication and correct chat route setup, fetch missing content if necessary, and acknowledge only committed records. Keep loading/error feedback when fetch fails.
- Sync old outgoing receipt states as well as new messages. Fetching history with direction=after cannot necessarily reveal changes to existing older messages. Coordinate a receipt summary endpoint or durable receipt cursor with backend; until then, explicitly reconcile relevant pending outgoing IDs using available authoritative history/status data.

**Why it works:** The moment the app reopens, missed messages and receipts converge instead of leaving permanent one-tick messages.

### F7 — P0: Read receipts must correspond to actual reading

**Files:** `thread_controller.dart` (1340–1358, 1830–1859), `chat_screen.dart` (90–125).

**Before:** New incoming handling can trigger read logic without waiting for persistence. A route ID remains associated with a chat even if UI is not actually foreground; the read helper uses a bounded set of messages.

**Change:**
- Enforce the agreed read rule: currently active foreground application, topmost intended conversation, messages rendered/considered read according to the existing UI design. Do not mark read in background, notification callback or general list sync.
- Persist before receipt; send IDs of the messages that qualify using current read contract. Batch/debounce and retry as appropriate. If the chat is not visible, only delivery is allowed.
- A read transition may legitimately imply delivery; never regress status afterward. Preserve existing blue-tick behavior for genuinely seen messages.

**Why it works:** Swiping away, locking the screen or receiving a native notification cannot accidentally turn grey ticks blue.

### F8 — P0: Receipt rendering must not regress or disappear

**Files:** `thread_controller.dart` (1729–1747), `features/conversations/viewmodels/conversation_list_controller.dart` (896–922), `chat_store.dart` (28–38), `ws_events.dart` (89–134).

**Before:** Thread receipt updates can directly assign status; some other paths already have a merge function. Out-of-order events and history response can therefore downgrade status. A global event may be discarded before list state exists. Group user IDs are parsed but not appropriately aggregated in Flutter.

**Change:**
- Centralize monotonic transitions: sent -> delivered -> read. Never replace read with a late delivered or delivered with stale sent. Keep failure/pending-send states separate; use stable server ID mapping after send ACK.
- Store incoming receipt events in the account database regardless of active UI and merge all history, socket and reconciliation results through the same transition rule. Update the thread and conversation list via existing state management.
- Subscribe consistently to the existing `message.sent`, `message.delivered`, `message.read`, and `connection.ready` flows. Match schema correctly: delivered is a single message reference; read may contain message IDs. Use server-authoritative status on reconnection.
- In group chats do not treat the first member's delivery or read event as the entire group's state. Agree with backend on recipient snapshots and aggregate/individual semantics, including member joins/leaves. Show two ticks for all eligible recipients only if that is the agreed meaning; otherwise explicitly show partial status through the message info UI. Preserve group-member receipt details.

**Why it works:** Sender's tick reflects durable, correct state even when a status event arrives late or sender was offline.

### F9 — P0: Notification tap / cold start / callback routing (reported separately by project owner)

**Files:** `features/notifications/services/jpush_gateway.dart` (32–85, 129–143), `features/notifications/models/push_payload.dart` (45–118), `features/notifications/viewmodels/push_controller.dart` (63–94, 115–169, 205–264, 281–309, 339–409), `features/notifications/widgets/push_banner_host.dart`, `lib/app/app.dart`, `lib/app/core/routing/app_router.dart`, `lib/app/core/routing/route_guards.dart`, Android MainActivity/merged manifest and the actual iOS app delegate/lifecycle configuration if affected. All four named callbacks are already registered. The gateway registers them before setup; **do not add a second independent JPush instance or register duplicate listeners**.

#### Callback ownership and exact behavior

| Entry point | Meaning | Required Flutter handling |
|---|---|---|
| onReceiveNotification | A notification payload was received and delivered to a running callback, not evidence of user interaction. | Normalize metadata, deduplicate receipt/display, synchronize if appropriate; foreground banner only when allowed and not viewing same conversation. Native JPush/OS handles background tray. Never automatically navigate/read merely because notification arrived. |
| onOpenNotification | User taps an existing notification. | Normalize and validate the intended target, enqueue typed open intent, wait until authenticated session and router are ready, then navigate once. |
| onReceiveMessage | Custom data-message callback when supported by live SDK/process. Not a visible alert or guaranteed background execution. | Process known business events (message recovery, friend/group, call/session signals) idempotently; share logical receive dedup with notification callback where both represent the same event; no automatic chat navigation/read. Keep existing call behavior. |
| onConnected | SDK connectivity event. | Retrieve actual RID, refresh authenticated device registration with bounded retry; log connectivity/registration status separately from app socket. No navigation, fake tick or unconditional success. |
| getLaunchAppNotification() | Retrieves notification launch payload if the application was started by a tap. Not a list of all pending pushes. | After handlers and native SDK startup as prescribed, drain the plugin's launch data through the same **opened** pipeline as onOpenNotification. Handle empty/nonempty launch results, pending initialization and dedup if both entry points report same interaction. |

The native OS may display notification even when no Dart callback runs. A normal background tap should resume/open; a killed-process tap should launch then route after app initialization. Not every OS/vendor delivers Dart callbacks while suspended/killed. Explicit Android force-stop and OS notification restrictions are separate tests. None of these callbacks alone proves full message persistence or reading. A provider server callback is separate and belongs to backend B4.

#### Confirmed source weaknesses (not yet proven as exact real-device cause)

- Current gateway maps onReceiveNotification and onReceiveMessage to opened:false, and onOpenNotification to opened:true; the existing _deliverLaunchNotification() calls getLaunchAppNotification() and forwards to the same handler. Good foundation; missing callback registration is **not** the diagnosis.
- PushController._handle drops everything with empty parsed type; _openConversation returns if conversation_id is missing. Missing/unsupported extras may therefore show a visible notification yet produce no navigation, with no diagnostic. PushPayload.readPushExtras supports top-level map, extras and cn.jpush.android.EXTRA as map or JSON string, but uses a first-match scheme. Real vendor, Android, APNs and launch payload shapes must be captured and tested. It may fail if metadata is in a different wrapper or partial nested map. Do not assume a vendor format without observing it.
- PushController._pending is one transient closure overwritten by later events. _flush clears it before running; _canNavigate only checks session ready and a list of blocked route paths. Actual appRedirect also considers conversation-list initialization and auth/onboarding conditions. A navigation submitted too early can be redirected to splash/home, while the pending action is already cleared. There is no confirmation that the intended route was reached. _whenReady also handles call events; maintain those semantics. Do not assume the observed tap failure is this race; trace it.
- Gateway does one launch retrieval after setup, and boot prevents concurrent setup. Verify the installed plugin's caching/consumption contract; if initial result is empty during plugin startup, recover through documented native/open entry and appropriate bounded readiness handling, not indefinite loops or multiple listener registrations.
- _ackOpened passes a notification's extra message ID to delivery receipt helper after a catch-up that can fail/throttle. It must not acknowledge an ID merely because it was supplied or tapped (see F5/F6).
- Existing dedupe distinguishes open/receive, normally by message/event fields with a four-second window. This is good separation but insufficient for delayed duplicate launch/open callbacks or multi-source delivery. A receive should never suppress a later genuine tap.

#### Implementation requirements

1. Initialize a single notification coordinator from the app root/session lifecycle, not dependent on any individual chat screen or banner's paint/build. Install all callbacks before SDK setup, preserving privacy consent. Keep banner rendering separate from event capture. Respect existing provider ownership/disposal; buffer early native events until Dart handling is ready. For warm resume keep the live callback path; for cold start use getLaunchAppNotification after native/plugin setup following version docs. Capture callback source explicitly (receive-notification, receive-message, open, launch, connected), timestamp, normalized event ID and routing result.
2. Normalize actual SDK payload shapes and validate required fields: type and stable IDs for each event. For new_message require conversation_id for chat navigation and message_id for reliable sync/correlation; sender_id/optional group metadata from existing backend payload and authenticated conversation fetch can determine route context. Never trust a payload to grant access: fetch/check conversation membership under current session. Support documented flat/nested JSON and actual provider wrapper formats without blindly merging untrusted conflicting values. On missing/invalid/stale payload, log reason (redacted), show an understandable unavailable message or fall back to authorized inbox when possible; do not silently do nothing or open arbitrary external URLs.
3. Model a typed pending notification-open intent with stable event identity, action, account/session scope, target IDs, timestamp/expiry and processing state rather than a disposable closure. Record it before routing; keep it until success or explicit safe terminal outcome. Persist minimal non-sensitive metadata if needed for startup/redirect/process-retry reliability with account-scoped storage, and clear on logout/account switch/expiry. A signed-out launch can wait for successful login; do not open another account's private chat. Define handling if more than one distinct tap arrives (e.g. latest explicit tap wins for navigation while call events retain their separate existing logic).
4. Gate navigation on actual authenticated session/current user, initialized account DB/inbox state, completed onboarding/profile/redirect prerequisites, mounted navigator and stable app route (use rootNavigatorKey and actual appRedirect behavior), and foreground/open interaction. Schedule on a safe frame or router-ready signal; serialize navigation. Confirm intended route is reached and authorized before consuming; if auth/splash redirect interrupts it, retain and retry after readiness; use bounded retry and explicit fallback, not infinite route loops. Do not start another chat route if already viewing that exact chat. Maintain back navigation and UI theme.
5. Deduplicate **reception** (same logical business event received through visible and custom push) separately from **open interaction** (same tap forwarded through onOpenNotification and getLaunchAppNotification). Use IDs supplied by backend/provider when available, scoped by account and action; use a documented conservative fallback when IDs absent, with bounded retention. Preserve a later real tap after prior receipt and intentional later taps; avoid stacking duplicate routes.
6. For message alert tap route to the correct individual or group conversation using the authoritative conversation ID and verified kind; if needed fetch/recover target conversation first. Sync missed content and commit to local DB, then ACK committed IDs only. Mark read only after actual foreground chat display under F7. For system/friend/group/call events reuse current type routing rules, restore only valid unexpired calls, never auto-answer simply because a notification is received, keep cancellation/session replacement authorization checks and existing working call architecture. Unsupported/missing/expired target goes to appropriate signed-in fallback (or safe error). Unknown notification types never silently route to arbitrary UI.
7. Verify native click/intent handoff before changing MainActivity. Existing Android activity is standard FlutterActivity with singleTop and a custom call-end method channel; the inspected plugin is jpush_flutter 3.6.4. Its changelog says 3.6.3 fixed Android manufacturer click/Flutter route handling and standard FlutterActivity does not need an extra host override. It also has iOS launch notification improvements in 3.6.1/3.6.2. Keep these compatible versions, inspect native and plugin logs/merged manifest on the real build and follow vendor integration official tap instructions. Do not blindly add onNewIntent overrides, turn off all Flutter deep links, or copy FCM-only click_action metadata. If native intervention is actually needed, follow installed JPush version's documented host integration and preserve ordinary Flutter deep links / existing call channel. For iOS delayed-engine/custom UIScene only, check official handoff guidance if the app actually uses this architecture.
8. Instrument all paths with message_id (or applicable event identifier), action type, masked recipient scope, lifecycle, callback source, parser result, queue/retry/route result, local DB/persistence and receipt outcome. Do not log actual private message body, full token/RID, secret, or personal identifying details. Separate diagnosis: (a) OS alert tap never starts app = native intent/channel/vendor routing; (b) app starts but only home = launch/callback/parser/router readiness; (c) wrong/missing chat = payload/authorized lookup; (d) chat opens but wrong ticks = sync/persistence/backend receipt.

**Backend coordination (B9):** Backend supplies a visible notification with valid existing extras type, conversation_id and message_id for chat; sender_id etc when applicable. Backend also sends custom message extras. Preserve consistent metadata across visible/custom and vendor routes, use supported tap behavior to bring IUQT to foreground, verify actual extras after tapping (not just sent JSON). Coordinate additive stable event ID/conversation kind only if genuinely needed; do not break current parsing. JPush console tests without these business extras only validate notification arrival/app launch; those generic alerts cannot be expected to open a specific chat.

**Acceptance tests:** (real signed builds, real devices with enabled notification channels)

| Case | Expected |
|---|---|
| Foreground incoming visible + custom callbacks for same chat event | One logical reception/banner when needed; no navigation until tap. |
| Foreground banner tap | Exact chat opens once; genuine receipt/read after correct persistence/visibility. |
| Background tray tap while app still running | App resumes, opens intended private/group chat exactly once. |
| Normal dismissed/killed process; tap existing native notification | App launches, restores authorized session, waits splash/inbox/router, opens exact chat once. |
| Open event and launch retrieval both deliver same tap | One navigation; prior receive callback does not block tap. |
| Launch retrieval empty / delayed SDK initialization | Trace and supported fallback; no lost valid open event or infinite navigation. |
| Notification while logged out or previous account | Safe login/authorization; stale or other-account target not opened. |
| Missing type/invalid conversation_id, unsupported event, revoked group membership, expired call | Visible diagnostics/safe destination; no unauthorized route or false receipt. |
| No network/deferred catch-up during tap | Safe loading/recovery; only stored messages acknowledged; retry sync. |
| Friend request, friend acceptance, group addition/removal, missed and incoming calls | Existing intended route/call behavior intact, no unrelated regression. |
| Targeted direct console alert with no IUQT business extras | Native tray tap starts/resumes app; opens safe default/inbox, not an invented chat. |

Official plugin sources: [jpush_flutter 3.6.4 README](https://pub.dev/packages/jpush_flutter/versions/3.6.4), [changelog](https://pub.dev/packages/jpush_flutter/changelog), [JPush Flutter interface](https://pub.dev/documentation/jpush_flutter/latest/jpush_interface/JPushFlutterInterface-class.html).

## 5. Expected private-message flow after both teams' repairs

1. Sender sends; backend stores and returns message ID; sender shows one grey tick.
2. Backend attempts socket delivery and determines actual visible-chat status; sends native push for background/offline or when fallback becomes necessary.
3. When Flutter is running, it stores the message in local DB, queues authenticated delivery ACK and retries until confirmed.
4. If Flutter is not running but the JPush provider verifiably confirms targeted device delivery, backend marks delivered if the agreed product rule allows it. Sender receives `message.delivered` and displays two grey ticks.
5. Recipient reopens: catch-up stores missed messages, retries ACKs and updates statuses. When the intended chat is actually viewed, send read receipt.
6. Backend commits read; sender displays blue ticks. Sender reopening later obtains authoritative status even if it missed an event.

## 6. Flutter diagnostic and acceptance test matrix

Use two real phones, known test accounts A (sender) and B (recipient), a fresh signed build, correct JPush console app, stable internet and normal permission settings. First verify a known valid RID via direct console push. Distinguish console SDK connection, provider device receipt, local persistence, backend state and UI state.

| Scenario | Expected result |
|---|---|
| B actively viewing A's chat | Incoming message is committed, delivery/read ACKs as appropriate; no redundant tray alert. |
| B foreground in another screen/chat | Message stored, two grey ticks after ACK; themed foreground alert; no false read. |
| B minimized (home/lock), network on | OS tray alert when allowed; grey tick after verified delivery, never blue just because alert appears. |
| B normal swipe-away/task dismissal | On supported channels and OS settings, native visible alert; two grey only if delivery confirmed. |
| B explicitly Android force-stopped / alerts blocked | No guarantee; record the actual outcome, do not mark fake delivery. Reopen and sync. |
| B airplane mode/offline | One grey until actual confirmation; sync after connectivity returns. |
| B receives push but taps after failed/throttled fetch | Do not ACK an unsaved ID. Fetch, store, then ACK. |
| Send more than 20, 50 and 400 messages while B offline | All pages ultimately sync and all committed incoming IDs ACK. |
| A offline when B receives/reads | A reconnects and sees authoritative updated receipt state. |
| Delayed/duplicate receipt events | No status downgrade and no duplicate messages/alerts. |
| Failed ACK HTTP / DB write / lost connection | Correct retry; no ACK prior to storage. |
| B changes accounts on the same device | Only the current account receives its data; no stale registration leaks. |
| Group with some members offline | Per-member receipt and agreed group aggregate are consistent in live and history. |
| Cold-start notification tap | Wait for correct signed-in account, open intended chat once, sync before delivery/read. |
| iOS development and TestFlight builds | Correct APNs environment and allowed native alerts on real hardware. |

Log a common correlation key: server message ID, chat ID, masked RID, provider push msg_id (exact string), event/HTTP status, timestamps, DB commit, current app state and receipt transitions. Do not log message content, auth tokens or server credentials. Compare the backend log for the same message ID with Flutter and JPush console evidence.

### Stop conditions / what to give the backend developer

- Direct JPush console notification fails only in background: investigate device/vendor/OS/app configuration first, not chat socket payload.
- Direct console notification works, but IUQT sends no push: inspect backend suppression, active presence and target selection.
- IUQT push accepted but never reaches a registered device: inspect provider route/config/permissions and delivery reports; accepted is not delivered.
- Provider confirms or local ACK succeeds but sender still shows one tick: inspect backend transition/event/reconciliation and Flutter state merge.
- Recipient gets blue tick without seeing chat: fix read gating on both sides.

## 7. Implementation order and backend handoff — do not wait to fix independent Flutter defects

**First:** both developers run the baseline in 2B and agree on the intended two-grey-tick definition. Ask backend developer to confirm whether their JPush account can actually provide verified device-level receipt for targeted pushes, including supported manufacturer routes. If not, retain genuine app ACK semantics. No client-side workaround can accurately guarantee two grey ticks for every closed app.

**Backend contracts now reviewed:** Follow section 0 for verified contract at commit 5632093. The backend developer should still complete the explicit follow-ups in 0.3 and provide live test evidence plus actual contracts for any further additive changes. Use the handoff table below for those changes and staging verification. Backend must keep existing API/event contracts backward compatible as far as possible. If the old APK has no manufacturer integrations or reliable ACKs, backend fixes alone are not sufficient.

**Flutter in parallel for independent work:** Flutter developer can immediately complete F1–F3 (native channel/permission setup, RID registration/retry, iOS signing setup), durable store-before-ACK logic using existing endpoints, and monotonic receipt merging. Test only with supported provider setup and agreed product semantics. Do not wait unnecessarily for all server changes. Implement F4–F9 against the verified contracts in section 0, and verify the deployed staging build before joint acceptance.

### Required handoff from backend to Flutter — ask backend Cursor to fill this in

| Contract / evidence | Current baseline or requirement | Backend response required |
|---|---|---|
| Deployed commit / base URL | Use existing environment | Confirm exact staging commit and environment. |
| Device registration | POST /api/v1/devices, device_id/token/platform; GET/DELETE existing routes | Confirm response, token refresh/ownership/logout semantics unchanged or supply additive changes. |
| Presence and chat clear | Existing socket presence; stale chat must be cleared | Provide exact event names/payload, foreground rule, null vs explicit clear, refresh/freshness interval and reconnect behavior. |
| Socket new-message delivery | Existing message.new | Provide authoritative message/conversation IDs and dedup key. |
| Delivery ACK | POST /api/v1/chat/conversations/{conversation_id}/delivered, message_ids; message.ack_delivered socket event | Confirm batch limit, success schema, idempotency, retryable error codes and whether explicit socket ACK confirmation is provided. |
| Sender delivered/read events | message.delivered and message.read | Confirm exact final JSON examples, status timestamps and single/list ID formats. |
| Read ACK | Existing REST/socket read contract | Confirm exact route/event/body, batch limits and authorization. |
| Missed content | Existing history direction=after pagination | Confirm stable cursor/watermark, page ordering, end/continuation behavior; agree recovery if live messages arrive out of order. |
| Missed receipt changes | Additive status lookup or receipt replay required | Supply actual route/schema/cursor/examples if added, authorization, paging, authoritative merge semantics. Do not implement a fictional endpoint. |
| Group message receipts | Per-member status, agreed aggregate | Confirm recipient snapshot definition, partial/full aggregate, history and live payloads. |
| Provider-based device receipt | Only explicit verified delivery evidence | Confirm JPush plan, routes, server receipt mapping, whether this is used to advance grey ticks, limitations and fallback. |
| Push notification extras and types | Existing chat/call/system extras and native payload | Supply sample redacted payloads for existing notification actions; preserve them or coordinate additions. |
| Compatibility | Existing old app behavior must continue where possible | List any breaking changes requiring coordinated release, DB migrations and new fields/defaults. |

**Do not make speculative Flutter changes just because backend guide lists a proposed improvement.** If the backend developer adds an endpoint or changes a socket payload, request the implemented code/diff, API/event examples and test output. Compare Flutter models, data parser, API paths, ACK queue and UI against actual new contract. Keep those examples in the project docs. Any exception to the preservation of existing working features must be justified and jointly tested.

### Final completion gate

- Backend staging supports truthful delivery/read transitions and logs exact native push decision, actual JPush result and verified receipt.
- Fixed signed APK includes intended supported channel SDKs; no duplicated core; valid RID mapping/native background console test.
- Flutter and backend test private/group chat, sender/recipient reconnection, database persistence and receipt replay together with the scenarios in section 6.
- The developer reports actual version/changes/tests and remaining account-plan/OS restrictions. Do not declare success before real device testing.

## 8. Cursor implementation instruction

Read section 0 first, then implement F1–F9 in order of dependency using the actual backend contract (commit 5632093), coordinating unresolved items with the backend companion guide. First validate actual build and console settings; do not add an entire ZIP or duplicate SDK dependencies. Preserve existing API paths/models wherever possible; obtain explicit agreement for additive receipt replay, presence-clear semantics or group aggregation changes. Preserve all current UI/theme, Riverpod architecture, authentication, calls, encryption/storage conventions and other modules. Do not rewrite the chat module or replace JPush. Add targeted tests for lifecycle, registration retry, persistent ACKs, monotonic status, cold/warm notification tap routing, payload normalization, duplicate callbacks and group behavior. Provide a changed-file list, explanation, actual Gradle dependency report, device/console test results and unresolved blockers. Do not claim tests passed unless executed.
