# IUQT API Documentation

Complete human-readable reference for **every implemented API** in this project.

Each API below includes: purpose, auth, flow, request (payload / query), success response, and common errors.

**Do not invent endpoints.** This list matches the Go route registrations.

| | |
|--|--|
| Local | `http://127.0.0.1:8080` |
| Production | `https://iuqt.novainpk.com` |
| WebSocket local | `ws://127.0.0.1:8080/api/v1/chat/ws` |
| WebSocket production | `wss://iuqt.novainpk.com/api/v1/chat/ws` |
| Dev phone OTP | `123456` |
| API prefix | `/api/v1/...` |

---

## Table of contents

1. [Global rules](#1-global-rules)
2. [End-to-end product flows](#2-end-to-end-product-flows)
3. [Complete API index (all 42)](#3-complete-api-index-all-42)
4. [Health](#4-health)
5. [Auth APIs](#5-auth-apis)
6. [Profile APIs](#6-profile-apis)
7. [User search APIs](#7-user-search-apis)
8. [Friends APIs](#8-friends-apis)
9. [Media APIs](#9-media-apis)
10. [Chat HTTP APIs](#10-chat-http-apis)
11. [Group chat APIs](#11-group-chat-apis)
12. [Chat WebSocket](#12-chat-websocket)
13. [Not implemented yet](#13-not-implemented-yet)

---

## 1. Global rules

### Auth header (protected APIs)

```http
Authorization: Bearer <access_token>
Content-Type: application/json
```

WebSocket: same Bearer header **or** `?token=<access_token>`.

Media upload: `multipart/form-data` (do **not** force JSON Content-Type).

### Error body (almost all APIs)

```json
{ "error": "human readable message" }
```

### Auth middleware errors

| Status | Example |
|--------|---------|
| 401 | `missing authorization header` |
| 401 | `invalid authorization header` |
| 401 | `invalid or expired access token` |

### Identity rules

- Register / login = **phone + country code** only
- **No passwords**
- Email is optional bind only (never used to login)
- Tokens are issued on **login verify** (not on register verify)
- Registration OTP and login OTP are separate purposes (both accept `123456` in development)

---

## 2. End-to-end product flows

### A) New user

```text
1. POST /api/v1/auth/register
2. POST /api/v1/auth/register/verify   → account created (NO tokens)
3. POST /api/v1/auth/login
4. POST /api/v1/auth/login/verify      → access_token + refresh_token
5. PATCH /api/v1/profile/me            → username + display_name (required first time)
6. Optional: email bind / verify
7. GET /api/v1/chat/ws                 → keep WebSocket connected
```

### B) Returning user

```text
1. POST /api/v1/auth/login → verify
   OR POST /api/v1/auth/refresh with stored refresh_token
2. Connect WebSocket
3. GET /api/v1/chat/conversations
4. For each chat: GET .../messages?cursor=...
```

### C) Find person → friend → private chat

```text
1. GET /api/v1/users/search?username=...
2. GET /api/v1/friends/status/{user_id}
3. POST /api/v1/friends/requests
4. Receiver: POST .../accept
5. POST /api/v1/chat/conversations { "receiver_id": "..." }
6. Send via WebSocket (preferred) or HTTP
```

### D) Group chat

```text
1. (Optional) POST /api/v1/media/upload for group image
2. POST /api/v1/chat/groups
3. Use same message routes with the group conversation id
4. Admins: update / add / remove / role
5. Anyone: leave
```

### E) Image / video / voice message

```text
1. POST /api/v1/media/upload
2. Send media_id via WS or POST .../messages/media
3. Peer loads file with GET /api/v1/media/{media_id} (Bearer)
```

### F) Session refresh / logout

```text
Access expired → POST /api/v1/auth/refresh
Logout → POST /api/v1/auth/logout (Bearer + refresh_token body)
```

---

## 3. Complete API index (all 42)

| # | Method | Path | Auth |
|---|--------|------|------|
| 1 | GET | `/` | No |
| 2 | POST | `/api/v1/auth/register` | No |
| 3 | POST | `/api/v1/auth/register/verify` | No |
| 4 | POST | `/api/v1/auth/login` | No |
| 5 | POST | `/api/v1/auth/login/verify` | No |
| 6 | POST | `/api/v1/auth/refresh` | No |
| 7 | GET | `/api/v1/auth/me` | Bearer |
| 8 | POST | `/api/v1/auth/logout` | Bearer |
| 9 | POST | `/api/v1/auth/email/bind` | Bearer |
| 10 | POST | `/api/v1/auth/email/verify` | Bearer |
| 11 | POST | `/api/v1/auth/email/resend-code` | Bearer |
| 12 | GET | `/api/v1/profile/me` | Bearer |
| 13 | PATCH | `/api/v1/profile/me` | Bearer |
| 14 | GET | `/api/v1/profile/username/check` | Bearer |
| 15 | GET | `/api/v1/users/search` | Bearer |
| 16 | POST | `/api/v1/friends/requests` | Bearer |
| 17 | GET | `/api/v1/friends/requests/received` | Bearer |
| 18 | GET | `/api/v1/friends/requests/sent` | Bearer |
| 19 | POST | `/api/v1/friends/requests/{request_id}/accept` | Bearer |
| 20 | POST | `/api/v1/friends/requests/{request_id}/reject` | Bearer |
| 21 | DELETE | `/api/v1/friends/requests/{request_id}` | Bearer |
| 22 | GET | `/api/v1/friends` | Bearer |
| 23 | DELETE | `/api/v1/friends/{user_id}` | Bearer |
| 24 | GET | `/api/v1/friends/status/{user_id}` | Bearer |
| 25 | POST | `/api/v1/media/upload` | Bearer |
| 26 | GET | `/api/v1/media/{media_id}` | Bearer |
| 27 | GET | `/api/v1/chat/conversations` | Bearer |
| 28 | POST | `/api/v1/chat/conversations` | Bearer |
| 29 | GET | `/api/v1/chat/conversations/{conversation_id}/messages` | Bearer |
| 30 | POST | `/api/v1/chat/conversations/{conversation_id}/messages` | Bearer |
| 31 | POST | `/api/v1/chat/conversations/{conversation_id}/messages/media` | Bearer |
| 32 | POST | `/api/v1/chat/conversations/{conversation_id}/read` | Bearer |
| 33 | GET | `/api/v1/chat/unread-count` | Bearer |
| 34 | POST | `/api/v1/chat/groups` | Bearer |
| 35 | GET | `/api/v1/chat/groups/{conversation_id}` | Bearer |
| 36 | PATCH | `/api/v1/chat/groups/{conversation_id}` | Bearer |
| 37 | POST | `/api/v1/chat/groups/{conversation_id}/members` | Bearer |
| 38 | DELETE | `/api/v1/chat/groups/{conversation_id}/members/{user_id}` | Bearer |
| 39 | POST | `/api/v1/chat/groups/{conversation_id}/leave` | Bearer |
| 40 | POST | `/api/v1/chat/groups/{conversation_id}/members/{user_id}/role` | Bearer |
| 41 | GET | `/api/v1/chat/ws` | Token |
| 42 | — | WebSocket events (client ↔ server) | after connect |

---

## 4. Health

### API 1 — Health check

**Purpose:** Prove the server is up.  
**Method / URL:** `GET /`  
**Auth:** No  
**Flow:** Client hits root → expects 200.

**Payload:** none

**Success 200**

```json
{ "message": "server is running" }
```

---

## 5. Auth APIs

### API 2 — Start registration

**Purpose:** Begin phone registration; server prepares registration OTP.  
**Method / URL:** `POST /api/v1/auth/register`  
**Auth:** No  
**Flow:** User enters phone → call this → then verify with OTP (`API 3`).

**Payload**

```json
{
  "phone": "3409086301",
  "country_code": "+92"
}
```

**Success 200**

```json
{
  "phone": "3409086301",
  "country_code": "+92",
  "home_country": "PK",
  "home_region": "sg",
  "message": "Verification code sent"
}
```

| Status | When |
|--------|------|
| 400 | Invalid phone / unsupported country |
| 409 | Phone already registered |

---

### API 3 — Verify registration

**Purpose:** Create the user account after OTP.  
**Method / URL:** `POST /api/v1/auth/register/verify`  
**Auth:** No  
**Flow:** After `API 2` → submit OTP → account created → **then login** (`API 4`–`5`) to get tokens.

**Payload**

```json
{
  "phone": "3409086301",
  "country_code": "+92",
  "otp": "123456"
}
```

**Success 201**

```json
{
  "message": "Registration successful",
  "user": {
    "id": "674a00000000000000000001",
    "phone_number": "3409086301",
    "country_code": "+92",
    "home_country": "PK",
    "home_region": "sg",
    "email_verified": false,
    "created_at": "2026-11-26T07:00:00Z",
    "updated_at": "2026-11-26T07:00:00Z"
  }
}
```

**Important:** No tokens here.

| Status | When |
|--------|------|
| 400 | Bad input |
| 401 | Invalid OTP |
| 409 | Already registered |

---

### API 4 — Start login

**Purpose:** Request login OTP for an existing user.  
**Method / URL:** `POST /api/v1/auth/login`  
**Auth:** No  
**Flow:** Enter phone → this API → verify with `API 5`.

**Payload**

```json
{
  "phone": "3409086301",
  "country_code": "+92"
}
```

**Success 200**

```json
{
  "phone": "3409086301",
  "country_code": "+92",
  "message": "Verification code sent"
}
```

| Status | When |
|--------|------|
| 400 | Bad phone |
| 404 | User not found |

---

### API 5 — Verify login (get tokens)

**Purpose:** Verify login OTP and issue JWT access + refresh tokens.  
**Method / URL:** `POST /api/v1/auth/login/verify`  
**Auth:** No  
**Flow:** After `API 4` → OTP → store tokens securely → use Bearer on protected APIs.

**Payload**

```json
{
  "phone": "3409086301",
  "country_code": "+92",
  "otp": "123456"
}
```

**Success 200**

```json
{
  "message": "Login successful",
  "access_token": "<jwt>",
  "refresh_token": "<jwt>",
  "access_token_expires_at": "2026-11-26T08:00:00Z",
  "refresh_token_expires_at": "2026-12-26T07:00:00Z",
  "user": {
    "id": "674a00000000000000000001",
    "phone_number": "3409086301",
    "country_code": "+92",
    "home_country": "PK",
    "home_region": "sg",
    "email_verified": false,
    "username": "ahzaz",
    "display_name": "Ahzaz",
    "profile_image": null,
    "created_at": "2026-11-26T07:00:00Z",
    "updated_at": "2026-11-26T07:00:00Z"
  }
}
```

| Status | When |
|--------|------|
| 400 | Bad input |
| 401 | Invalid OTP |
| 404 | User not found |

---

### API 6 — Refresh tokens

**Purpose:** Rotate access + refresh when access expires.  
**Method / URL:** `POST /api/v1/auth/refresh`  
**Auth:** No (body only)  
**Flow:** On 401 from protected API → refresh once → retry original request → if refresh fails, force login.

**Payload**

```json
{
  "refresh_token": "<refresh_token>"
}
```

**Success 200**

```json
{
  "message": "Token refreshed",
  "access_token": "<new access>",
  "refresh_token": "<new refresh>",
  "access_token_expires_at": "2026-11-26T09:00:00Z",
  "refresh_token_expires_at": "2026-12-26T07:00:00Z"
}
```

Always replace **both** tokens locally (refresh rotates).

| Status | When |
|--------|------|
| 400 | Missing token |
| 401 | Invalid / expired / revoked |
| 403 | Session forbidden |
| 404 | Session not found |

---

### API 7 — Auth me

**Purpose:** Current authenticated user.  
**Method / URL:** `GET /api/v1/auth/me`  
**Auth:** Bearer  
**Flow:** After login / on app start to restore session user.

**Payload:** none

**Success 200** — private user profile (same shape as profile me):

```json
{
  "id": "674a00000000000000000001",
  "phone_number": "3409086301",
  "country_code": "+92",
  "home_country": "PK",
  "home_region": "sg",
  "email": null,
  "email_verified": false,
  "username": "ahzaz",
  "display_name": "Ahzaz",
  "profile_image": null,
  "gender": null,
  "address": null,
  "created_at": "2026-11-26T07:00:00Z",
  "updated_at": "2026-11-26T07:00:00Z"
}
```

| Status | When |
|--------|------|
| 401 | Missing / bad token |
| 404 | User not found |

---

### API 8 — Logout

**Purpose:** Revoke the current refresh session.  
**Method / URL:** `POST /api/v1/auth/logout`  
**Auth:** Bearer  
**Flow:** User taps logout → send access Bearer + refresh in body → clear local tokens → close WebSocket.

**Payload**

```json
{
  "refresh_token": "<refresh_token>"
}
```

**Success 200**

```json
{ "message": "Logged out" }
```

| Status | When |
|--------|------|
| 400 | Missing refresh |
| 401 / 403 / 404 | Session / token issues |

---

### API 9 — Bind email

**Purpose:** Start optional email binding (sends email code).  
**Method / URL:** `POST /api/v1/auth/email/bind`  
**Auth:** Bearer  
**Flow:** Settings → enter email → bind → verify with `API 10`.

**Payload**

```json
{ "email": "you@example.com" }
```

**Success 200**

```json
{
  "message": "Verification code sent",
  "email": "you@example.com",
  "email_verified": false
}
```

| Status | When |
|--------|------|
| 400 | Bad email |
| 409 | Already bound / verified |
| 503 | Email not configured / send failed |

---

### API 10 — Verify email

**Purpose:** Confirm email ownership with the code.  
**Method / URL:** `POST /api/v1/auth/email/verify`  
**Auth:** Bearer  

**Payload**

```json
{ "code": "123456" }
```

**Success 200**

```json
{
  "message": "Email verified",
  "email": "you@example.com",
  "email_verified": true
}
```

| Status | When |
|--------|------|
| 400 | Bad code format |
| 401 | Invalid / expired / too many attempts |
| 404 | No pending email |

---

### API 11 — Resend email code

**Purpose:** Resend the pending email verification code.  
**Method / URL:** `POST /api/v1/auth/email/resend-code`  
**Auth:** Bearer  

**Payload**

```json
{}
```

**Success 200**

```json
{
  "message": "Verification code sent",
  "email": "you@example.com",
  "email_verified": false
}
```

| Status | When |
|--------|------|
| 404 | No pending email |
| 409 | Resend limited |
| 503 | Email send failed |

---

## 6. Profile APIs

### API 12 — Get my profile

**Purpose:** Load own profile for settings / onboarding.  
**Method / URL:** `GET /api/v1/profile/me`  
**Auth:** Bearer  
**Flow:** After login → fetch profile → if username/display_name missing, force onboarding (`API 13`).

**Payload:** none

**Success 200** — same private profile fields as `API 7`.

---

### API 13 — Update my profile

**Purpose:** Create/update profile fields.  
**Method / URL:** `PATCH /api/v1/profile/me`  
**Auth:** Bearer  
**Flow:** First time must set `username` + `display_name`. Later patches can be partial.

**Payload** (all fields optional on later updates)

```json
{
  "username": "ahzaz",
  "display_name": "Ahzaz",
  "profile_image": "https://res.cloudinary.com/demo/image/upload/sample.jpg",
  "gender": "male",
  "address": "Karachi, Pakistan"
}
```

`gender` allowed: `male` | `female` | `non_binary` | `prefer_not_to_say` | `other`.  
Empty string on `profile_image` / `gender` / `address` clears that field.

**Success 200** — full private profile object.

| Status | When |
|--------|------|
| 400 | Invalid fields / incomplete first profile |
| 409 | Username taken |
| 404 | User not found |

---

### API 14 — Check username availability

**Purpose:** Live check while typing a username.  
**Method / URL:** `GET /api/v1/profile/username/check?username=ahzaz`  
**Auth:** Bearer  
**Flow:** Debounce typing → call this → enable Save when `available: true` (also true when `is_own: true`).

**Payload:** query `username` (required)

**Success 200**

```json
{
  "username": "ahzaz",
  "available": true,
  "is_own": false,
  "message": "Username is available"
}
```

| Status | When |
|--------|------|
| 400 | Missing / invalid username |

---

## 7. User search APIs

### API 15 — Search users

**Purpose:** Find another user by username **or** phone.  
**Method / URL:** `GET /api/v1/users/search`  
**Auth:** Bearer  
**Flow:** Search → open card → `API 24` friendship status → Add Friend / Message.

**Query (exactly one mode)**

- `?username=ahzaz`
- **or** `?country_code=%2B92&phone_number=3001234567`

**Success 200** (public profile only)

```json
{
  "id": "674a00000000000000000003",
  "username": "alice",
  "display_name": "Alice",
  "profile_image": null
}
```

| Status | When |
|--------|------|
| 400 | Mixed / missing query params |
| 404 | Not found, or searching yourself |

---

## 8. Friends APIs

### API 16 — Send friend request

**Purpose:** Request friendship with another user.  
**Method / URL:** `POST /api/v1/friends/requests`  
**Auth:** Bearer  
**Flow:** From user card → send request → wait for accept.

**Payload**

```json
{ "receiver_id": "674a00000000000000000003" }
```

**Success 201**

```json
{
  "id": "674a00000000000000000002",
  "sender_id": "674a00000000000000000001",
  "receiver_id": "674a00000000000000000003",
  "status": "pending",
  "created_at": "2026-11-26T08:00:00Z",
  "updated_at": "2026-11-26T08:00:00Z"
}
```

**Special 409** when the other user already sent you a request:

```json
{
  "error": "...",
  "request_id": "674a00000000000000000009",
  "status": "request_received"
}
```

| Status | When |
|--------|------|
| 400 | Self / invalid id |
| 404 | User not found |
| 409 | Already friends / pending / incoming |

---

### API 17 — List received requests

**Purpose:** Inbox of incoming friend requests.  
**Method / URL:** `GET /api/v1/friends/requests/received`  
**Auth:** Bearer  

**Payload:** none

**Success 200**

```json
{
  "items": [
    {
      "id": "674a00000000000000000002",
      "sender_id": "674a00000000000000000003",
      "username": "alice",
      "display_name": "Alice",
      "profile_image": null,
      "created_at": "2026-11-26T08:00:00Z"
    }
  ]
}
```

---

### API 18 — List sent requests

**Purpose:** Outgoing pending requests.  
**Method / URL:** `GET /api/v1/friends/requests/sent`  
**Auth:** Bearer  

**Success 200**

```json
{
  "items": [
    {
      "id": "674a00000000000000000002",
      "receiver_id": "674a00000000000000000003",
      "username": "alice",
      "display_name": "Alice",
      "profile_image": null,
      "created_at": "2026-11-26T08:00:00Z"
    }
  ]
}
```

---

### API 19 — Accept friend request

**Purpose:** Receiver accepts a pending request.  
**Method / URL:** `POST /api/v1/friends/requests/{request_id}/accept`  
**Auth:** Bearer (must be receiver)  
**Flow:** From received list → accept → users become friends → can open private chat.

**Payload:** none

**Success 200** — friend request object with `status: "accepted"`.

| Status | When |
|--------|------|
| 403 | Not the receiver |
| 404 | Request not found |
| 409 | Not pending |

---

### API 20 — Reject friend request

**Purpose:** Receiver rejects a pending request.  
**Method / URL:** `POST /api/v1/friends/requests/{request_id}/reject`  
**Auth:** Bearer (must be receiver)  

**Payload:** none  
**Success 200** — request with rejected status.

---

### API 21 — Cancel sent request

**Purpose:** Sender cancels their pending request.  
**Method / URL:** `DELETE /api/v1/friends/requests/{request_id}`  
**Auth:** Bearer (must be sender)  

**Payload:** none  
**Success 200** — cancelled request object.

| Status | When |
|--------|------|
| 403 | Not the sender |
| 404 | Not found |
| 409 | Not pending |

---

### API 22 — List friends

**Purpose:** Friends list for messaging / group invites.  
**Method / URL:** `GET /api/v1/friends?limit=20&offset=0`  
**Auth:** Bearer  

**Query:** `limit`, `offset` (optional)

**Success 200**

```json
{
  "items": [
    {
      "id": "674a00000000000000000003",
      "username": "alice",
      "display_name": "Alice",
      "profile_image": null,
      "friends_since": "2026-11-26T08:05:00Z"
    }
  ],
  "limit": 20,
  "offset": 0,
  "total": 1
}
```

---

### API 23 — Remove friend (unfriend)

**Purpose:** End friendship.  
**Method / URL:** `DELETE /api/v1/friends/{user_id}`  
**Auth:** Bearer  
**Flow:** Unfriend → private chat history remains, but `can_message` becomes `false`.

**Payload:** none

**Success 200**

```json
{ "message": "friendship removed" }
```

| Status | When |
|--------|------|
| 404 | Friendship not found |

---

### API 24 — Friendship status

**Purpose:** Decide which UI button to show on a user card.  
**Method / URL:** `GET /api/v1/friends/status/{user_id}`  
**Auth:** Bearer  

**Success 200**

```json
{
  "user_id": "674a00000000000000000003",
  "status": "none",
  "request_id": null
}
```

`status`: `none` | `request_sent` | `request_received` | `friends`  
`request_id` present when there is a pending request either way.

| Status | When |
|--------|------|
| 400 | Checking yourself |
| 404 | User not found |

---

## 9. Media APIs

### API 25 — Upload media

**Purpose:** Upload image / video / audio for chat or group image.  
**Method / URL:** `POST /api/v1/media/upload`  
**Auth:** Bearer  
**Flow:** Pick file → upload → get `media_id` → send in chat or set as group image.

**Payload:** `multipart/form-data`  
Field name: **`file`**

**Success 201**

```json
{
  "media_id": "674d00000000000000000001",
  "category": "image",
  "mime_type": "image/jpeg",
  "file_size": 12345,
  "url": "/api/v1/media/674d00000000000000000001"
}
```

`category` is detected server-side (`image` | `video` | `audio`).

| Status | When |
|--------|------|
| 400 | Missing / invalid multipart |
| 413 | File too large |
| 415 | Unsupported type |

---

### API 26 — Download / view media

**Purpose:** Fetch binary media bytes.  
**Method / URL:** `GET /api/v1/media/{media_id}`  
**Auth:** Bearer  
**Flow:** Allowed for uploader, or after media was shared in a private/group chat the viewer belongs to.

**Payload:** none  
**Success 200:** binary stream (`Content-Type` = file mime)

| Status | When |
|--------|------|
| 403 | Not allowed |
| 404 | Not found |

---

## 10. Chat HTTP APIs

### Important realtime note

| Path | Saves message? | Live WebSocket push? |
|------|----------------|----------------------|
| WebSocket send | Yes | Yes |
| HTTP send text/media | Yes | **No** |
| HTTP mark read | Yes | Yes (`message.read`) |

Prefer WebSocket for live chat UX.

Message types: `text` | `image` | `video` | `audio`  
Statuses: `sent` | `delivered` | `read`

---

### API 27 — List conversations (inbox)

**Purpose:** Private + group inbox with last message preview.  
**Method / URL:** `GET /api/v1/chat/conversations?limit=20&offset=0`  
**Auth:** Bearer  
**Flow:** After WS connect / app open → load inbox → open a thread.

**Success 200**

```json
{
  "items": [
    {
      "conversation_id": "674b00000000000000000010",
      "type": "private",
      "participant": {
        "user_id": "674a00000000000000000003",
        "username": "alice",
        "display_name": "Alice",
        "profile_image": null,
        "online": true,
        "last_seen_at": null
      },
      "last_message": {
        "message_id": "674c00000000000000000020",
        "content": "Hello!",
        "message_type": "text",
        "sender_id": "674a00000000000000000003",
        "sender": {
          "user_id": "674a00000000000000000003",
          "username": "alice",
          "display_name": "Alice",
          "profile_image": null
        },
        "created_at": "2026-11-26T07:10:00Z"
      },
      "unread_count": 2,
      "can_message": true
    },
    {
      "conversation_id": "674b00000000000000000030",
      "type": "group",
      "name": "Trip",
      "description": "Weekend plans",
      "image_media_id": null,
      "image_url": null,
      "members_count": 3,
      "my_role": "admin",
      "last_message": {
        "message_id": "674c00000000000000000050",
        "content": "See you Saturday",
        "message_type": "text",
        "sender_id": "674a00000000000000000003",
        "sender": {
          "user_id": "674a00000000000000000003",
          "username": "alice",
          "display_name": "Alice",
          "profile_image": null
        },
        "created_at": "2026-12-02T11:00:00Z"
      },
      "unread_count": 1,
      "can_message": true
    }
  ],
  "limit": 20,
  "offset": 0,
  "total": 2
}
```

For groups, use `last_message.sender.display_name` in the preview (“Alice: See you Saturday”).

`last_message` may be `null`.  
`can_message: false` after unfriend / leave (history still visible).

---

### API 28 — Create or get private conversation

**Purpose:** Open a 1:1 chat with a friend.  
**Method / URL:** `POST /api/v1/chat/conversations`  
**Auth:** Bearer  
**Flow:** Must be friends → create/get conversation → send messages.

**Payload**

```json
{ "receiver_id": "674a00000000000000000003" }
```

**Success 201** (created) or **200** (already exists)

```json
{
  "id": "674b00000000000000000010",
  "type": "private",
  "participants": [
    "674a00000000000000000001",
    "674a00000000000000000003"
  ],
  "created_at": "2026-11-26T07:00:00Z",
  "updated_at": "2026-11-26T07:00:00Z",
  "created": true,
  "can_message": true
}
```

| Status | When |
|--------|------|
| 400 | Self / bad id |
| 403 | Not friends |
| 404 | User not found |

---

### API 29 — Message history

**Purpose:** Cursor-paginated history for private or group threads.  
**Method / URL:** `GET /api/v1/chat/conversations/{conversation_id}/messages?limit=20&cursor=`  
**Auth:** Bearer  
**Flow:** Open chat → first page → while `has_more`, request with `cursor` / `next_cursor`. Merge with live WS events; **dedupe by message id**.

**Success 200**

```json
{
  "items": [
    {
      "message_id": "674c00000000000000000020",
      "conversation_id": "674b00000000000000000010",
      "sender_id": "674a00000000000000000003",
      "sender": {
        "user_id": "674a00000000000000000003",
        "username": "alice",
        "display_name": "Alice",
        "profile_image": null
      },
      "receiver_id": "674a00000000000000000001",
      "message_type": "text",
      "content": "Hello!",
      "status": "read",
      "created_at": "2026-11-26T07:10:00Z",
      "cursor": "<opaque-token>"
    }
  ],
  "limit": 20,
  "next_cursor": null,
  "has_more": false,
  "can_message": true,
  "online": false,
  "last_seen_at": "2026-11-26T11:30:00Z"
}
```

Group history omits `receiver_id`. Use `sender.display_name` / `sender.profile_image` for bubbles.

Media items may include `media_id`, `url`, `duration_seconds`.

| Status | When |
|--------|------|
| 400 | Bad cursor / limit |
| 403 | Not a participant |
| 404 | Conversation not found |

---

### API 30 — Send text (HTTP)

**Purpose:** Persist a text message (no live hub push).  
**Method / URL:** `POST /api/v1/chat/conversations/{conversation_id}/messages`  
**Auth:** Bearer  

**Payload**

```json
{ "content": "Hello! How are you?" }
```

Max length: **5000** characters.

**Success 201**

```json
{
  "id": "674c00000000000000000020",
  "conversation_id": "674b00000000000000000010",
  "sender_id": "674a00000000000000000001",
  "sender": {
    "user_id": "674a00000000000000000001",
    "username": "ahzaz",
    "display_name": "Ahzaz",
    "profile_image": null
  },
  "receiver_id": "674a00000000000000000003",
  "message_type": "text",
  "content": "Hello! How are you?",
  "status": "sent",
  "created_at": "2026-11-26T07:10:00Z",
  "updated_at": "2026-11-26T07:10:00Z"
}
```

Group sends omit `receiver_id`.

| Status | When |
|--------|------|
| 400 | Empty / too long |
| 403 | Cannot message |
| 404 | Conversation not found |

---

### API 31 — Send media message (HTTP)

**Purpose:** Send image / video / audio after upload.  
**Method / URL:** `POST /api/v1/chat/conversations/{conversation_id}/messages/media`  
**Auth:** Bearer  
**Flow:** `API 25` upload → this API (or WS media send).

**Payload examples**

```json
{ "media_id": "674d00000000000000000001", "type": "image" }
```

```json
{ "media_id": "674d00000000000000000002", "type": "video" }
```

```json
{
  "media_id": "674d00000000000000000003",
  "type": "audio",
  "duration_seconds": 18
}
```

**Success 201** — `MessageResponse` with `media_id`, `url`, optional `duration_seconds`, plus `sender`.

| Status | When |
|--------|------|
| 400 | Bad type / duration |
| 403 | Cannot message / media ownership |
| 404 | Conversation / media not found |

---

### API 32 — Mark messages read

**Purpose:** Mark received messages as read.  
**Method / URL:** `POST /api/v1/chat/conversations/{conversation_id}/read`  
**Auth:** Bearer  
**Flow:** User opens thread → mark visible unread ids → fans out WS `message.read`.

**Payload**

```json
{
  "message_ids": [
    "674c00000000000000000020",
    "674c00000000000000000021"
  ]
}
```

Max **100** ids per call.

**Success 200**

```json
{
  "conversation_id": "674b00000000000000000010",
  "message_ids": ["674c00000000000000000020"],
  "read_at": "2026-11-26T09:05:00Z",
  "unread_count": 1,
  "user_id": "674a00000000000000000001"
}
```

`user_id` = reader (important for groups).

---

### API 33 — Global unread badge

**Purpose:** Total unread across private + group.  
**Method / URL:** `GET /api/v1/chat/unread-count`  
**Auth:** Bearer  

**Success 200**

```json
{ "total_unread": 5 }
```

---

## 11. Group chat APIs

**Rules**

| Action | Who |
|--------|-----|
| Create | Any authenticated user; invitees must be friends |
| View / send / history / read | Active member |
| Update meta, add/remove, change roles | Admin |
| Leave | Soft-leave: stays in inbox with `can_message: false` |

Limits: max **50** members; name 1–100 chars; description 0–500 chars.

Group messaging reuses `API 27`–`33` with the group `conversation_id`.

---

### API 34 — Create group

**Purpose:** Create a group conversation.  
**Method / URL:** `POST /api/v1/chat/groups`  
**Auth:** Bearer  
**Flow:** Pick friends → optional image upload → create → WS `group.updated`.

**Payload**

```json
{
  "name": "Trip",
  "description": "Weekend plans",
  "image_media_id": "674d00000000000000000001",
  "member_ids": [
    "674a00000000000000000003",
    "674a00000000000000000004"
  ]
}
```

**Success 201**

```json
{
  "id": "674b00000000000000000030",
  "type": "group",
  "name": "Trip",
  "description": "Weekend plans",
  "image_media_id": "674d00000000000000000001",
  "image_url": "/api/v1/media/674d00000000000000000001",
  "created_by": "674a00000000000000000001",
  "members": [
    {
      "user_id": "674a00000000000000000001",
      "role": "admin",
      "joined_at": "2026-12-02T10:00:00Z"
    },
    {
      "user_id": "674a00000000000000000003",
      "role": "member",
      "joined_at": "2026-12-02T10:00:00Z"
    }
  ],
  "participants": [
    "674a00000000000000000001",
    "674a00000000000000000003",
    "674a00000000000000000004"
  ],
  "my_role": "admin",
  "can_message": true,
  "active": true,
  "created_at": "2026-12-02T10:00:00Z",
  "updated_at": "2026-12-02T10:00:00Z",
  "created": true
}
```

| Status | When |
|--------|------|
| 400 | Bad name / creator in member_ids / over max |
| 403 | Invitee not friend |
| 404 | User / image not found |

---

### API 35 — Get group

**Purpose:** Full group details + members.  
**Method / URL:** `GET /api/v1/chat/groups/{conversation_id}`  
**Auth:** Bearer  

**Success 200** — `GroupResponse` (same shape as create, without requiring `created`).

Former members allowed; expect `can_message: false` after leave/remove.

---

### API 36 — Update group

**Purpose:** Admin updates name / description / image.  
**Method / URL:** `PATCH /api/v1/chat/groups/{conversation_id}`  
**Auth:** Bearer (admin)  
**WS:** `group.updated`

**Payload** (partial)

```json
{
  "name": "Trip Updated",
  "description": "New plans",
  "image_media_id": "674d00000000000000000009",
  "clear_image": false
}
```

`clear_image: true` or empty `image_media_id` removes image.

**Success 200** — `GroupResponse`

---

### API 37 — Add members

**Purpose:** Admin adds friends (or reopens inactive group).  
**Method / URL:** `POST /api/v1/chat/groups/{conversation_id}/members`  
**Auth:** Bearer (admin; reopen: creator or former admin)  
**WS:** `group.member_added`

**Payload**

```json
{
  "member_ids": ["674a00000000000000000005"]
}
```

**Success 200** — `GroupResponse`

| Status | When |
|--------|------|
| 400 | Empty / self / already member / over max |
| 403 | Not allowed |
| 404 | User not found |

---

### API 38 — Remove member

**Purpose:** Admin soft-removes a member.  
**Method / URL:** `DELETE /api/v1/chat/groups/{conversation_id}/members/{user_id}`  
**Auth:** Bearer (admin)  
**WS:** `group.member_removed`  
**Payload:** none

**Success 200** — `GroupResponse`

| Status | When |
|--------|------|
| 400 | Removing self (use leave); removing last admin |
| 403 | Not admin |
| 404 | Target not active member |

---

### API 39 — Leave group

**Purpose:** Soft-leave the group.  
**Method / URL:** `POST /api/v1/chat/groups/{conversation_id}/leave`  
**Auth:** Bearer  
**WS:** `group.member_left`  
**Payload:** none

**Success 200** — `GroupResponse` with `can_message: false` for the leaver (idempotent if already left).

Sole admin leave auto-promotes earliest remaining active member. Last member leave sets `active: false`.

---

### API 40 — Set member role

**Purpose:** Promote/demote admin.  
**Method / URL:** `POST /api/v1/chat/groups/{conversation_id}/members/{user_id}/role`  
**Auth:** Bearer (admin)  
**WS:** `group.updated`

**Payload**

```json
{ "role": "admin" }
```

`role`: `admin` | `member`

**Success 200** — `GroupResponse`

| Status | When |
|--------|------|
| 400 | Bad role; demoting last admin |
| 403 | Not admin |
| 404 | Target not active |

---

## 12. Chat WebSocket

### API 41 — Connect WebSocket

**Purpose:** Realtime messaging, receipts, presence, group events.  
**Method / URL:** `GET /api/v1/chat/ws`  
**Auth:** `Authorization: Bearer <access>` **or** `?token=<access>`  
**Flow:** After login → connect once → keep connected for the session → reconnect with backoff on drop (refresh token if needed).

Server sends WebSocket **ping ~every 54s**; client must answer **pong** (most libraries do this automatically).  
Max client frame: **64 KiB**.

Failed auth → HTTP **401** (no upgrade).

**Envelope**

```json
{ "type": "<event>", "data": { } }
```

Errors:

```json
{
  "type": "error",
  "error": {
    "code": "forbidden",
    "message": "..."
  }
}
```

---

### API 42 — WebSocket events

#### Client → server

**Send text**

```json
{
  "type": "message.send",
  "data": {
    "conversation_id": "674b00000000000000000010",
    "content": "Hello"
  }
}
```

**Send image**

```json
{
  "type": "message.send_image",
  "data": {
    "conversation_id": "674b00000000000000000010",
    "media_id": "674d00000000000000000001"
  }
}
```

**Send video**

```json
{
  "type": "message.send_video",
  "data": {
    "conversation_id": "674b00000000000000000010",
    "media_id": "674d00000000000000000002"
  }
}
```

**Send audio**

```json
{
  "type": "message.send_audio",
  "data": {
    "conversation_id": "674b00000000000000000010",
    "media_id": "674d00000000000000000003",
    "duration_seconds": 18
  }
}
```

**Mark read**

```json
{
  "type": "message.read",
  "data": {
    "conversation_id": "674b00000000000000000010",
    "message_ids": ["674c00000000000000000020"]
  }
}
```

#### Server → client

| Event | Meaning |
|-------|---------|
| `connection.ready` | Connected; includes sync hints |
| `message.sent` | Ack to sender (full message + `sender`) |
| `message.new` | New message to recipients (+ `unread_count`, `cursor`, `sender`) |
| `message.delivered` | Delivery ack (`user_id` on groups) |
| `message.read` | Read fanout (`user_id` on groups) |
| `presence.update` | Friend online/offline |
| `group.updated` | Group create / meta / role change |
| `group.member_added` | Members added |
| `group.member_removed` | Member removed |
| `group.member_left` | Member left |
| `error` | Bad event / authz / validation |

**`connection.ready` example**

```json
{
  "type": "connection.ready",
  "data": {
    "connection_id": "674d00000000000000000001",
    "user_id": "674a00000000000000000001",
    "server_time": "2026-11-26T10:00:00Z",
    "sync": {
      "history_path": "/api/v1/chat/conversations/{conversation_id}/messages",
      "conversations_path": "/api/v1/chat/conversations",
      "use_cursor": true,
      "dedupe_by": "message_id"
    }
  }
}
```

**Offline sync after connect**

1. Receive `connection.ready`
2. `GET /api/v1/chat/conversations`
3. For each conversation, page history with `?cursor=`
4. Merge history + live events; dedupe by message id
5. Do **not** auto-mark delivered/read on reconnect

---

## 13. Not implemented yet

These are **not** available as APIs today:

| Area | Status |
|------|--------|
| Voice / video calls / LiveKit | Not implemented |
| Block / unblock users | Not implemented |
| Cloudinary upload API | Profile accepts image **URL string** only |
| Cross-region NATS fanout | Not wired into current API process |
| Production SMS OTP | Fixed development OTP only |
| Password / forgot password | Out of scope |
| Edit / delete message | No APIs |
| Typing indicators | No events |
| Push notifications (FCM) | Not in this API |

---

## Related files

| File | Purpose |
|------|---------|
| `postman.json` | Importable request collection |
| `docs/FLUTTER_IMPLEMENTATION_GUIDE.md` | Flutter client build guide |
| `docs/PROJECT_CONTEXT.md` | Product / tech context |
| `docs/SERVER_DEPLOY_GUIDE.md` | Deploy guide |
