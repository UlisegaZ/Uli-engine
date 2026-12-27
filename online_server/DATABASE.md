# Uli Engine Online Server Database Schema

Machine-readable specification of the persistence layer used by `online_server/accountStore.js` and `online_server/competitiveStore.js`.

Protocol and validation rules (canonical chart hashing, replay resimulation, FP formula, fairness filter, REST endpoints) live in [COMPETITIVE_PROTOCOL.md](COMPETITIVE_PROTOCOL.md).

## 1. Storage Backends & Startup Priority

The server uses up to three persistence layers configured through environment variables:

1. **PostgreSQL (`DATABASE_URL`)** — primary durable store when reachable (`pg` pool; `ssl: false` for `localhost`/`127.0.0.1`, otherwise `{ rejectUnauthorized: false }`).
2. **Local disk (`DATA_DIR`, default `./data`)** — file cache and fallback store when PostgreSQL is unavailable.
3. **Optional remote mirror backup** — asynchronous off-box backup configured via environment variables (not required for self-hosted PostgreSQL or disk deployments).

Startup order:
- Accounts (`accountStore.js`): loads `uli_accounts` + `uli_kv` from PostgreSQL if configured; falls back to Git backup or `${DATA_DIR}/accounts.json`.
- Competitive (`competitiveStore.js`): loads `${DATA_DIR}/competitive/state.json` first, overrides from PostgreSQL `uli_competitive_kv` (`k = 'state'`) if ready, otherwise falls back to Git backup `competitive/state.json`.
- Canonical charts and replays are written to local disk, PostgreSQL (if ready), and Git backup (if configured). Reads check LRU memory cache → local disk → PostgreSQL → Git backup.

## 2. Environment Variables

| Variable | Default | Purpose |
|---|---|---|
| `PORT` | `2567` | HTTP / WebSocket listen port |
| `DATA_DIR` | `online_server/data` | Local fallback/cache root directory |
| `DATABASE_URL` | `""` | PostgreSQL connection string (`postgres://...`) |
| `SERVER_NAME` | `Uli Online Server` | Display name returned by `GET /api/server/info` |
| `SERVER_DESCRIPTION` | `Community Uli Engine server` | Short server description |
| `SERVER_AUTH_FORM_JSON` | `null` | Optional declarative `authForm` JSON served by `GET /api/server/info` |
| `SERVER_LOBBY_SLOT_JSON` | `null` | Optional declarative `lobbySlot` button JSON served by `GET /api/server/info` |
| `SERVER_CUSTOM_BUTTONS_JSON` | `[]` | JSON array of whitelisted declarative UI buttons |
| `SERVER_ALLOWED_MOD_HOSTS_JSON` | `[]` | JSON array of lowercase HTTPS hostnames allowed for declarative archive actions |
| `SERVER_THEME_ACCENT` | `#3b82f6` | `#RRGGBB` accent color returned by `GET /api/server/info` |
| `SERVER_THEME_BG` | `#0b0e18` | `#RRGGBB` background color returned by `GET /api/server/info` |
| `SERVER_RULES_URL` | `""` | Optional HTTPS rules URL |

Optional remote backup variables are supported by the reference Node.js stores (`accountStore.js`, `competitiveStore.js`) when mirroring off-box, but custom servers only need PostgreSQL or local disk.

## 3. PostgreSQL Tables

All tables are created automatically on startup with `CREATE TABLE IF NOT EXISTS`.

### Accounts & Metadata (`accountStore.js`)

