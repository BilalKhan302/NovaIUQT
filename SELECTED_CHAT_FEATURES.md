# IUQT Chat Features Guide

Easy reference for these product features only:

1. [Single session on server](#1-single-session-on-server)
2. [Alias (private nickname)](#2-alias-private-nickname)
3. [Delete for everyone (5 minutes)](#3-delete-for-everyone-5-minutes)
4. [Pinned message](#4-pinned-message)
5. [Media gallery (audio, image, video, document, links)](#5-media-gallery-audio-image-video-document-links)
6. [Forward messages](#6-forward-messages)
7. [Forward / share friend contact](#7-forward--share-friend-contact)
8. [Date search / date-jump](#8-date-search--date-jump)

---

## How to read this doc

| Item | Meaning |
|------|---------|
| **Base URL** | `https://iuqt.novainpk.com` (local: `http://localhost:8080`) |
| **Auth** | Almost every call needs `Authorization: Bearer <access_token>` |
| **Errors** | Usually `{ "error": "human readable message" }` with `400` / `401` / `403` / `404` / `409` / `500` |
| **WebSocket** | `GET /api/v1/chat/ws` with the same Bearer token |

**WebSocket envelope (every event looks like this):**

```json
{
  "type": "<event name>",
  "data": { }
}
```

**Message fields you will see often** (history, send, forward, contact, WS):

| Key | Type | What it means |
|-----|------|----------------|
| `id` or `message_id` | string | Message id (`id` on send/forward; `message_id` in history/search) |
| `conversation_id` | string | Chat id |
| `sender_id` | string | Who sent it |
| `sender` | object | `{ user_id, username, display_name, profile_image }` |
| `receiver_id` | string | Private chats only |
| `message_type` | string | `text` · `image` · `video` · `audio` · `document` · `contact` |
| `content` | string | Text body; empty for media / contact / deleted tombstones |
| `media_id` / `url` | string | Media attachment |
| `duration_seconds` | number | Voice notes |
| `shared_contact` | object | Contact card snapshot (see §7) |
| `status` | string | `sent` · `delivered` · `read` |
| `deleted` | bool | Delete-for-everyone tombstone |
| `edited` / `edited_at` | bool / time | After a text edit |
| `forwarded` | bool | Message was forwarded |
| `forwarded_many_times` | bool | Forward chain count ≥ 5 → UI shows “Forwarded many times” |
| `created_at` / `updated_at` | time | Timestamps |
| `cursor` | string | Pagination token (history / search / gallery) |

---

## 1. Single session on server

**Idea in one line:** only **one device** can stay logged in. If you log in somewhere else, the old device is kicked immediately.

### 1.1 Login (creates the only live session)

| | |
|--|--|
| **Method / path** | `POST /api/v1/auth/login/verify` |
| **Auth** | None (OTP) |

**Request body**

```json
{
  "phone": "3409086301",
  "country_code": "+92",
  "otp": "123456"
}
```

| Key | Required | Notes |
|-----|----------|--------|
| `phone` | yes | National number only (no `+`, no leading country code) |
| `country_code` | yes | e.g. `+92` |
| `otp` | yes | Login OTP |

**Response — 200**

```json
{
  "message": "Login successful",
  "access_token": "...",
  "refresh_token": "...",
  "access_token_expires_at": "2026-12-15T12:00:00Z",
  "refresh_token_expires_at": "2026-12-22T12:00:00Z",
  "session_id": "674a00000000000000000099",
  "user": {
    "id": "...",
    "phone": "...",
    "country_code": "+92"
  }
}
```

| Response key | Why it matters |
|--------------|----------------|
| `access_token` | Use on every API + WebSocket |
| `refresh_token` | Rotate tokens later |
| `session_id` | **Store this.** Compare it with `session.replaced` events |
| `user` | Logged-in profile |

**What the server does on every successful login**

1. Verifies OTP  
2. Revokes **all** older sessions for that user  
3. Creates **one** new session and puts `session_id` (`sid`) into the JWTs  
4. Pushes `session.replaced` to older open sockets, then closes them  
5. Returns tokens + `session_id` to the new device  

### 1.2 Refresh tokens (same session — does **not** kick others)

| | |
|--|--|
| **Method / path** | `POST /api/v1/auth/refresh` |
| **Auth** | None (uses refresh token in body) |

**Request**

```json
{
  "refresh_token": "<current refresh token>"
}
```

**Response — 200**

```json
{
  "message": "Token refreshed",
  "access_token": "...",
  "refresh_token": "...",
  "access_token_expires_at": "...",
  "refresh_token_expires_at": "...",
  "session_id": "674a00000000000000000099"
}
```

`session_id` stays the **same**. Only a **new login** kicks other devices.

### 1.3 What happens on the old device

| Call | Result after login elsewhere |
|------|------------------------------|
| Any Bearer API | `401` with `"session replaced"` |
| `POST /api/v1/auth/refresh` with old refresh | fails (`session revoked`) |
| WebSocket reconnect with old access | rejected |

### 1.4 Realtime event

| Event | Who gets it | Purpose |
|-------|-------------|---------|
| `session.replaced` | Older device sockets for that user | Force logout UI |

```json
{
  "type": "session.replaced",
  "data": {
    "reason": "login_elsewhere",
    "session_id": "<winning / new session id>"
  }
}
```

| Data key | Behavior |
|----------|----------|
| `reason` | Currently `login_elsewhere` |
| `session_id` | The **new** winning session |

**Client rule**

- If local stored `session_id` **≠** event `session_id` → clear tokens, stop reconnect, go to login (`/login?reason=session`)
- If they **match** (device that just logged in) → **ignore** the kick

---

## 2. Alias (private nickname)

**Idea in one line:** you can give a friend a private label (alias). Only **you** see it. Other people never see your nickname for them.

### 2.1 Set or change alias

| | |
|--|--|
| **Method / path** | `PUT /api/v1/friends/nicknames/{user_id}` |
| **Auth** | Bearer |

`{user_id}` = the other person’s user id (not yourself).

**Request body**

```json
{
  "nickname": "Boss"
}
```

| Key | Rules |
|-----|--------|
| `nickname` | Non-empty string sets the alias. Empty string `""` **clears** it (same as DELETE). Max length enforced by server. |

**Response — 200**

```json
{
  "user_id": "674b00000000000000000001",
  "nickname": "Boss"
}
```

When cleared via empty string:

```json
{
  "user_id": "674b00000000000000000001",
  "nickname": null
}
```

**Errors**

| Status | When |
|--------|------|
| `400` | Nickname yourself, invalid id, nickname too long |
| `404` | Target user not found |

### 2.2 Clear alias

| | |
|--|--|
| **Method / path** | `DELETE /api/v1/friends/nicknames/{user_id}` |
| **Auth** | Bearer |
| **Body** | none |

**Response — 200**

```json
{
  "message": "nickname cleared"
}
```

### 2.3 Where you read the alias back

**A) Friendship status**

```http
GET /api/v1/friends/status/{user_id}
```

```json
{
  "user_id": "...",
  "status": "friends",
  "request_id": null,
  "nickname": "Boss"
}
```

**B) Private chat contact info**

```http
GET /api/v1/chat/conversations/{conversation_id}/contact
```

```json
{
  "conversation_id": "...",
  "type": "private",
  "user": {
    "user_id": "...",
    "username": "bob",
    "display_name": "Bob",
    "nickname": "Boss",
    "profile_image": null,
    "online": true,
    "last_seen_at": null
  },
  "relationship": { "status": "friends", "can_message": true },
  "conversation": { "pinned": false, "archived": false }
}
```

**C) Inbox list** — private participant may include `nickname` so the chat title can show your alias.

### 2.4 Realtime event

| Event | Who gets it | Purpose |
|-------|-------------|---------|
| `contact.nickname_updated` | **Owner only** (you) | Update inbox / header without refresh |

```json
{
  "type": "contact.nickname_updated",
  "data": {
    "user_id": "<target user id>",
    "nickname": "Boss"
  }
}
```

| Data key | Behavior |
|----------|----------|
| `user_id` | Person you nicknamed |
| `nickname` | New alias, or `null` when cleared |

**Client:** patch title / nickname for that `user_id` in inbox, open chat header, friends list, contact info.

---

## 3. Delete for everyone (5 minutes)

**Idea in one line:** you can remove **your own** messages for **everyone**, but only within **5 minutes** of `created_at`. After that, “Everyone” is gone and the API returns `403`.

Uses the same endpoint as delete-for-me; the switch is `for_everyone: true`.

### 3.1 API

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/conversations/{conversation_id}/messages/delete` |
| **Auth** | Bearer |

**Request body**

```json
{
  "message_ids": [
    "674c00000000000000000020",
    "674c00000000000000000021"
  ],
  "for_everyone": true
}
```

| Key | Rules |
|-----|--------|
| `message_ids` | 1–100 ids; all must be in this conversation **and** sent by **you** |
| `for_everyone` | Must be `true` for this feature |
| Age | Every selected message: `now - created_at ≤ 5 minutes` |

**Response — 200**

```json
{
  "conversation_id": "...",
  "message_ids": ["...", "..."],
  "deleted_at": "2026-12-15T10:00:00Z",
  "user_id": "...",
  "for_everyone": true
}
```

| Response key | Meaning |
|--------------|---------|
| `conversation_id` | Chat |
| `message_ids` | Messages that became tombstones |
| `deleted_at` | When the delete happened |
| `user_id` | Who deleted (you) |
| `for_everyone` | Always `true` here |

**Errors**

| Status | When |
|--------|------|
| `403` | Any message is not yours, **or** any message is older than 5 minutes |
| `400` | Bad ids / wrong conversation |
| `404` | Message not found |

### 3.2 What the server changes

1. Clears `content`, `media_id`, `duration_seconds`, and `shared_contact`  
2. Sets delete-for-everyone timestamp  
3. Keeps the row in history / inbox with `deleted: true` and empty body (tombstone)  
4. If that message was pinned → auto-unpin (`reason: "deleted"`)  
5. Broadcasts WebSocket to **all** participants  

### 3.3 Realtime event

```json
{
  "type": "message.deleted",
  "data": {
    "conversation_id": "...",
    "message_ids": ["...", "..."],
    "deleted_at": "...",
    "user_id": "...",
    "for_everyone": true
  }
}
```

| Data key | Client behavior |
|----------|-----------------|
| `for_everyone: true` | Tombstone rows (`deleted: true`, clear text/media) — do **not** remove the bubble |
| `message_ids` | Which messages to update |
| Inbox | If `last_message.message_id` is in the list → set `deleted: true`, clear content → show “This message was deleted” |
| Replies | Quote preview becomes `reply_to.deleted: true` |

### 3.4 Delete for me vs everyone (quick compare)

| | Delete for me | Delete for everyone |
|--|---------------|---------------------|
| Who | Any participant (on messages they can see) | **Sender only** |
| Time limit | None | **5 minutes** from `created_at` |
| Body | `for_everyone: false` or omitted | `for_everyone: true` |
| Others still see original? | Yes | No — tombstone |
| WS audience | You only | Everyone in the chat |

---

## 4. Pinned message

**Idea in one line:** WhatsApp-style **shared** pins. Everyone in the chat sees the same pins. Anyone can unpin. Pins always expire. Max **3** pins per conversation.

### 4.1 Pin a message

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/conversations/{conversation_id}/messages/{message_id}/pin` |
| **Auth** | Bearer |

**Request body**

```json
{
  "duration": "24h"
}
```

| `duration` value | Expires after |
|------------------|---------------|
| `24h` | 24 hours |
| `7d` | 7 days |
| `30d` | 30 days |

**Response — 200**

```json
{
  "conversation_id": "...",
  "message_id": "...",
  "pinned": {
    "message_id": "...",
    "pinned_by": "...",
    "pinned_at": "...",
    "expires_at": "...",
    "message_type": "text",
    "content": "Hello",
    "deleted": false
  },
  "pinned_messages": [
    {
      "message_id": "...",
      "pinned_by": "...",
      "pinned_at": "...",
      "expires_at": "...",
      "message_type": "text",
      "content": "Hello",
      "deleted": false
    }
  ]
}
```

| Key | Meaning |
|-----|---------|
| `pinned` | The pin you just created/updated |
| `pinned_messages` | Full list of **active** pins after this action |
| `pinned.message_id` | Which message |
| `pinned.pinned_by` | Who pinned |
| `pinned.pinned_at` | When |
| `pinned.expires_at` | When it auto-unpins |
| `pinned.message_type` / `content` | Preview for the banner |
| `pinned.deleted` | Normally `false` (tombstones cannot be pinned) |

**Rules**

- Caller must be in the conversation  
- Message must belong to that conversation  
- Delete-for-everyone tombstones **cannot** be pinned  
- Re-pinning the same message refreshes duration / `pinned_by`  
- At most **3** active pins → otherwise `400`  

### 4.2 Unpin a message

| | |
|--|--|
| **Method / path** | `DELETE /api/v1/chat/conversations/{conversation_id}/messages/{message_id}/pin` |
| **Auth** | Bearer |
| **Body** | none |

Any participant may unpin. Safe to call if already unpinned.

**Response — 200** — same shape as pin result, with unpin fields:

```json
{
  "conversation_id": "...",
  "message_id": "...",
  "unpinned": true,
  "reason": "manual",
  "pinned_messages": []
}
```

### 4.3 List pins

| | |
|--|--|
| **Method / path** | `GET /api/v1/chat/conversations/{conversation_id}/pins` |
| **Auth** | Bearer |

**Response — 200**

```json
{
  "items": [
    {
      "message_id": "...",
      "pinned_by": "...",
      "pinned_at": "...",
      "expires_at": "...",
      "message_type": "text",
      "content": "Hello",
      "deleted": false
    }
  ]
}
```

**Also available on message history**

```http
GET /api/v1/chat/conversations/{conversation_id}/messages?limit=50&direction=latest
```

Response includes `pinned_messages: [ ... ]` (active pins only).

### 4.4 Realtime + auto-expiry

| Event | When |
|-------|------|
| `message.pinned` | After a successful pin (all participants) |
| `message.unpinned` | Manual unpin, expiry sweeper (~every 30s), or delete-for-everyone of a pinned message |

**`message.pinned`**

```json
{
  "type": "message.pinned",
  "data": {
    "conversation_id": "...",
    "message_id": "...",
    "pinned": { "message_id": "...", "pinned_by": "...", "pinned_at": "...", "expires_at": "...", "message_type": "text", "content": "Hello", "deleted": false },
    "pinned_messages": [ /* full active list */ ]
  }
}
```

**`message.unpinned`**

```json
{
  "type": "message.unpinned",
  "data": {
    "conversation_id": "...",
    "message_id": "...",
    "message_ids": ["..."],
    "unpinned": true,
    "reason": "manual",
    "pinned_messages": []
  }
}
```

| `reason` | Meaning |
|----------|---------|
| `manual` | Someone tapped Unpin |
| `expired` | Duration ended (sweeper) |
| `deleted` | Message was delete-for-everyone |

**Client:** keep a pin banner under the header; tap jumps to the message; apply socket events without refetching.

---

## 5. Media gallery (audio, image, video, document, links)

**Idea in one line:** one gallery API for friend/group info tabs — Media / Docs / Links. Change `type` for each tab. Hidden delete-for-me and delete-for-everyone rows are skipped.

### 5.1 List a gallery tab

| | |
|--|--|
| **Method / path** | `GET /api/v1/chat/conversations/{conversation_id}/media` |
| **Auth** | Bearer |

**Query params**

| Param | Required | Rules |
|-------|----------|--------|
| `type` | **yes** | `image` · `video` · `audio` · `document` · `links` |
| `limit` | no | 1–100 (default **40**) |
| `cursor` | no | Opaque `next_cursor` from previous page (older items) |
| `include_counts` | no | `true` / `false`. Default **true** when `cursor` is empty; **false** when paging |

**Examples**

```http
GET /api/v1/chat/conversations/{id}/media?type=image
GET /api/v1/chat/conversations/{id}/media?type=audio&limit=40
GET /api/v1/chat/conversations/{id}/media?type=links&cursor=opaque...
GET /api/v1/chat/conversations/{id}/media?type=document&include_counts=false
```

**Response — 200 (media tabs: image / video / audio / document)**

```json
{
  "conversation_id": "...",
  "type": "image",
  "counts": {
    "image": 12,
    "video": 3,
    "audio": 5,
    "document": 1,
    "links": 8
  },
  "items": [
    {
      "message_id": "...",
      "message_type": "image",
      "media_id": "...",
      "url": "/api/v1/media/...",
      "filename": "photo.jpg",
      "mime_type": "image/jpeg",
      "file_size": 20480,
      "duration_seconds": null,
      "sender_id": "...",
      "sender": {
        "user_id": "...",
        "username": "bob",
        "display_name": "Bob",
        "profile_image": null
      },
      "created_at": "...",
      "cursor": "..."
    }
  ],
  "limit": 40,
  "next_cursor": null,
  "has_more": false
}
```

| Key | Meaning |
|-----|---------|
| `counts` | Badge numbers for all tabs (when included) |
| `counts.links` | Number of **messages that contain URLs** (not every exploded URL) |
| `items[].media_id` / `url` | Load / play / open the file |
| `items[].duration_seconds` | Present for voice notes (`audio`) |
| `items[].filename` / `mime_type` / `file_size` | File metadata |
| `next_cursor` / `has_more` | Pagination to older items |

**Links tab item** (`type=links`)

```json
{
  "message_id": "...",
  "message_type": "links",
  "link_url": "https://example.com/path",
  "content_preview": "check this https://example.com/path",
  "sender_id": "...",
  "sender": { "user_id": "...", "username": "bob", "display_name": "Bob", "profile_image": null },
  "created_at": "...",
  "cursor": "..."
}
```

| Key | Meaning |
|-----|---------|
| `link_url` | Extracted `http(s)://…` URL |
| `content_preview` | Snippet of the text message |

One text message can produce **multiple** link items (one per unique URL).

### 5.2 Upload media (needed before sending)

| | |
|--|--|
| **Method / path** | `POST /api/v1/media/upload` |
| **Auth** | Bearer |
| **Body** | `multipart/form-data` with field `file` |

**Response — 201**

```json
{
  "media_id": "...",
  "category": "image",
  "mime_type": "image/jpeg",
  "file_size": 20480,
  "url": "/api/v1/media/..."
}
```

| `category` | Comes from file sniffing |
|-----------|---------------------------|
| `image` | JPEG, PNG, GIF, WebP |
| `video` | MP4, MOV, WebM video |
| `audio` | MP3, WAV, OGG, M4A, WebM audio |
| `document` | PDF |

### 5.3 Send media into a chat

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/conversations/{conversation_id}/messages/media` |
| **Auth** | Bearer |

**Request**

```json
{
  "media_id": "<from upload>",
  "type": "image",
  "duration_seconds": null,
  "reply_to_message_id": ""
}
```

| Key | Rules |
|-----|--------|
| `media_id` | Required — from upload |
| `type` | `image` · `video` · `audio` · `document` (must match file category) |
| `duration_seconds` | Optional; only for `audio` (1–600) |
| `reply_to_message_id` | Optional quote |

**Response — 201** — full message object (`message_type` = that type, with `media_id` / `url` / etc.).

Realtime: `message.sent` to sender, `message.new` to recipients.

### 5.4 Fetch a media file

```http
GET /api/v1/media/{media_id}
Authorization: Bearer <access_token>
```

Streams the file if you own it or share a conversation that contains it.

### 5.5 Gallery rules

- Caller must be able to read the conversation (same as history)  
- Newest first; `cursor` pages older  
- Media items need a real `media_id`; links come from text `https?://…`  
- Voice in the Audio tab: use `url` + `duration_seconds` like a normal voice bubble  

---

## 6. Forward messages

**Idea in one line:** select **one or many** messages in a chat, pick friends/chats, send copies. Each copy has `forwarded: true`. Long chains show “Forwarded many times”.

### 6.1 API

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/messages/forward` |
| **Auth** | Bearer |

**Request body**

```json
{
  "source_conversation_id": "<current chat>",
  "message_ids": ["msg1", "msg2"],
  "target_user_ids": ["friendId1", "friendId2"],
  "target_conversation_ids": []
}
```

| Key | Rules |
|-----|--------|
| `source_conversation_id` | Chat you are forwarding **from** |
| `message_ids` | 1–20; must belong to source chat; visible to you; **not** delete-for-everyone |
| `target_user_ids` | Friends — private chat is created/fetched automatically |
| `target_conversation_ids` | Existing private/group chats you can send in |
| Targets total | At least one; max **5** combined (`target_user_ids` + `target_conversation_ids`) |

**Response — 201**

```json
{
  "targets": [
    {
      "conversation_id": "...",
      "messages": [
        {
          "id": "...",
          "conversation_id": "...",
          "sender_id": "...",
          "sender": {
            "user_id": "...",
            "username": "ada",
            "display_name": "Ada",
            "profile_image": null
          },
          "message_type": "text",
          "content": "hello",
          "media_id": null,
          "url": null,
          "duration_seconds": null,
          "shared_contact": null,
          "status": "sent",
          "deleted": false,
          "edited": false,
          "forwarded": true,
          "forwarded_many_times": false,
          "created_at": "...",
          "updated_at": "..."
        }
      ]
    }
  ]
}
```

| Key | Meaning |
|-----|---------|
| `targets[]` | One entry per destination chat |
| `targets[].conversation_id` | Destination |
| `targets[].messages[]` | New message copies (same order as chronological source) |
| `forwarded` | Always `true` on copies |
| `forwarded_many_times` | `true` when forward chain count ≥ **5** |

### 6.2 Behavior

- Copies text, media, audio duration, and contact snapshots  
- **Does not** copy reply quotes  
- Increments internal forward chain count  
- Fans out WebSocket: `message.sent` (you) and `message.new` (recipients)  
- History / inbox `last_message` include `forwarded` / `forwarded_many_times`  

### 6.3 UI hints

- Multi-select → Forward → friend/chat picker (max 5 destinations) → Send  
- Bubble shows italic **Forwarded** or **Forwarded many times**  
- Forwarding a **contact** message copies `shared_contact` and keeps `forwarded: true`  

---

## 7. Forward / share friend contact

**Idea in one line:** share a friend’s profile (or your own) as a **contact card** (`message_type: "contact"`). Snapshot is stored so the bubble still works if profiles change later.

### 7.1 Share contact to friends / chats

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/messages/share-contact` |
| **Auth** | Bearer |

**Request body**

```json
{
  "contact_user_id": "<friend or self>",
  "target_user_ids": ["friendId1"],
  "target_conversation_ids": []
}
```

| Key | Rules |
|-----|--------|
| `contact_user_id` | Required — yourself, or a **current friend** |
| `target_user_ids` | Friends — private chat created/fetched |
| `target_conversation_ids` | Existing chats you can send in |
| Targets total | At least one; max **5** combined |

**Response — 201** — same outer shape as forward:

```json
{
  "targets": [
    {
      "conversation_id": "...",
      "messages": [
        {
          "id": "...",
          "conversation_id": "...",
          "sender_id": "...",
          "message_type": "contact",
          "content": "",
          "shared_contact": {
            "user_id": "...",
            "username": "ada",
            "display_name": "Ada",
            "profile_image": "/api/v1/media/...",
            "is_friend": true
          },
          "status": "sent",
          "deleted": false,
          "edited": false,
          "forwarded": false,
          "forwarded_many_times": false,
          "created_at": "...",
          "updated_at": "..."
        }
      ]
    }
  ]
}
```

### 7.2 Send contact into the **current** chat

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/conversations/{conversation_id}/messages/contact` |
| **Auth** | Bearer |

**Request**

```json
{
  "contact_user_id": "<friend or self>"
}
```

**Response — 201** — single message object with `message_type: "contact"` and `shared_contact`.

### 7.3 `shared_contact` keys

| Key | Type | Meaning |
|-----|------|---------|
| `user_id` | string | Contact’s user id |
| `username` | string \| null | Snapshot username |
| `display_name` | string \| null | Snapshot display name |
| `profile_image` | string \| null | Snapshot image URL |
| `is_friend` | bool | **Viewer-relative** — are *you* friends with this contact right now? |

**How `is_friend` works**

- Not stored permanently as “truth for everyone”  
- Computed for the **authenticated viewer**  
- On history / `message.new`, each recipient gets their own value  
- FE uses it for **Message** vs **Add friend** — no extra status API call needed  

### 7.4 Behavior + realtime

- Snapshot only (no live presence on the card)  
- Delete-for-everyone clears `shared_contact`  
- Forward of a contact message copies the snapshot and sets `forwarded: true`  
- Realtime: `message.sent` / `message.new` include `shared_contact`  
- Inbox last-message preview style: `Contact: <name>`  

### 7.5 Also via forward (§6)

Selecting an existing contact message and calling `POST /api/v1/chat/messages/forward` copies that card to other friends/chats with `forwarded: true`.

---

## 8. Date search / date-jump

**Idea in one line:** search a chat by calendar day (and/or text). For WhatsApp-style “jump to that day”, search by date, then load a window **around** a hit message.

### 8.1 Search (text and/or date)

| | |
|--|--|
| **Method / path** | `GET /api/v1/chat/conversations/{conversation_id}/messages/search` |
| **Auth** | Bearer |

**Query params**

| Name | Required | Description |
|------|----------|-------------|
| `q` | no* | Search text (1–100 chars after trim) |
| `date` | no* | Single day `YYYY-MM-DD` (WhatsApp “search by date”) |
| `date_from` | no* | Inclusive range start `YYYY-MM-DD` (ignored if `date` set) |
| `date_to` | no* | Inclusive range end `YYYY-MM-DD` (ignored if `date` set) |
| `tz_offset_minutes` | no | Client offset from UTC in **minutes** (e.g. `300` for UTC+5). Default `0` (UTC). Expands dates into local midnights |
| `limit` | no | Page size (default 20, max 100) |
| `cursor` | no | Opaque cursor from previous page (older matches) |

\* Provide **`q` and/or** a date filter (`date`, or `date_from` / `date_to`).

**Examples**

```http
GET /api/v1/chat/conversations/{id}/messages/search?q=hello&limit=20
GET /api/v1/chat/conversations/{id}/messages/search?date=2026-12-15&tz_offset_minutes=300
GET /api/v1/chat/conversations/{id}/messages/search?q=hello&date=2026-12-15&tz_offset_minutes=300
GET /api/v1/chat/conversations/{id}/messages/search?date_from=2026-12-01&date_to=2026-12-15
```

**Response — 200**

```json
{
  "items": [
    {
      "message_id": "...",
      "conversation_id": "...",
      "sender_id": "...",
      "sender": {
        "user_id": "...",
        "username": "bob",
        "display_name": "Bob",
        "profile_image": null
      },
      "message_type": "text",
      "content": "hello there",
      "status": "read",
      "deleted": false,
      "edited": false,
      "forwarded": false,
      "forwarded_many_times": false,
      "created_at": "...",
      "cursor": "opaque..."
    }
  ],
  "limit": 20,
  "next_cursor": "opaque...",
  "has_more": true,
  "query": "hello",
  "date": "2026-12-15",
  "date_from": null,
  "date_to": null
}
```

| Response key | Meaning |
|--------------|---------|
| `items` | Newest matches first |
| `query` | Echo of `q` (empty string if date-only) |
| `date` | Echo when single-day search used |
| `date_from` / `date_to` | Echo when range used |
| `next_cursor` / `has_more` | Page to older hits |

**Search rules**

| Mode | What matches |
|------|----------------|
| `q` only | **Text** messages; case-insensitive substring |
| `date` / range only | All visible types that day/range (text, media, contact, …) |
| `q` + date | Text matches **inside** that day/range |
| Hidden | Viewer delete-for-me rows omitted |
| Tombstones | Delete-for-everyone omitted from search |

### 8.2 Jump around a hit (date-jump / open that day)

| | |
|--|--|
| **Method / path** | `GET /api/v1/chat/conversations/{conversation_id}/messages/around/{message_id}` |
| **Auth** | Bearer |

**Query params**

| Name | Default | Description |
|------|---------|-------------|
| `before` | 40 | How many **older** messages |
| `after` | 20 | How many **newer** messages |

(Max per side: 100.)

**Response — 200**

```json
{
  "items": [ /* chronological HistoryMessageItem[] including the target */ ],
  "target_message_id": "...",
  "before": 40,
  "after": 20,
  "has_more_before": true,
  "has_more_after": false,
  "before_cursor": "...",
  "after_cursor": "...",
  "can_message": true,
  "online": false,
  "last_seen_at": null
}
```

| Key | Client use |
|-----|------------|
| `items` | Render the thread window |
| `target_message_id` | Highlight / scroll to this message |
| `before_cursor` / `after_cursor` | Load more with history API |
| `has_more_before` / `has_more_after` | Show “load older/newer” |

### 8.3 Recommended UX flow (WhatsApp-style date jump)

1. User picks a calendar day →  
   `GET .../messages/search?date=YYYY-MM-DD&tz_offset_minutes=...&limit=100`  
2. Take a hit for that day (e.g. oldest on the page for “start of day” feel)  
3. `GET .../messages/around/{message_id}`  
4. Highlight `target_message_id`  
5. Load more with history:

```http
GET /api/v1/chat/conversations/{conversation_id}/messages?limit=50&cursor=...&direction=before
GET /api/v1/chat/conversations/{conversation_id}/messages?limit=50&cursor=...&direction=after
```

Old dates (even years ago) work the same: indexed day filter + around window — no full history scan required.

---

## Quick endpoint index (this document only)

| Feature | Method | Path |
|---------|--------|------|
| Login (single session) | `POST` | `/api/v1/auth/login/verify` |
| Refresh (same session) | `POST` | `/api/v1/auth/refresh` |
| Set / clear alias | `PUT` | `/api/v1/friends/nicknames/{user_id}` |
| Clear alias | `DELETE` | `/api/v1/friends/nicknames/{user_id}` |
| Friendship status (includes nickname) | `GET` | `/api/v1/friends/status/{user_id}` |
| Contact info (includes nickname) | `GET` | `/api/v1/chat/conversations/{id}/contact` |
| Delete for everyone | `POST` | `/api/v1/chat/conversations/{id}/messages/delete` |
| Pin message | `POST` | `/api/v1/chat/conversations/{id}/messages/{message_id}/pin` |
| Unpin message | `DELETE` | `/api/v1/chat/conversations/{id}/messages/{message_id}/pin` |
| List pins | `GET` | `/api/v1/chat/conversations/{id}/pins` |
| Message history (includes `pinned_messages`) | `GET` | `/api/v1/chat/conversations/{id}/messages` |
| Media gallery | `GET` | `/api/v1/chat/conversations/{id}/media` |
| Upload media | `POST` | `/api/v1/media/upload` |
| Send media | `POST` | `/api/v1/chat/conversations/{id}/messages/media` |
| Get media file | `GET` | `/api/v1/media/{media_id}` |
| Forward messages | `POST` | `/api/v1/chat/messages/forward` |
| Share contact | `POST` | `/api/v1/chat/messages/share-contact` |
| Send contact in chat | `POST` | `/api/v1/chat/conversations/{id}/messages/contact` |
| Search / date search | `GET` | `/api/v1/chat/conversations/{id}/messages/search` |
| Jump around message | `GET` | `/api/v1/chat/conversations/{id}/messages/around/{message_id}` |
| WebSocket | `GET` | `/api/v1/chat/ws` |

---

## Realtime events used by these features

| Event | Feature | Audience |
|-------|---------|----------|
| `session.replaced` | Single session | Older devices |
| `contact.nickname_updated` | Alias | Owner only |
| `message.deleted` (`for_everyone: true`) | Delete for everyone | All participants |
| `message.pinned` | Pins | All participants |
| `message.unpinned` | Pins / expiry / DFE | All participants |
| `message.sent` | Forward / share contact / media send | Sender |
| `message.new` | Forward / share contact / media send | Recipients |
