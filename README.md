# ExerScape

VR cycling fitness system: a real bike + ESP32 sensors → Meta Quest 2 (Unity) with on-device
intensity classification → Firebase → Flutter companion app.

```
ESP32 (+ BLE HR strap) ──UDP/Wi-Fi──► Quest 2 Unity app ──REST──► Firebase Auth + Firestore ◄── Flutter app
  firmware/                            unity/                       firestore.rules               lib/
```

| Folder | What |
|---|---|
| `lib/` | Flutter companion app (Android / iOS) |
| `unity/` | Unity scripts for the Quest app + setup guide (`unity/README.md`) |
| `firmware/` | ESP32 bike-sensor firmware |
| `docs/DATA_CONTRACT.md` | Firestore schema shared by Unity and Flutter (**read this first**) |
| `docs/HARDWARE_PROTOCOL.md` | ESP32 ↔ Quest packet format and wiring |
| `tool/` | CLI that simulates the headset uploading rides, plus a rules checker |
| `firestore.rules` | Security rules (deployed) |

## Flutter app

```bash
flutter pub get
flutter run                                         # Firebase backend (project exerscape-fyp-2026)
flutter run --dart-define=EXERSCAPE_BACKEND=mock    # fully offline, generated demo data
                                                    #   login: demo@exerscape.app / demo123
flutter test && flutter analyze
```

> Windows: building plugins needs **Developer Mode** (`start ms-settings:developers`).

### Architecture

```
lib/
  core/          colors, text styles, dimensions, strings, config, router, theme, formatters
  models/        pure-Dart models with Firestore (de)serialization
  repositories/  AuthRepository + UserDataRepository interfaces
     firebase/   Firebase Auth + Cloud Firestore implementations
     mock/       in-memory implementations (offline demo, tests)
  services/      AnalyticsService, AchievementService, SessionGenerator, IntensityHeuristic
  providers/     AuthProvider (sign-in state), AppProvider (user data, derived stats)
  screens/       one folder per feature
  widgets/       reusable components, one per file (common/, charts/, session/, home/, goals/, ...)
```

* Firestore is the single source of truth for rides; every statistic (weekly progress, goals,
  analytics, lifetime totals, achievements) is derived from session summaries in `services/`,
  so numbers can't drift out of sync.
* Offline-first: Firestore persistence is enabled, so history, analytics and goals work without
  internet and writes sync later.
* **Demo tools** (Profile → Demo tools): *Simulate a VR ride upload*, *Load sample history*,
  *Clear activity*. Disable with `--dart-define=EXERSCAPE_DEMO_TOOLS=false`.

## Firebase

* Project: `exerscape-fyp-2026` (Spark plan, Firestore location `nam5`).
* Auth: Email/Password. The same account signs in on the phone and the headset.
* Deploy rule changes: `firebase deploy --only firestore`.
* Config files: `lib/firebase_options.dart`, `android/app/google-services.json` (regenerate with
  `flutterfire configure --project=exerscape-fyp-2026`).

## Simulating the headset (no Unity needed)

```bash
# create an account (or omit --register) and upload one ride, checking idempotency
dart run tool/vr_sync_simulator.dart --email you@example.com --password secret123 --register --verify
dart run tool/vr_sync_simulator.dart --email you@example.com --password secret123 --count 5
dart run tool/vr_sync_simulator.dart --email ... --password ... --offline   # queue locally
dart run tool/vr_sync_simulator.dart --email ... --password ... --flush     # upload the queue
dart run tool/rules_check.dart --email ... --password ...                   # verify security rules
```

The rides appear in the phone app in real time.
