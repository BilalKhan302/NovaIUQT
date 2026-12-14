# Pin · Archive · Group Call (Broadcast / Select)

Short guide for Flutter / clients. Auth for all endpoints: **Bearer access token**.

Base URL example: `https://iuqt.novainpk.com`

---

## Shared rules (read once)

| Rule | Meaning |
|------|---------|
| Pin / Archive are **per user** | Your pin or archive does **not** change the other person’s inbox |
| Private + group | Both conversation types support pin and archive |
| Main inbox | `GET /api/v1/chat/conversations` — **hides** chats you archived |
| Sort order | **Pinned first** (newest pin first), then others by last activity |

---

# Module 1 — Pin chats

## What it does

Pin keeps a chat at the **top of your main inbox**. Unpin returns it to normal sort.

## Endpoints

### 1.1 Pin

| | |
|--|--|
| **Method** | `POST` |
| **URL** | `/api/v1/chat/conversations/{conversation_id}/pin` |
| **Payload** | none |

**Response — 200**

```json
{
  "conversation_id": "6b0fe648a4341955a1c09f54",
  "pinned": true
}
```

### 1.2 Unpin

| | |
|--|--|
| **Method** | `DELETE` |
| **URL** | `/api/v1/chat/conversations/{conversation_id}/pin` |
| **Payload** | none |

**Response — 200**

```json
{
  "conversation_id": "6b0fe648a4341955a1c09f54",
  "pinned": false
}
```

### 1.3 See pin in inbox

| | |
|--|--|
| **Method** | `GET` |
| **URL** | `/api/v1/chat/conversations?limit=50&offset=0` |

Each item includes:

```json
{
  "conversation_id": "...",
  "pinned": true,
  "archived": false
}
```

Pinned items are listed **before** unpinned items.

## Flow

```text
User opens chat → taps Pin
        │
        ▼
POST /conversations/{id}/pin
        │
        ▼
Response: { pinned: true }
        │
        ▼
Refresh inbox GET /conversations
        │
        ▼
That chat appears at the top (pinned: true)

User taps Unpin → DELETE .../pin → pinned: false → normal order again
```

## Client tips

1. Show a pin icon when `pinned == true`.
2. After pin/unpin, either update local list or refetch inbox.
3. You can pin **many** chats; all pinned stay above unpinned.
4. Peer’s list is unchanged.

---

# Module 2 — Archive chats

## What it does

Archive **hides** a chat from your main inbox only.  
Unarchive puts it back.  
Peer still sees it in their normal inbox.

## Endpoints

### 2.1 Archive

| | |
|--|--|
| **Method** | `POST` |
| **URL** | `/api/v1/chat/conversations/{conversation_id}/archive` |
| **Payload** | none |

**Response — 200**

```json
{
  "conversation_id": "6b0fe648a4341955a1c09f54",
  "archived": true
}
```

### 2.2 Unarchive

| | |
|--|--|
| **Method** | `DELETE` |
| **URL** | `/api/v1/chat/conversations/{conversation_id}/archive` |
| **Payload** | none |

**Response — 200**

```json
{
  "conversation_id": "6b0fe648a4341955a1c09f54",
  "archived": false
}
```

### 2.3 List archived only

| | |
|--|--|
| **Method** | `GET` |
| **URL** | `/api/v1/chat/conversations/archived?limit=50&offset=0` |
| **Payload** | none |

**Response — 200** — same shape as main inbox; items have `"archived": true`.

### 2.4 Main inbox (no archived)

| | |
|--|--|
| **Method** | `GET` |
| **URL** | `/api/v1/chat/conversations?limit=50&offset=0` |

Does **not** return chats you archived.

## Flow

```text
User archives a chat
        │
        ▼
POST /conversations/{id}/archive
        │
        ▼
{ archived: true }
        │
        ▼
Main inbox GET /conversations  → chat gone from list
Archived screen GET /conversations/archived → chat appears here

User unarchives
        │
        ▼
DELETE /conversations/{id}/archive
        │
        ▼
{ archived: false }
        │
        ▼
Chat returns to main inbox
```

## Client tips

1. Main chat list = `GET /conversations`.
2. Archived folder = `GET /conversations/archived`.
3. Opening an archived chat by deep link is fine; unarchive if you want it back in main list.
4. You must be a participant (or have group access) to archive/unarchive.

## Pin + Archive together

| Action | Effect |
|--------|--------|
| Pin then archive | Chat leaves main inbox (archived wins for listing) |
| Unarchive a pinned chat | Returns to main inbox **still pinned** (top) if pin was kept |
| States are independent | `pinned` and `archived` are separate flags on your user state |

---