```sql
CREATE TABLE IF NOT EXISTS uli_accounts (
  username_lower TEXT PRIMARY KEY,
  data JSONB NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS uli_kv (
  k TEXT PRIMARY KEY,
  data JSONB NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS uli_avatars (
  avatar_key TEXT PRIMARY KEY,
  hash TEXT NOT NULL,
  mime TEXT NOT NULL,
  bytes BYTEA NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

- `uli_accounts.username_lower`: lowercase username (`3..20` chars, `[A-Za-z0-9_.-]`; reserved: `guest`, `system`, `admin`, `server`).
- `uli_kv` stores optional server metadata (`userReports`, `deletedUsernames`, `bugReports`, etc.).
- `uli_avatars`: binary image blobs capped at `16384` bytes (`16..256` px).

### Competitive Leaderboards, Charts & Replays (`competitiveStore.js`)

```sql
CREATE TABLE IF NOT EXISTS uli_competitive_kv (
  k TEXT PRIMARY KEY,
  v TEXT NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS uli_competitive_replays (
  score_id TEXT PRIMARY KEY,
  gz BYTEA NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS uli_competitive_charts (
  chart_hash TEXT PRIMARY KEY,
  canonical TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

- `uli_competitive_kv` row `k = 'state'` stores the full JSON-serialized competitive index described in Section 5.
- `uli_competitive_replays.gz` stores gzip-compressed UTF-8 JSON for one replay keyed by UUID `score_id`.
- `uli_competitive_charts.canonical` stores exact deterministic canonical chart JSON whose lowercase hex `SHA-256` equals `chart_hash`.

## 4. Local Disk & Optional Backup Layout

```text
${DATA_DIR}/
  accounts.json                     # Account backup envelope (version: 2)
  avatars/                          # Cached avatar binaries
  evidence/                         # Report preview binaries (max 48 KB)
  competitive/
    state.json                      # Serialized competitive index
    charts/
      <chartHash>.json              # Canonical UTF-8 JSON (SHA-256 matches filename)
    replays/
      <scoreId>.json.gz             # Gzipped replay JSON
```

Remote mirror backup paths (optional):
- accounts backup JSON file
- `competitive/state.json`
- `charts/<chartHash>.json`
- `competitive/replays/<scoreId>.json.gz`
- `avatars/public/...` and `avatars/pending/...`

## 5. JSON Schemas

### Account Record (`uli_accounts.data` and `accounts[]` in `accounts.json`)

```json
{
  "username": "PlayerOne",
  "usernameLower": "playerone",
  "passHash": "scrypt$<32-hex-salt>$<128-hex-derived>",
  "createdAt": 1735200000000,
  "lastSeenAt": 1735200000000,
  "skin": "",
  "bio": "",
  "avatarHash": "",
  "avatarPendingHash": "",
  "avatarPendingAt": 0,
  "avatarRejectReason": "",
  "avatarUpdatedAt": 0,
  "email": "",
  "emailVerified": false,
  "emailResetHash": "",
  "emailResetExp": 0,
  "emailResetTries": 0,
  "emailResetSentAt": 0,
  "voiceConsent": 0,
  "role": "",
  "banned": false,
  "banReason": "",
  "banAt": 0,
  "bannedBy": "",
  "wins": 0,
  "matches": 0,
  "friends": [],
  "incoming": [],
  "outgoing": [],
  "tokens": []
}
```

Password format:
- `passHash` **must** match `scrypt$<saltHex>$<derivedHex>` using Node.js `crypto.scryptSync(password, saltHex, 64).toString('hex')` (16 random bytes hex salt).
- Records without `username`, `usernameLower`, or `passHash` are discarded by `sanitizeAccountRecord()`.
- Session tokens in `tokens` are `{ h: sha256(token), exp: epochMs }` (max 5 per user, 90-day TTL).
- `friends` is an array of lowercase usernames (max 100).

`accounts.json` envelope:

```json
{
  "version": 2,
  "updatedAt": "2026-12-27T00:00:00.000Z",
  "count": 1,
  "accounts": [],
  "userReports": [],
  "deletedUsernames": {},
  "bugReports": [],
  "suggestions": []
}
```

### Competitive State (`uli_competitive_kv['state']` and `competitive/state.json`)

```json
{
  "charts": {},
  "mods": {},
  "scores": [],
  "comments": [],
  "reports": []
}
```

#### `charts[chartHash]`
- `chartHash` (`string`): 64-char lowercase hex `SHA-256` of canonical chart JSON.
- `song` (`string`): display song name.
- `difficulty` (`string`): difficulty label.
- `keys` (`number`): base key count.
- `lengthMs` (`number`): max `timeMs + sustainMs`.
- `mirrorUrl` (`string`): validated download URL (`""` if none).
- `audioHash` (`string`): optional audio hash.
- `uploadedBy` (`string`): uploader username.
- `createdAt` (`number`): epoch ms.
- `fairness` (`object`, optional): result of `evaluateChartFairness()`.

#### `mods[mirrorUrl]`
- `mirrorUrl` (`string`): normalized mod download URL.
- `hashes` (`string[]`): up to 300 `chartHash` entries linked to this mod.
- `updatedAt` (`number`): epoch ms.

#### `scores[]` entry
```json
{
  "id": "uuid-v4",
  "chartHash": "<64-hex-sha256>",
  "song": "Song Name",
  "difficulty": "Hard",
  "player": "PlayerOne",
  "playerLower": "playerone",
  "score": 125000,
  "accuracy": 0.985,
  "misses": 2,
  "sicks": 310,
  "goods": 15,
  "bads": 1,
  "shits": 0,
  "maxCombo": 210,
  "points": 42,
  "rawPoints": 42,
  "ranked": true,
  "playbackRate": 1.0,
  "keys": 4,
  "portkeys": "Off",
  "opponentMode": false,
  "modUrl": "",
  "audioHash": "",
  "verdict": "ok",
  "flags": [],
  "fairnessVerdict": "ok",
  "fairnessReasons": [],
  "fpMultiplier": 1.0,
  "hasReplay": true,
  "submittedAt": 1735200000000
}
```

Key invariants:
- `accuracy` is stored as a `0.0..1.0` ratio (not `0..100`).
- Global FP leaderboard totals sum each player's **single highest ranked `points`** per `chartHash` (duplicates on the same `chartHash` never stack).
- `ranked` is `false` when fairness rejects the chart or no valid `mirrorUrl` exists (unless `chartHash` is in `online_server/baseCharts.json`). Custom backends may apply their own per-chart overrides in their store.
- `id` must match UUID/hex-dash characters (`[a-f0-9-]`) so replay lookup works.

#### `comments[]` entry
`{ id, targetType, targetId, author, authorLower, text, createdAt }` (`text` max 400 chars).

#### `reports[]` entry
`{ id, targetType, targetId, reporter, reporterLower, reason, status, createdAt, resolvedBy, resolvedAt }`.

### Canonical Chart (`charts/<chartHash>.json`)

Exact format and hashing rules are defined in [COMPETITIVE_PROTOCOL.md](COMPETITIVE_PROTOCOL.md#1-canonical-chart-hash-sha-256).

### Replay Blob (`replays/<scoreId>.json.gz`)

Gzip-compressed UTF-8 JSON containing the submission payload plus server-verified fields:
- `chart_hash`: 64-char lowercase hex `SHA-256`.
- `player`: display username.
- `verified_stats`: `{ score, accuracy, misses, sicks, goods, bads, shits, maxCombo, points, rawPoints, playbackRate, effectiveKeys }`.
- `verdict`: replay validator verdict string.
- `ranked`: boolean.
- `canonical_chart` and `chart` are stripped from the stored replay blob to avoid duplication.

## 6. Importing External Data Safely

When writing an importer or migrating records from another database:

1. **Always recompute `chartHash` from original chart JSON** using `canonicalizeChart()` + `computeChartHash()` in `online_server/competitive.js`. Never reuse MD5 or other foreign chart hashes as `chartHash`.
2. **Store canonical JSON** for every imported chart in `uli_competitive_charts` and/or `${DATA_DIR}/competitive/charts/<chartHash>.json`.
3. **Use `0.0..1.0` for `accuracy`** and valid UUID v4 strings for `scores[].id`.
4. **Compute `points` deterministically** from the formula in `COMPETITIVE_PROTOCOL.md` (or via `resimulateReplay()` when raw input timelines exist). Keep `ranked: false` for scores without verifiable mirror URLs or valid canonical charts.
5. **Never forge passwords** for imported accounts lacking scrypt credentials. Either hash a real user-chosen password with `scrypt$<salt>$<hash>` or keep accounts out of `uli_accounts` until users register/claim them.
6. **Restart the server (or stop it before editing disk JSON)** so the in-memory `state` and `accounts` maps reload cleanly and do not overwrite imported files on the next flush.
