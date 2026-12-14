# Open Group Join

Short guide for Flutter / clients.  
Any **logged-in** user can join an **active** group by group id (no friends / invite required).

Auth for all endpoints below: **Bearer access token**.

Base URL example: `https://iuqt.novainpk.com`

---

## What changed

| Before | Now |
|--------|-----|
| Only admin could add friends | Anyone logged in can **self-join** via `/join` |
| Get group only for members | Active groups are **previewable** by any logged-in user |
| Admin add required friendship | Admin can add **any existing user** (still admin-only) |

---

## Endpoints

### 1) Preview group (before join)

| | |
|--|--|
| **Method** | `GET` |
| **URL** | `/api/v1/chat/groups/{conversation_id}` |
| **Payload** | none |

**When it works**

- Group is **active** → any authenticated user can view (open preview)
- Group is **inactive** → only previous members / access holders

**Response — 200** (`GroupResponse`)

```json
{
  "id": "6b0fe648a4341955a1c09f54",
  "type": "group",
  "name": "Trip",
  "description": "Summer trip",
  "image_media_id": null,
  "image_url": null,
  "created_by": "...",
  "members": [
    {
      "user_id": "...",
      "role": "admin",
      "joined_at": "...",
      "username": "alice",
      "display_name": "Alice",
      "profile_image": "/api/v1/media/public/...",
      "online": true,
      "last_seen_at": null
    }
  ],
  "participants": ["..."],
  "my_role": "",
  "can_message": false,
  "active": true,
  "created_at": "...",
  "updated_at": "..."
}
```

**Important for outsiders (not joined yet)**

- You can see name, image, members
- `can_message` is **`false`** until you join
- Do **not** open composer as writable until join succeeds

---

### 2) Join group (main API)

| | |
|--|--|
| **Method** | `POST` |
| **URL** | `/api/v1/chat/groups/{conversation_id}/join` |
| **Payload** | none (empty body) |

**Response — 200** (`GroupResponse`)

Same shape as Get group. After success:

- You are an active **member**
- `my_role` = `"member"`
- `can_message` = **`true`**
- Group appears in your inbox (`GET /api/v1/chat/conversations`)

**Example**

```http
POST /api/v1/chat/groups/6b0fe648a4341955a1c09f54/join
Authorization: Bearer <access_token>
```

---

### 3) Related: Admin add others (not self)

| | |
|--|--|
| **Method** | `POST` |
| **URL** | `/api/v1/chat/groups/{conversation_id}/members` |
| **Who** | Admin only |

**Payload**

```json
{
  "member_ids": ["6b08181601fc62a06107457f", "6b1145ba0b13e6813fc34284"]
}
```

**Notes**

- Can add any existing user (friends check removed)
- **Cannot add yourself** → use `/join`
- Emits `group.member_added`

---

### 4) Related: Leave (soft leave)

| | |
|--|--|
| **Method** | `POST` |
| **URL** | `/api/v1/chat/groups/{conversation_id}/leave` |
| **Payload** | none |

After leave: history may still be readable, `can_message = false`.  
You can **rejoin later** with `/join` (if group still active).

---

## How join works (rules)

| Case | Result |
|------|--------|
| Active group + logged-in user | Joins as `member` |
| Already an active member | Success again (idempotent) — no error |
| Previously left (soft-left) | Restored as active member (`left_at` cleared) |
| Inactive group | **Forbidden** — cannot join |
| Invalid / missing group id | Not found |
| Not logged in | Unauthorized |

**Limits**

- Group max members still applies (currently **50**)
- Join role is always **`member`** (not admin)

**Realtime**

- Server emits WS event `group.member_added` to participants

---

## Full client flow

```text
User has group id (link / share / deep link)
        │
        ▼
GET /api/v1/chat/groups/{id}
        │
        ├─ active=false → show "Group unavailable"
        │
        └─ active=true
               │
               ▼
        Show preview (name, image, members)
        If can_message=false → show [Join group] button
               │
               ▼
        POST /api/v1/chat/groups/{id}/join
               │
               ▼
        200 GroupResponse (can_message=true, my_role=member)
               │
               ▼
        Open chat screen / refresh inbox
        User can send messages
```

### Rejoin after leave

```text
User left earlier → can_message=false
        │
        ▼
POST /groups/{id}/join
        │
        ▼
Restored as member → can_message=true
```

---

## Join vs Add members (don’t mix)

| Goal | Use |
|------|-----|
| I want to join myself | `POST .../join` |
| Admin adds other users | `POST .../members` with `member_ids` |
| Admin tries to add self | Rejected — use `/join` |

---

## Member fields after join / get

Each `members[]` item includes profile data:

```json
{
  "user_id": "...",
  "role": "member",
  "joined_at": "...",
  "username": "bob",
  "display_name": "Bob",
  "profile_image": "/api/v1/media/public/...",
  "online": false,
  "last_seen_at": "..."
}
```

Flutter: show `display_name` (fallback `username`) + `profile_image`, not only `user_id`.

---

## Flutter checklist

- [ ] Deep link / share opens group preview via `GET /groups/{id}`
- [ ] Show **Join** when `active == true` and `can_message == false`
- [ ] Call `POST /groups/{id}/join` (Bearer, empty body)
- [ ] On success, treat user as member and open chat
- [ ] Handle already-member (same 200 success)
- [ ] Handle inactive group (forbidden)
- [ ] After leave, allow rejoin with same `/join` API
- [ ] Listen for `group.member_added` if you keep group UI live