# Module 3 — Group call: Broadcast OR Select members

## What it does

When starting a **group** call, host chooses:

- **Broadcast** → ring **all** other active group members  
- **Select** → ring **only** chosen members  

Host joins immediately (no ring for host). Invitees get `call.incoming` and must **join** (not accept).

## Endpoint

### 3.1 Start group call

| | |
|--|--|
| **Method** | `POST` |
| **URL** | `/api/v1/calls/group` |
| **Auth** | Bearer |

**Payload**

```json
{
  "conversation_id": "6b0fe648a4341955a1c09f54",
  "media_mode": "voice",
  "invitee_ids": [],
  "client_request_id": "optional-uuid"
}
```

| Field | Required | Notes |
|-------|----------|--------|
| `conversation_id` | Yes | Group conversation id |
| `media_mode` | Yes | `"voice"` or `"video"` |
| `invitee_ids` | No | See broadcast vs select below |
| `client_request_id` | No | Idempotency / dedupe key |

### Broadcast vs Select

| Mode | How to send `invitee_ids` | Who rings |
|------|---------------------------|-----------|
| **Broadcast (everyone)** | Omit field **or** send `[]` | All other **active** group members |
| **Select members** | Non-empty array of user ids | **Only** those users |

**Select rules**

- Each id must be an **active** group member  
- Do **not** include yourself (host)  
- Unselected members are **not** on the call and get **no** `call.incoming`

**Response — 201**

```json
{
  "call": {
    "id": "...",
    "type": "group",
    "status": "active",
    "conversation_id": "...",
    "livekit_room_name": "gcall_...",
    "media_mode": "voice",
    "participants": [
      {
        "user_id": "<host>",
        "role": "host",
        "status": "joined"
      },
      {
        "user_id": "<invitee>",
        "role": "member",
        "status": "ringing"
      }
    ]
  },
  "livekit": {
    "url": "wss://...",
    "token": "<jwt>",
    "room_name": "gcall_..."
  }
}
```

Host uses `livekit` immediately and connects to the room.

## How invitees join

| | |
|--|--|
| **Method** | `POST` |
| **URL** | `/api/v1/calls/{call_id}/join` |
| **Payload** | none (or empty body) |

They receive WS/FCM `call.incoming`, then call **join** (group / invite flow — not private `accept`).

## UI flow (recommended)

```text
User taps Call in a group
        │
        ▼
Show chooser:
  [ Call everyone ]     [ Select members ]
        │                        │
        │                        ▼
        │               Multi-select active members
        │               (exclude myself)
        │                        │
        ▼                        ▼
POST /calls/group          POST /calls/group
invitee_ids omitted/[]     invitee_ids: ["id1","id2"]
        │                        │
        └────────────┬───────────┘
                     ▼
            201 + livekit token
                     │
                     ▼
            Host connects LiveKit
                     │
                     ▼
        Selected / all members ring
                     │
                     ▼
            They POST .../join + connect LiveKit
```

## Example payloads

**Broadcast everyone**

```json
{
  "conversation_id": "6b0fe648a4341955a1c09f54",
  "media_mode": "video"
}
```

**Select 2 members**

```json
{
  "conversation_id": "6b0fe648a4341955a1c09f54",
  "media_mode": "voice",
  "invitee_ids": [
    "6b08181601fc62a06107457f",
    "6b1145ba0b13e6813fc34284"
  ]
}
```

## Client tips

1. Load members from `GET /api/v1/chat/groups/{id}` → use active members (no `left_at`).
2. Default UI can be “Select” or “Everyone”; both are valid.
3. After start, connect LiveKit with returned `livekit.url` + `livekit.token`.
4. Do **not** create LiveKit rooms in the app — only `POST /calls/group` creates the room.
5. Invitees use **join**, not accept.

## Quick errors to expect

| Case | Typical result |
|------|----------------|
| Not a group member | Forbidden |
| `invitee_ids` includes non-member / yourself | Bad request |
| Empty select list when you meant select | Prefer broadcast (`[]`) or block Start until ≥1 selected |
| Invitee busy | Marked busy; may not ring |

---

# Quick checklist for Flutter

### Pin
- [ ] `POST .../pin` / `DELETE .../pin`
- [ ] Inbox shows `pinned` and sorts pinned on top

### Archive
- [ ] `POST .../archive` / `DELETE .../archive`
- [ ] Main list = `GET /conversations`
- [ ] Archived screen = `GET /conversations/archived`

### Group call
- [ ] UI: Call everyone **or** Select members
- [ ] `POST /calls/group` with correct `invitee_ids`
- [ ] Host connects LiveKit from response
- [ ] Invitees handle `call.incoming` → `POST .../join`
