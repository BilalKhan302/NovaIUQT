# 6. Where a tap goes

Navigation uses the existing `GoRouter` and `AppRoutes`. No new screens were added.

The controller waits until `SessionStatus.ready` and the current path is not `/splash`, `/onboarding`, `/auth/phone`, `/auth/otp`, or `/profile/setup`. `needsProfile` holds the tap so it does not fight the profile-setup redirect.

| `extras.type` | Opened (tap or banner tap) | Foreground receive |
|---------------|----------------------------|--------------------|
| `new_message` | Push `/conversations/{conversation_id}`. Group name sets `kind=group` and the title. Otherwise the title is the sender name and `peer` is `sender_id`. `message_id` is used only to confirm delivery. If that chat is already open, it does not push again. | Banner, unless that chat is already open. |
| `friend_request` | Push `/contacts/requests` | Banner |
| `friend_accepted` | Push friend info for `user_id` with `friend=1` and the name as the title. No `user_id` opens `/contacts`. | Banner |
| `group_added` | Same conversation push as a message, using `group_name`. | Banner |
| `group_removed` | Go to `/chats`. If the inbox provider is alive, `refresh(force: true)`. | Same leave if that group chat is open. Otherwise a banner. The inbox still refreshes when it is alive. |
| `incoming_call` | Existing incoming call via `restore()`, or the Calls tab if the ring has expired or restore finds no ringing call. | `restore()` only. No banner. |
| `call_cancelled` | Dismiss the matching call. Stay on the current route. | Same dismiss. |
| `call_ended` | Dismiss the matching call. | Same dismiss. |
| `call_missed` | Dismiss the matching call, go to `/chats`, select the Calls tab. | Dismiss, plus a banner. |
| `session_replaced` | Log out through `sessionEvents.notifyReplaced()` only when `GET /me` says this session was replaced. A still-valid login clears the notification and stays signed in. | Same. No banner. |

## Calls tab

The Calls list is a tab inside `ConversationListScreen`, not its own route. `pushListTabProvider` holds `ChatListTab.calls` until that screen reads it. The screen applies it from a post-frame callback on first open and from `ref.listen` if it is already mounted, then clears the flag.

## Message highlight

A notification tap opens the chat at the latest messages. The search jump bar stays on the message-search screen.

## Friend accepted

The guide says “friends list / chat with `user_id`”. Opening a chat would require creating a conversation. The app opens the existing friend-info screen instead, which already has the path into a chat. It does not add a new create-conversation call from the push handler.

## Group removed

The open group is left with `router.go(/chats)`. The socket path for `group.member_removed` is unchanged. The push only refreshes the inbox and leaves the screen when this event arrives without the socket.
