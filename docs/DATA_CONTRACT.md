# ExerScape data contract (Firestore, schema v1)

The **Unity VR app writes** rides; the **Flutter app reads** them. Both must
follow this document. Security rules (`firestore.rules`) enforce the
important parts. If you change a field, change it here, in
`lib/models/*`, in `unity/.../Data/ExerScapeModels.cs`, and in the rules.

Firebase project: `exerscape-fyp-2026` · Auth: Email/Password (same account on phone and headset).

## Layout

```
users/{uid}                                   profile + preferences      (phone)
users/{uid}/sessions/{sessionId}              ride summary               (VR, demo tools)
users/{uid}/sessions/{sessionId}/details/series   chart data            (VR, demo tools)
users/{uid}/sessions/{sessionId}/telemetry/{000..} raw 1 Hz samples      (VR, optional)
users/{uid}/goals/{period}_{type}             goals                      (phone)
users/{uid}/achievements/{achievementId}      unlock records             (phone)
users/{uid}/notifications/{notificationId}    in-app notifications       (VR + phone)
users/{uid}/devices/{deviceId}                headset heartbeat          (VR)
users/{uid}/weights/{entryId}                 weight log                 (phone)
users/{uid}/media/avatar                      profile photo              (phone)
```

Every document lives under its owner's `uid`; users can only read and write their own data.

## Idempotency rules (no duplicates, ever)

* `sessionId` is a **20-character random id generated on the headset** when the ride starts.
  Uploads are full-document *replaces* at `sessions/{sessionId}`, so retrying a failed or
  offline upload can never create a second copy. Rules enforce `sessionId == document id`.
* Notifications use deterministic ids: `session_{sessionId}`,
  `goal_{goalId}_{periodStartYYYYMMDD}`, `achievement_{id}`. The headset creates them with
  the precondition `currentDocument.exists = false`, so a retry never resets `read`.
* Achievement unlock dates are the end time of the qualifying ride, so every device computes the same result.

## `users/{uid}`

| field | type | notes |
|---|---|---|
| firstName, lastName, email | string | |
| avatarInitials | string ≤ 2 | |
| avatarStyle | int 0–3 | gradient index |
| preferences.unit | `"metric"` \| `"imperial"` | |
| preferences.alertsEnabled | bool | in-app banners |
| heightCm | number 50–260 **or null** | for BMI |
| weightGoal | map **or null** | `{startKg, targetKg (20–400), startedAt}`; progress = (start − current) / (start − target) |
| createdAt, updatedAt | timestamp | server time |

Lifetime totals are **not stored**: the app derives them from sessions.

## `sessions/{sessionId}` (summary)

| field | type | notes |
|---|---|---|
| schemaVersion | int | `1` |
| sessionId | string | == document id |
| routeId | string | see route catalog |
| routeName | string | display name |
| routeType | `"mountain"` \| `"forest"` \| `"road"` \| `"city"` | |
| startedAt / endedAt | timestamp | `endedAt - startedAt` includes pauses |
| durationSec | int | **active** riding time (pauses excluded) |
| distanceKm | double | |
| avgSpeedKmh / maxSpeedKmh | double | avg = distance / active time |
| avgHeartRate / maxHeartRate | int **or null** | `null` = strap not connected (never 0) |
| avgCadenceRpm / maxCadenceRpm | int | |
| intensitySeconds | map `{low, medium, high}` of int | seconds per ML class; seconds without HR are *not* classified, so the sum can be < durationSec |
| dominantIntensity | `"low"` \| `"medium"` \| `"high"` | |
| source | `"vr"` \| `"simulator"` \| `"demo"` | simulator = Quest with simulated sensors |
| deviceName | string | |
| syncedAt | timestamp | upload time |

## `sessions/{id}/details/series` (charts)

Parallel arrays of equal length, downsampled to ≤ 120 points:

```json
{
  "durationSec": 2538,
  "t":         [0, 22, 44, ...],      // elapsed seconds
  "speed":     [0.0, 18.2, 24.1, ...],// km/h
  "heartRate": [0, 112, 131, ...],    // bpm, 0 = no reading
  "cadence":   [0, 71, 80, ...],      // rpm
  "intensitySegments": [ {"startSec": 0, "endSec": 640, "level": "low"}, ... ]
}
```

Segments shorter than 30 s are merged into the previous one. Gaps without HR have no segment.

## `sessions/{id}/telemetry/{000,001,...}` (ML training data, optional)

Chunks of 300 samples (5 min at 1 Hz), parallel arrays:
`t, speed, cadence, heartRate (0 = none), steering, brake (bool), intensity (-1 = unclassified, 0/1/2)`.
The phone app never reads these; they exist to build a labelled dataset from real rides.

## `goals/{period}_{type}`

`type`: `distance` (km) | `rides` (count) | `activeTime` (hours) · `period`: `weekly` | `monthly` · `target`: number > 0.
Progress is computed from sessions in the current period (week starts Monday).

## `achievements/{id}`  → `{ earnedAt: timestamp }`

Catalog and rules: `lib/services/achievement_service.dart`.

## `notifications/{id}`

`type` (`session|goal|achievement|system`), `title`, `body`, `read` (bool), `createdAt`, `sessionId?`.
After creation only `read` may change (rules).

## `weights/{entryId}`

`{ kg: number 20–400, recordedAt: timestamp }`, no other fields. Always kg; the app converts to lb
for imperial users. BMI = latest `kg` / (`heightCm` / 100)², using WHO categories
(< 18.5 underweight, 18.5–24.9 healthy, 25–29.9 overweight, ≥ 30 obese).

## `media/avatar` (profile photo)

`{ image: bytes (< 700 KB), contentType: "image/jpeg" | "image/png", updatedAt }`.
The phone resizes photos to ≤ 384 px JPEG before upload. Stored in Firestore instead of Cloud Storage
because Storage requires the Blaze (pay-as-you-go) plan for new projects. To move to Storage later,
upload to `avatars/{uid}.jpg` and store its URL in the profile instead.

## `devices/{deviceId}` (headset heartbeat)

`name`, `appVersion`, `lastSyncAt` (timestamp), `pendingUploads` (int). The phone shows the headset
as *Online* if `lastSyncAt` is < 15 min old.

## Route catalog (shared ids)

| routeId | name | type |
|---|---|---|
| alpine_valley | Alpine Valley | mountain |
| summit_climb | Summit Climb | mountain |
| forest_trail | Forest Trail | forest |
| countryside_road | Countryside Road | road |
| coastal_highway | Coastal Highway | road |
| city_circuit | City Circuit | city |

## Intensity heuristic (until the trained model ships)

Heart-rate reserve `hrr = (hr - rest) / (max - rest)` with rest = 62, max = 188:
`hrr ≥ 0.75 → high`, `≥ 0.55 → medium`, else `low`. Rolling window, default 5 s, every 1 s.
No HR → **not classified** (UI shows "waiting for HR"). Implemented identically in
`lib/services/intensity_heuristic.dart` and `HeuristicIntensityClassifier.cs`.

## REST upload sequence (what the headset does)

1. `POST identitytoolkit…/accounts:signInWithPassword` → idToken + refreshToken (refresh via `securetoken…/token`).
2. `POST firestore…/documents:commit` with two `update` writes: summary + `details/series`.
3. *(optional)* commit telemetry chunks.
4. commit `notifications/session_{id}` with `currentDocument.exists=false` (409 = already there → fine).
5. commit `devices/{deviceId}` heartbeat.
6. Delete the local queued file only after step 2 succeeded.

`tool/vr_sync_simulator.dart` performs this exact sequence and is the reference implementation.
