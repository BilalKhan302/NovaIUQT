# Conversations & Messages API Guide

A plain-language guide for **inbox (conversations)** and **chat messages** only.  
Written so Flutter (or any mobile) developers can wire the full flow without guessing.

**Base URL:** `https://iuqt.novainpk.com` (local: `http://localhost:8080`)  
**Auth on every call below:** `Authorization: Bearer <access_token>`  
**Errors:** `{ "error": "human readable message" }`

---

## Table of contents

1. [Big picture (how chat works)](#1-big-picture-how-chat-works)
2. [Conversations (inbox) API](#2-conversations-inbox-api)
3. [Messages history API](#3-messages-history-api)
4. [How `limit` works](#4-how-limit-works)
5. [How `cursor` works (bookmark)](#5-how-cursor-works-bookmark)
6. [Directions explained (`latest` / `before` / `after`)](#6-directions-explained-latest--before--after)
7. [Case study: 50+ unseen messages](#7-case-study-50-unseen-messages)
8. [Sending messages](#8-sending-messages)
9. [Mark as read + unread counts](#9-mark-as-read--unread-counts)
10. [Live updates (WebSocket)](#10-live-updates-websocket)
11. [Flutter step-by-step flow](#11-flutter-step-by-step-flow)
12. [Quick endpoint cheat sheet](#12-quick-endpoint-cheat-sheet)

---

## 1. Big picture (how chat works)

Think of two layers:

| Layer | What it is | Main API |
|-------|------------|----------|
| **Inbox** | List of chats (friend / group rows) | `GET /api/v1/chat/conversations` |
| **Thread** | Messages inside one chat | `GET /api/v1/chat/conversations/{id}/messages` |

**Important ideas**

- The inbox does **not** return all messages — only a preview (`last_message`) + `unread_count`.
- Opening a chat loads a **page** of messages (not the whole history at once).
- While the app is online, new messages also arrive on the **WebSocket**.
- If the app was offline, you **catch up** with HTTP using `direction=after` + a saved `cursor`.

```
┌─────────────┐     open chat      ┌──────────────────┐
│   Inbox     │ ─────────────────► │  Message thread  │
│ unread: 73  │                    │  (pages of 50)   │
└─────────────┘                    └──────────────────┘
        ▲                                    ▲
        │ message.new / refresh              │ message.new
        └──────────── WebSocket ─────────────┘
```

---

## 2. Conversations (inbox) API

### 2.1 List inbox

| | |
|--|--|
| **Method / path** | `GET /api/v1/chat/conversations` |
| **Auth** | Bearer |

**Query params**

| Param | Default | Max | Meaning |
|-------|---------|-----|---------|
| `limit` | `20` | `100` | How many chats per page |
| `offset` | `0` | — | Skip this many chats (page 2 = `offset=20` if limit=20) |

**Example**

```http
GET /api/v1/chat/conversations?limit=20&offset=0
```

**Response — 200**

```json
{
  "items": [
    {
      "conversation_id": "674a...",
      "type": "private",
      "participant": {
        "user_id": "...",
        "username": "bob",
        "display_name": "Bob",
        "nickname": "Boss",
        "profile_image": null,
        "online": true,
        "last_seen_at": null
      },
      "last_message": {
        "message_id": "...",
        "content": "see you tomorrow",
        "message_type": "text",
        "sender_id": "...",
        "status": "delivered",
        "deleted": false,
        "forwarded": false,
        "created_at": "..."
      },
      "unread_count": 73,
      "can_message": true,
      "archived": false,
      "pinned": false
    }
  ],
  "limit": 20,
  "offset": 0,
  "total": 42
}
```

**Keys that matter for Flutter**

| Key | Use it for |
|-----|------------|
| `conversation_id` | Open the chat screen |
| `unread_count` | Badge on the row (e.g. `73`) |
| `last_message` | Preview text under the name |
| `participant` / `name` | Title (private vs group) |
| `pinned` | Sort pinned chats to the top in UI |
| `total` | Know if more pages exist (`offset + limit < total`) |

**Archived inbox**

```http
GET /api/v1/chat/conversations/archived?limit=20&offset=0
```

Same response shape; only archived chats.

### 2.2 Create or open a private chat with a friend

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/conversations` |
| **Auth** | Bearer |

**Request**

```json
{
  "receiver_id": "<friend user id>"
}
```

**Response — 200** (already existed) or **201** (just created)

```json
{
  "id": "674a...",
  "type": "private",
  "participants": ["you...", "friend..."],
  "created_at": "...",
  "updated_at": "...",
  "last_message_at": "...",
  "created": false,
  "can_message": true
}
```

Use `id` as `conversation_id` when loading messages.

### 2.3 Pin / archive a chat (inbox only)

| Action | Method / path |
|--------|----------------|
| Archive | `POST /api/v1/chat/conversations/{id}/archive` |
| Unarchive | `DELETE /api/v1/chat/conversations/{id}/archive` |
| Pin chat | `POST /api/v1/chat/conversations/{id}/pin` |
| Unpin chat | `DELETE /api/v1/chat/conversations/{id}/pin` |

These change **your** inbox view only (not the other person’s).

---

## 3. Messages history API

This is the main “load chat” endpoint.

| | |
|--|--|
| **Method / path** | `GET /api/v1/chat/conversations/{conversation_id}/messages` |
| **Auth** | Bearer |

**Query params**

| Param | Required | Default | Meaning |
|-------|----------|---------|---------|
| `limit` | no | `20` | Page size (max **100**) |
| `cursor` | no | empty | Bookmark from a previous message |
| `direction` | no | `after` | `latest` · `before` · `after` |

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
      "content": "hello",
      "media_id": null,
      "url": null,
      "duration_seconds": null,
      "reply_to_message_id": null,
      "reply_to": null,
      "shared_contact": null,
      "status": "read",
      "deleted": false,
      "edited": false,
      "forwarded": false,
      "forwarded_many_times": false,
      "created_at": "...",
      "cursor": "opaque-bookmark-for-this-message"
    }
  ],
  "limit": 50,
  "next_cursor": "opaque...",
  "has_more": true,
  "direction": "before",
  "can_message": true,
  "online": false,
  "last_seen_at": "...",
  "pinned_messages": []
}
```

| Response key | Meaning |
|--------------|---------|
| `items` | The message page (order depends on direction — see §6) |
| `limit` | Page size used |
| `has_more` | `true` → call again with the right cursor to get the next page |
| `next_cursor` | Cursor for the **next page** in the same direction |
| `direction` | Echo of the direction used (`before` or `after`) |
| `can_message` | Whether you may send |
| `online` / `last_seen_at` | Peer presence (private chats) |
| `pinned_messages` | Shared message pins for this chat |
| Each `items[].cursor` | Bookmark for **that** message (save the newest for sync) |

---

## 4. How `limit` works

`limit` = **how many items in one response**. The server never returns “all remaining messages” in one go.

### Conversations (inbox)

| You send | Server does |
|----------|-------------|
| No `limit` | Uses **20** |
| `limit=50` | Returns up to 50 chats |
| `limit=500` | Caps at **100** |
| `limit=0` or negative | `400` invalid |

Page with **offset**:

```
Page 1: ?limit=20&offset=0
Page 2: ?limit=20&offset=20
Page 3: ?limit=20&offset=40
```

### Messages (thread)

| You send | Server does |
|----------|-------------|
| No `limit` | Uses **20** |
| `limit=50` | Returns up to 50 messages |
| `limit=100` | Max page size |
| `limit=999` | Caps at **100** |

**Flutter tip:** for chat screens, prefer `limit=50` or `limit=100` so users see more unread at once. Inbox can stay at `limit=20`.

`unread_count: 73` on the inbox does **not** mean the history API returns 73 messages automatically. You still load in pages of `limit`.

---

## 5. How `cursor` works (bookmark)

A `cursor` is an **opaque string** (do not parse it). It means:

> “Start from this message’s place in the timeline.”

Every history item has its own `cursor`. The page also has `next_cursor` when `has_more` is true.

**Mental model**

```
Older messages ←——————— timeline ———————→ Newer messages

   ...  M1   M2   M3   M4   M5   M6   M7   (newest)
              ▲
           cursor of M3
```

- `direction=before` + cursor of M3 → load messages **older than** M3  
- `direction=after` + cursor of M3 → load messages **newer than / after** M3 (catch-up)

**Flutter should store per conversation**

```dart
// Example local fields
String? newestCursor; // last (newest) message cursor you have
String? oldestCursor; // first (oldest) message cursor currently on screen
```

---

## 6. Directions explained (`latest` / `before` / `after`)

| `direction` | When to use | Cursor |
|-------------|-------------|--------|
| **`latest`** | First open of a chat screen | Leave empty |
| **`before`** | User scrolls **up** (load older) | Pass the **oldest** message’s `cursor` on screen |
| **`after`** | Reconnect / offline catch-up (missed while away) | Pass the **newest** message’s `cursor` you already have |

### `latest` — open the chat

```http
GET /api/v1/chat/conversations/{id}/messages?limit=50&direction=latest
```

- Returns the **newest** page (up to 50 messages).
- If the chat has 500 messages, you still get only the last 50.
- Server treats `latest` like `before` with an empty cursor.

### `before` — scroll up for older

```http
GET /api/v1/chat/conversations/{id}/messages?limit=50&direction=before&cursor=<oldest_on_screen>
```

- Prepend older messages above the list.
- Stop when `has_more` is `false`.

### `after` — catch up missed messages

```http
GET /api/v1/chat/conversations/{id}/messages?limit=50&direction=after&cursor=<newest_you_already_have>
```

- Append messages that arrived while you were offline.
- Loop while `has_more` is `true`, advancing the cursor each time.

> Empty `cursor` + `direction=after` means “from the beginning of history” (legacy sync). Flutter apps almost always pass a real cursor after the first load.

---

## 7. Case study: 50+ unseen messages

**Scene:** Inbox shows `unread_count: 73`. User opens that chat.

### What the badge means

`unread_count` is how many messages the server thinks you have **not marked read**.  
It is **not** a separate “missed messages” API.

### What one history call returns

Even with 73 unread, one call with `limit=50` returns **at most 50** messages (the newest 50 if you used `latest`).

So:

| Unread | First `latest` load (`limit=50`) | Still not on screen yet |
|--------|----------------------------------|-------------------------|
| 73 | Newest 50 messages | ~23 older unread (need scroll / more pages) |
| 30 | All 30 fit in one page (if they are the newest) | None |
| 120 | Newest 50 | 70 older — need more `before` pages |

### Recommended UX for “lots of unread”

**Option A — WhatsApp-like (simplest)**

1. Open with `direction=latest&limit=50` (or 100).  
2. Show the newest messages at the bottom.  
3. User scrolls up → keep calling `direction=before` until done.  
4. Mark visible received messages as read (§9).

**Option B — Jump near first unread (advanced)**

1. Still start with `latest` so the UI is fast.  
2. Optionally keep paging `before` until you’ve covered `unread_count`, or jump via search/`around` if you have a target message id.  
3. For most apps, Option A is enough.

### Fresh messages while the chat is open

If the user stays in the chat and someone sends more:

1. Prefer **WebSocket** `message.new` → append to the list immediately.  
2. Update your saved `newestCursor` from that event’s `cursor` field.  
3. If the socket was down, on reconnect run `direction=after` with your saved newest cursor (loop until `has_more=false`).

### Fresh messages while the app was closed (50+ arrived)

```
Saved newestCursor from last session
        │
        ▼
GET .../messages?direction=after&cursor=<saved>&limit=100
        │
        ▼
has_more == true? ──yes──► use next_cursor / last item cursor, call again
        │
       no
        ▼
Done — local DB/UI is caught up
```

You may need **2 pages** if 150 messages arrived while offline (`limit=100` → first 100, then next 50).

---

## 8. Sending messages

### 8.1 Send text (HTTP)

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/conversations/{conversation_id}/messages` |

**Request**

```json
{
  "content": "Hello!",
  "reply_to_message_id": ""
}
```

| Key | Rules |
|-----|--------|
| `content` | Required, non-empty |
| `reply_to_message_id` | Optional — quote another message in the same chat |

**Response — 201** — full message object (`id`, `conversation_id`, `content`, `status: "sent"`, …).

You can also send over WebSocket (`message.send`) for live UX; HTTP is fine and simpler for Flutter first version.

### 8.2 Send media

1. `POST /api/v1/media/upload` (multipart `file`) → get `media_id`  
2. `POST /api/v1/chat/conversations/{id}/messages/media`

```json
{
  "media_id": "...",
  "type": "image",
  "duration_seconds": null,
  "reply_to_message_id": ""
}
```

`type`: `image` · `video` · `audio` · `document`  
`duration_seconds`: only for `audio` (optional).

---

## 9. Mark as read + unread counts

### 9.1 Mark messages read

| | |
|--|--|
| **Method / path** | `POST /api/v1/chat/conversations/{conversation_id}/read` |

**Request**

```json
{
  "message_ids": ["id1", "id2", "id3"]
}
```

**Response — 200**

```json
{
  "conversation_id": "...",
  "message_ids": ["id1", "id2", "id3"],
  "read_at": "...",
  "unread_count": 0
}
```

| Key | Meaning |
|-----|---------|
| `unread_count` | Remaining unread in **this** conversation after the mark |

**Flutter tip:** when the chat is open and visible, mark the received messages currently on screen (or all loaded unread ids). Then set the inbox badge from this `unread_count`.

### 9.2 Total unread (app badge)

```http
GET /api/v1/chat/unread-count
```

```json
{
  "total_unread": 120
}
```

Use for the app icon / bottom-nav badge.

### 9.3 Inbox unread

Each inbox row already has `unread_count`. Refresh inbox after reconnect, or patch from:

- `message.new` → often includes `unread_count` for that conversation  
- `message.read` → update when **you** read (or when peer reads your messages for ticks)

---

## 10. Live updates (WebSocket)

| | |
|--|--|
| **Connect** | `GET /api/v1/chat/ws` with Bearer token |

Envelope:

```json
{ "type": "<event>", "data": { } }
```

### Events that matter for conversations & messages

| Event | Who | What Flutter should do |
|-------|-----|------------------------|
| `connection.ready` | You | Soft-refresh inbox; optionally catch up open chat with `direction=after` |
| `message.new` | Recipient | Append message if that chat is open; bump inbox `last_message` + `unread_count`; save `data.cursor` |
| `message.sent` | Sender | Confirm / replace optimistic local message |
| `message.delivered` | Sender | Update ticks |
| `message.read` | Senders + your devices | Update ticks / your `unread_count` |
| `presence.update` | Friends | Update online / last seen |

**`message.new` includes (among other fields):**

| Key | Why |
|-----|-----|
| Full message fields | Render the bubble |
| `unread_count` | Update that chat’s badge |
| `cursor` | Advance your sync watermark for catch-up |

While the socket is healthy, you usually **do not** need to poll history for new messages. Use history `after` when reconnecting or if you suspect a gap.

---

## 11. Flutter step-by-step flow

### A) App start / login

1. Store `access_token` (and refresh token).  
2. Connect WebSocket.  
3. Load inbox:

```http
GET /api/v1/chat/conversations?limit=20&offset=0
```

4. Show rows with names + last message + unread badges.  
5. Optionally: `GET /api/v1/chat/unread-count` for total badge.

### B) User taps a chat (`unread_count` may be 73)

1. Navigate to chat screen with `conversation_id`.  
2. Load newest page:

```http
GET /api/v1/chat/conversations/{id}/messages?limit=50&direction=latest
```

3. Put `items` in a list (chat UI: oldest at top, newest at bottom — reverse if API order needs it for your widget).  
4. Save:

```dart
newestCursor = items.last.cursor; // newest message
oldestCursor = items.first.cursor; // oldest in this page
```

5. Mark visible received messages as read:

```http
POST /api/v1/chat/conversations/{id}/read
{ "message_ids": ["...", "..."] }
```

6. Set local inbox badge for this chat from response `unread_count`.

### C) User scrolls up (load older)

When near the top and `hasMoreOlder == true`:

```http
GET .../messages?limit=50&direction=before&cursor={oldestCursor}
```

- Prepend `items`  
- Update `oldestCursor`  
- Set `hasMoreOlder = response.has_more`

Repeat as user keeps scrolling. This is how they eventually see unread messages that were **older than** the first page of 50.

### D) New message arrives while chat is open

On `message.new` with same `conversation_id`:

1. Append bubble.  
2. `newestCursor = data.cursor`.  
3. If screen is visible, mark that message read.  
4. Else bump local unread.

### E) App was offline / socket reconnected (missed many messages)

For **each** conversation you care about (at least the open one + maybe all with unread):

```http
GET .../messages?limit=100&direction=after&cursor={newestCursor}
```

Loop:

```
while (has_more) {
  append items;
  newestCursor = last item cursor (or next_cursor per your client rules);
  fetch again with direction=after;
}
```

Then refresh inbox once:

```http
GET /api/v1/chat/conversations?limit=20&offset=0
```

### F) Open chat with a friend from Friends screen

```http
POST /api/v1/chat/conversations
{ "receiver_id": "<friend id>" }
```

Then go to step B with returned `id`.

### G) Pseudocode summary

```dart
Future<void> openChat(String conversationId) async {
  final page = await api.getMessages(
    conversationId,
    limit: 50,
    direction: 'latest',
  );
  messages = page.items;
  oldestCursor = messages.first.cursor;
  newestCursor = messages.last.cursor;
  hasMoreOlder = page.hasMore;
  await markVisibleAsRead();
}

Future<void> loadOlder() async {
  if (!hasMoreOlder) return;
  final page = await api.getMessages(
    conversationId,
    limit: 50,
    direction: 'before',
    cursor: oldestCursor,
  );
  messages.insertAll(0, page.items);
  oldestCursor = messages.first.cursor;
  hasMoreOlder = page.hasMore;
}

Future<void> catchUpAfterReconnect() async {
  var cursor = newestCursor;
  if (cursor == null) return;
  while (true) {
    final page = await api.getMessages(
      conversationId,
      limit: 100,
      direction: 'after',
      cursor: cursor,
    );
    if (page.items.isEmpty) break;
    messages.addAll(page.items);
    cursor = page.items.last.cursor;
    newestCursor = cursor;
    if (!page.hasMore) break;
  }
}
```

---

## 12. Quick endpoint cheat sheet

| Goal | Method | Path |
|------|--------|------|
| List inbox | `GET` | `/api/v1/chat/conversations?limit=&offset=` |
| List archived | `GET` | `/api/v1/chat/conversations/archived` |
| Create/open private chat | `POST` | `/api/v1/chat/conversations` |
| Archive / unarchive | `POST` / `DELETE` | `/api/v1/chat/conversations/{id}/archive` |
| Pin / unpin chat | `POST` / `DELETE` | `/api/v1/chat/conversations/{id}/pin` |
| Load messages | `GET` | `/api/v1/chat/conversations/{id}/messages?limit=&cursor=&direction=` |
| Send text | `POST` | `/api/v1/chat/conversations/{id}/messages` |
| Send media | `POST` | `/api/v1/chat/conversations/{id}/messages/media` |
| Mark read | `POST` | `/api/v1/chat/conversations/{id}/read` |
| Total unread | `GET` | `/api/v1/chat/unread-count` |
| WebSocket | `GET` | `/api/v1/chat/ws` |

---

## One-page memory card

| Situation | Call |
|-----------|------|
| Show chat list | `GET /conversations?limit=20&offset=0` |
| Open a chat | `GET .../messages?limit=50&direction=latest` |
| Scroll up | `GET .../messages?limit=50&direction=before&cursor=<oldest>` |
| Missed while offline | `GET .../messages?limit=100&direction=after&cursor=<newest>` (loop) |
| New message live | WebSocket `message.new` |
| Clear badge | `POST .../read` with visible `message_ids` |

**There is no separate “missed messages” endpoint.**  
Missed / unseen history = **messages API** with `direction=after` + saved `cursor`, plus inbox `unread_count` for badges.
