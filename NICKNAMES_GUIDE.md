# Nicknames Guide (Private Chat + Group Chat)

Complete guide to how nicknames work in IUQT.  
**Auth on every HTTP call:** `Authorization: Bearer <access_token>`  
**Errors:** `{ "error": "human readable message" }`

There are **two different nickname systems**. Do not mix them up.

| | Private contact nickname (alias) | Group nickname |
|--|----------------------------------|----------------|
| What it is | **Your** private label for another person | **Your** display name **inside one group** |
| Who sees it | **Only you** | **Everyone** in that group |
| Who you nickname | Another user (not yourself) | **Yourself** only (in that group) |
| Scope | Global for that person (all private chats / friends UI) | One group conversation only |
| Storage | `contact_nicknames` collection | `members[].nickname` on the group |
| Max length | **50** characters | **50** characters |
| Set API | `PUT /api/v1/friends/nicknames/{user_id}` | `PUT /api/v1/chat/groups/{conversation_id}/nickname` |
| Clear API | `DELETE` same path, or `PUT` with `""` | Same `PUT` with `""` |
| Live event | `contact.nickname_updated` (owner only) | `group.updated` (all participants) |

---

## Table of contents

1. [Mental model](#1-mental-model)
2. [Private contact nickname (alias)](#2-private-contact-nickname-alias)
3. [Where private nicknames appear](#3-where-private-nicknames-appear)
4. [Group nickname](#4-group-nickname)
5. [Where group nicknames appear](#5-where-group-nicknames-appear)
6. [Private vs group side-by-side](#6-private-vs-group-side-by-side)
7. [Realtime events](#7-realtime-events)
8. [Client display rules](#8-client-display-rules)
9. [Full flows](#9-full-flows)
10. [Endpoint index](#10-endpoint-index)

---

## 1. Mental model

### Private chat alias

```
You nickname Bob as "Boss"
        │
        ▼
Only YOUR devices see "Boss"
Bob still sees his real display name / username
Bob never learns you call him "Boss"
```

### Group nickname

```
You join Group “Weekend”
You set your group nickname to "Ada 🎸"
        │
        ▼
Every member of that group sees you as "Ada 🎸"
in member list, message bubbles, inbox last-message sender
Your private-chat friends still see your normal profile name
(unless they also set a private alias for you)
```

---

## 2. Private contact nickname (alias)

### Rules

| Rule | Detail |
|------|--------|
| Visibility | Owner only — never sent to the nicknamed user or anyone else |
| Target | Another user’s `user_id` (must exist) |
| Self | **Cannot** nickname yourself → `400` |
| Friendship | API does **not** require you to be friends (target must exist) |
| Empty string | Clears the nickname (same as DELETE) |
| Trim | Leading/trailing spaces removed |
| Max length | **50** Unicode characters after trim |
| Blank-only | Whitespace-only → treated as clear |

### 2.1 Set or change

| | |
|--|--|
| **Method / path** | `PUT /api/v1/friends/nicknames/{user_id}` |
| **Auth** | Bearer |
| `{user_id}` | Target person (not you) |

**Request body**

```json
{
  "nickname": "Boss"
}
```

| Key | Type | Required | Notes |
|-----|------|----------|--------|
| `nickname` | string | yes | Non-empty → set/update. `""` → clear |

**Response — 200 (set)**

```json
{
  "user_id": "674b00000000000000000001",
  "nickname": "Boss"
}
```

**Response — 200 (cleared via empty string)**

```json
{
  "user_id": "674b00000000000000000001",
  "nickname": null
}
```

| Response key | Meaning |
|--------------|---------|
| `user_id` | Person you nicknamed |
| `nickname` | New alias, or `null` if cleared |

**Errors**

| Status | When |
|--------|------|
| `400` | Invalid JSON, nickname yourself, invalid `user_id`, nickname > 50 chars |
| `401` | Missing / bad token |
| `404` | Target user not found |

**Side effects**

1. Upserts or deletes row in `contact_nicknames` (`owner_id` + `target_user_id`)  
2. Emits WebSocket `contact.nickname_updated` to **you only** (all your devices)

### 2.2 Clear (DELETE)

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

Also emits `contact.nickname_updated` with `"nickname": null`.

---

## 3. Where private nicknames appear

Private nicknames show up on **read** APIs personalized for the authenticated viewer.

### 3.1 Friends list

```http
GET /api/v1/friends?limit=20&offset=0
```

```json
{
  "items": [
    {
      "id": "...",
      "username": "bob",
      "display_name": "Bob",
      "nickname": "Boss",
      "profile_image": null,
      "friends_since": "..."
    }
  ],
  "limit": 20,
  "offset": 0,
  "total": 10
}
```

| Key | Meaning |
|-----|---------|
| `nickname` | Your alias (omitted / absent when not set) |
| `display_name` | Their real public name (unchanged) |

**UI:** prefer `nickname` for the title when present; keep `@username` as subtitle.

### 3.2 Friendship status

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

| Key | Meaning |
|-----|---------|
| `nickname` | Your alias for them (omitted if none) |
| `status` | `none` · `friends` · `request_sent` · `request_received` · `blocked` · `blocked_by` |

### 3.3 Private chat contact info

```http
GET /api/v1/chat/conversations/{conversation_id}/contact
```

Private conversations only (`400` for groups).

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
  "relationship": {
    "status": "friends",
    "request_id": null,
    "can_message": true,
    "can_unfriend": true,
    "can_block": true,
    "can_unblock": false
  },
  "conversation": {
    "pinned": false,
    "archived": false,
    "created_at": "...",
    "updated_at": "...",
    "last_message_at": "..."
  }
}
```

| Path | Meaning |
|------|---------|
| `user.nickname` | **Your** private alias |
| `user.display_name` | Their real name |
| `user.username` | Their username |

### 3.4 Inbox (conversation list)

```http
GET /api/v1/chat/conversations?limit=20&offset=0
```

For **private** rows, `participant` may include your alias:

```json
{
  "conversation_id": "...",
  "type": "private",
  "participant": {
    "user_id": "...",
    "username": "bob",
    "display_name": "Bob",
    "nickname": "Boss",
    "profile_image": null,
    "online": false,
    "last_seen_at": "..."
  },
  "last_message": { "...": "..." },
  "unread_count": 2,
  "can_message": true,
  "archived": false,
  "pinned": false
}
```

| Key | Meaning |
|-----|---------|
| `participant.nickname` | Your alias for the peer (omit when unset) |
| `participant.display_name` | Real name |

**Inbox title rule:** `nickname || display_name || username`.

### 3.5 Private message history (bubbles)

```http
GET /api/v1/chat/conversations/{id}/messages?limit=50&direction=latest
```

For private chats, the server **rewrites** each other-person’s `sender.display_name` to your nickname when you have one.

```json
{
  "message_id": "...",
  "sender_id": "...",
  "sender": {
    "user_id": "...",
    "username": "bob",
    "display_name": "Boss",
    "profile_image": null
  },
  "content": "hi"
}
```

| Important | Detail |
|-----------|--------|
| No `sender.nickname` field | `MessageSender` only has `user_id`, `username`, `display_name`, `profile_image` |
| Effect | `display_name` **becomes** the alias for **other** senders |
| Yourself | Your own bubbles keep your real profile `display_name` |
| Live `message.new` | Private alias is **not** re-applied on the live send payload the same way as history — clients should keep local nickname maps and/or rely on history + `contact.nickname_updated` |

---

## 4. Group nickname

### Rules

| Rule | Detail |
|------|--------|
| Visibility | **All** active (and listed) group participants see it |
| Who sets | Only **you** can set **your own** nickname in that group |
| Cannot | Set someone else’s group nickname |
| Scope | That `conversation_id` only — other groups unaffected |
| Membership | Must be an **active** member (`403` if left / removed) |
| Empty string | Clears your group nickname |
| Trim / max | Same as private: trim, max **50** chars |
| Conversation type | Must be a group (`404` if not found / not a group) |

### 4.1 Set / clear my group nickname

| | |
|--|--|
| **Method / path** | `PUT /api/v1/chat/groups/{conversation_id}/nickname` |
| **Auth** | Bearer |

**Request body**

```json
{
  "nickname": "Ada 🎸"
}
```

| Key | Type | Notes |
|-----|------|--------|
| `nickname` | string | Non-empty → set. `""` → clear |

**Response — 200** — full personalized `GroupResponse` for the caller:

```json
{
  "id": "...",
  "type": "group",
  "name": "Weekend",
  "description": "...",
  "image_media_id": null,
  "image_url": null,
  "created_by": "...",
  "members": [
    {
      "user_id": "...",
      "role": "admin",
      "joined_at": "...",
      "username": "ada",
      "display_name": "Ada 🎸",
      "nickname": "Ada 🎸",
      "profile_image": null,
      "online": true,
      "last_seen_at": null
    },
    {
      "user_id": "...",
      "role": "member",
      "joined_at": "...",
      "username": "bob",
      "display_name": "Bob",
      "profile_image": null,
      "online": false,
      "last_seen_at": "..."
    }
  ],
  "participants": ["...", "..."],
  "my_role": "admin",
  "can_message": true,
  "active": true,
  "created_at": "...",
  "updated_at": "...",
  "last_message_at": "..."
}
```

**Member keys related to nickname**

| Key | Meaning |
|-----|---------|
| `members[].nickname` | Group nickname if set (omitted when empty) |
| `members[].display_name` | **Prefer group nickname when set**; otherwise real profile display name |
| `members[].username` | Real username |
| `my_role` | Your role in this group (`admin` / `member`) |
| `can_message` | Whether you can still send |

**Errors**

| Status | When |
|--------|------|
| `400` | Invalid JSON, nickname > 50 chars |
| `401` | Unauthorized |
| `403` | Not an active member |
| `404` | Conversation missing / not a group |

**Side effects**

1. Writes `members.$.nickname` (or `$unset` when cleared)  
2. Broadcasts WebSocket `group.updated` to **all** `participants` (each gets personalized `my_role` / `can_message`)

There is **no** separate DELETE for group nickname — clear with:

```json
{ "nickname": "" }
```

### 4.2 Read group (includes nicknames)

```http
GET /api/v1/chat/groups/{conversation_id}
```

Same `GroupResponse` shape as above (without needing to set anything).

---

## 5. Where group nicknames appear

### 5.1 Group detail / member list

`GET /api/v1/chat/groups/{id}` and any group mutation response that returns `GroupResponse` — each member has `nickname` + `display_name` (display prefers nickname).

### 5.2 Group message history

```http
GET /api/v1/chat/conversations/{id}/messages?...
```

For **group** chats, server rewrites `sender.display_name` to that member’s **group** nickname when set:

```json
{
  "sender": {
    "user_id": "...",
    "username": "ada",
    "display_name": "Ada 🎸",
    "profile_image": null
  }
}
```

Same pattern as private history: no separate `sender.nickname` on the message object — the nickname is applied into `display_name`.

### 5.3 Live group messages (`message.sent` / `message.new`)

When a message is built for a group, the server also applies the sender’s group nickname onto `sender.display_name` before fan-out.

### 5.4 Inbox last message (group rows)

For group inbox items, `last_message.sender.display_name` is rewritten to the group nickname when that sender has one in the group.

Group inbox **title** is still the **group name** (`name`), not a person nickname.

---

## 6. Private vs group side-by-side

| Question | Private alias | Group nickname |
|----------|---------------|----------------|
| Who can set it? | You, for another user | You, for yourself in that group |
| Who sees it? | Only you | All group members |
| Does Bob see it? | No | Yes (if it’s your group nick) |
| Affects other groups? | N/A (not group-scoped) | No — only that group |
| Affects private 1:1 title? | Yes (for you) | No |
| Stored where? | `contact_nicknames` | `conversation.members[].nickname` |
| Clear how? | `DELETE` or `PUT ""` | `PUT ""` only |
| Realtime event | `contact.nickname_updated` | `group.updated` |
| Event audience | Owner only | All participants |
| Field on friends/contact APIs | Explicit `nickname` | N/A |
| Field on messages | Folded into `sender.display_name` | Folded into `sender.display_name` |
| Field on group members | N/A | Explicit `nickname` + preferred `display_name` |

**Do they stack?**

- In a **group**, message bubbles use the **group** nickname (not your private alias for that person).  
- In a **private** chat, bubbles/inbox use your **private** alias.  
- Your private alias for Bob does **not** rename Bob inside groups for you (group nicknames are member-chosen and shared).

---

## 7. Realtime events

WebSocket: `GET /api/v1/chat/ws`  
Envelope: `{ "type": "...", "data": { } }`

### 7.1 Private — `contact.nickname_updated`

**Audience:** nickname **owner only** (your other devices).  
**Never** sent to the target user.

```json
{
  "type": "contact.nickname_updated",
  "data": {
    "user_id": "674b00000000000000000001",
    "nickname": "Boss"
  }
}
```

Cleared:

```json
{
  "type": "contact.nickname_updated",
  "data": {
    "user_id": "674b00000000000000000001",
    "nickname": null
  }
}
```

| Data key | Meaning |
|----------|---------|
| `user_id` | Person the alias refers to |
| `nickname` | New alias string, or `null` if cleared |

**Client should patch without refetch**

| Screen | Action |
|--------|--------|
| Inbox | Update that private row title / `participant.nickname` |
| Open private chat header | Update title |
| Friends list | Update that friend’s `nickname` |
| Contact info panel | Update `user.nickname` |
| Message list (optional) | Prefer showing alias for that `user_id` |

### 7.2 Group — `group.updated`

Emitted after set/clear group nickname (and other group meta changes).

**Audience:** all `participants` (personalized per viewer).

```json
{
  "type": "group.updated",
  "data": {
    "id": "...",
    "type": "group",
    "name": "Weekend",
    "members": [
      {
        "user_id": "...",
        "role": "admin",
        "nickname": "Ada 🎸",
        "display_name": "Ada 🎸",
        "username": "ada",
        "profile_image": null,
        "online": true
      }
    ],
    "participants": ["...", "..."],
    "my_role": "member",
    "can_message": true,
    "active": true
  }
}
```

**Client should**

- Replace local group member list from `data.members`  
- Update open group chat name header only if `name` changed  
- Update in-thread sender labels for members whose `nickname` / `display_name` changed  
- Update inbox last-message sender label if needed  

---

## 8. Client display rules

### Private chat / friends

```
title = nickname ?? display_name ?? username ?? "Chat"
```

Keep real `display_name` / `username` available for “view profile” / `@handle`.

### Group chat

```
memberLabel = member.nickname ?? member.display_name ?? member.username
```

(Server often already sets `display_name` = nickname when nickname exists.)

### Message bubbles

```
bubbleName = message.sender.display_name ?? message.sender.username
```

Because history (and group live send) already folds the right nickname into `display_name`.

### After private `contact.nickname_updated`

```
if (localUserIdMap[data.user_id]) {
  localUserIdMap[data.user_id].nickname = data.nickname; // may be null
}
```

---

## 9. Full flows

### A) Set private alias from Friends

1. User taps friend → Set nickname → types `Boss`  
2. `PUT /api/v1/friends/nicknames/{friend_id}` `{ "nickname": "Boss" }`  
3. Response `{ user_id, nickname: "Boss" }`  
4. Same user’s other devices get `contact.nickname_updated`  
5. Friends row / inbox private chat / contact panel show **Boss**  
6. Peer never notified  

### B) Clear private alias

1. `DELETE /api/v1/friends/nicknames/{user_id}`  
   **or** `PUT` with `{ "nickname": "" }`  
2. DELETE response: `{ "message": "nickname cleared" }`  
3. PUT clear response: `{ "user_id", "nickname": null }`  
4. Event: `contact.nickname_updated` with `nickname: null`  
5. UI falls back to `display_name` / `username`  

### C) Set group nickname from group info

1. Open group → “My nickname in this group” → `Ada 🎸`  
2. `PUT /api/v1/chat/groups/{conversation_id}/nickname` `{ "nickname": "Ada 🎸" }`  
3. Response: full group with your member `nickname` + preferred `display_name`  
4. All members receive `group.updated`  
5. Their UIs show you as `Ada 🎸` in member list and new/history bubbles  

### D) Clear group nickname

1. `PUT /api/v1/chat/groups/{id}/nickname` `{ "nickname": "" }`  
2. Your `members[].nickname` omitted; `display_name` returns to real profile name  
3. `group.updated` to everyone  

### E) Open private chat after alias exists

1. `GET /api/v1/chat/conversations/{id}/contact` → `user.nickname`  
2. `GET .../messages?direction=latest` → peer `sender.display_name` already = alias  
3. Header title uses `nickname`  

### F) Open group after nicknames exist

1. `GET /api/v1/chat/groups/{id}` → each `members[].nickname` / preferred `display_name`  
2. `GET .../messages` → senders already show group nicknames in `display_name`  

---

## 10. Endpoint index

| Action | Method | Path |
|--------|--------|------|
| Set / change / clear private alias | `PUT` | `/api/v1/friends/nicknames/{user_id}` |
| Clear private alias | `DELETE` | `/api/v1/friends/nicknames/{user_id}` |
| Friends list (includes nickname) | `GET` | `/api/v1/friends` |
| Friendship status (includes nickname) | `GET` | `/api/v1/friends/status/{user_id}` |
| Private contact info (includes nickname) | `GET` | `/api/v1/chat/conversations/{id}/contact` |
| Inbox (private `participant.nickname`) | `GET` | `/api/v1/chat/conversations` |
| Message history (display_name folded) | `GET` | `/api/v1/chat/conversations/{id}/messages` |
| Set / clear **my** group nickname | `PUT` | `/api/v1/chat/groups/{conversation_id}/nickname` |
| Get group (members include nickname) | `GET` | `/api/v1/chat/groups/{conversation_id}` |
| WebSocket | `GET` | `/api/v1/chat/ws` |

### Events

| Event | Feature | Audience | Key payload fields |
|-------|---------|----------|--------------------|
| `contact.nickname_updated` | Private alias | Owner only | `user_id`, `nickname` (`null` = cleared) |
| `group.updated` | Group nickname (and other group edits) | All participants | Full group; look at `members[].nickname` / `display_name` |

---

## Quick memory card

| I want to… | Do this |
|------------|---------|
| Call Bob “Boss” only for me | `PUT /friends/nicknames/{bob}` `{ "nickname": "Boss" }` |
| Stop calling Bob “Boss” | `DELETE /friends/nicknames/{bob}` |
| Appear as “Ada 🎸” in a group | `PUT /chat/groups/{id}/nickname` `{ "nickname": "Ada 🎸" }` |
| Clear my group nick | Same PUT with `{ "nickname": "" }` |
| Update UI live (private) | Listen for `contact.nickname_updated` |
| Update UI live (group) | Listen for `group.updated` |
