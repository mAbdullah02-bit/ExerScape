# ExerScape VR (Unity, Meta Quest 2)

Drop-in scripts for the Unity side of ExerScape. They implement the full ride lifecycle,
live dashboard, on-device intensity inference, offline-first storage, and Firebase sync
(same account and data as the Flutter app). The protocol is verified against the live Firebase
project with `tool/vr_sync_simulator.dart`.

```
Assets/ExerScape/Scripts/
  Core/      ExerScapeConfig (settings asset), ExerScapeApp (state machine / entry point)
  Data/      Shared models + route catalog (matches the Flutter app)
  Backend/   FirebaseAuthClient, FirestoreRestClient, LocalSessionStore, SessionSyncService
  Sensors/   ISensorSource, SimulatedSensorSource, Esp32UdpSensorSource, SensorHub
  ML/        IIntensityClassifier, HeuristicIntensityClassifier, IntensityInferenceRunner
  Session/   SessionRecorder, BikeMovementController, RoutePath
  UI/        VRDashboard, LoginPanel, RouteSelectMenu, SessionControlPanel, SessionSummaryPanel
```

## 1. Create the project

1. Unity Hub → install **Unity 6 LTS** (or 2022.3 LTS) with **Android Build Support** (OpenJDK + SDK/NDK).
2. New project → **3D (URP)** template (Unity 6 also has a *Mixed Reality / VR* template that pre-installs XR packages).
3. Copy this repository's `unity/Assets/ExerScape` folder into your project's `Assets/`.

## 2. Packages (Window → Package Manager)

| Package | Why |
|---|---|
| **XR Plugin Management** + **OpenXR** (enable *Meta Quest* feature group) or **Meta XR Core SDK** | Quest runtime |
| **XR Interaction Toolkit 3.x** + its *Starter Assets* sample | controllers, ray pointers, UI interaction |
| **Input System** | required by XRI (accept "enable new input backend" restart) |
| **TextMeshPro** (built into uGUI in Unity 6) | UI text |
| **Newtonsoft Json** (`com.unity.nuget.newtonsoft-json`) | REST payloads: *Add package by name…* |

## 3. Project settings

* **Build Settings** → Android → *Switch Platform*. Texture compression ASTC.
* **XR Plug-in Management** (Android tab) → OpenXR ✔ → *Meta Quest Support* feature ✔.
* **Player → Other**: Scripting backend **IL2CPP**, Target **ARM64**, Minimum API **29**,
  **Internet Access = Require**.
* For the ESP32 UDP receiver add `Assets/Plugins/Android/AndroidManifest.xml` permissions
  (or merge into your custom manifest):
  ```xml
  <uses-permission android:name="android.permission.INTERNET" />
  <uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />
  <uses-permission android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE" />
  ```
* System keyboard for login: with the Meta XR SDK tick *OVRManager → Quest Features → Requires System
  Keyboard*; with plain OpenXR import the XRI **Spatial Keyboard** sample and hook it to the input fields.

## 4. Scene setup (one scene for the December demo)

1. **XR Origin**: drag *XR Origin (XR Rig)* from XRI Starter Assets into the scene. Add *XR Interaction Manager* if missing.
   Remove/disable the locomotion providers (the bike moves you, not the thumbsticks).
2. **Event System** with **XR UI Input Module** (replace the Standalone Input Module).
3. **Config**: *Assets → Create → ExerScape → Config*. Defaults point to the `exerscape-fyp-2026` project.
4. **ExerScape** (empty GameObject) with these components:
   `ExerScapeApp`, `SensorHub`, `SimulatedSensorSource`, `Esp32UdpSensorSource`,
   `IntensityInferenceRunner`, `SessionRecorder`, `BikeMovementController`, `SessionSyncService`.
   Wire the references:
   * `SensorHub.simulated / esp32` → the two source components; `mode` = *Simulated* for the demo.
   * `IntensityInferenceRunner.sensors`, `SessionRecorder.sensors/inference/movement`,
     `BikeMovementController.sensors` → `SensorHub` etc.
   * `BikeMovementController.rig` → **XR Origin**; `route` → your `RoutePath` (below).
   * `SimulatedSensorSource.terrain` → `BikeMovementController` (climbs feel harder).
   * Optional controller input on `SimulatedSensorSource`: `effortAxis` / `steerAxis` →
     *XRI Right/Thumbstick* (Vector2), `brakeAction` → *XRI Right/Select*.
5. **Route**: empty GameObject `Route` + `RoutePath`, with child empties placed along your road
   (orange gizmo line shows the spline). Set `roadHalfWidth` to half the road width.
6. **UI**: World-space Canvases (scale ≈ 0.001, ~1.5 m in front of the rider), each with
   **Tracked Device Graphic Raycaster**:
   * `LoginPanel`: 2 × TMP_InputField, Sign in button, "Ride without account" button, status text.
   * `RouteSelectMenu`: a Vertical Layout container + a button prefab (Button + TMP_Text).
   * `SessionControlPanel`: Start / Pause / Resume / End buttons, route text, sensor-check text,
     optional `pauseToggleAction` → *XRI Left/Menu*.
   * `VRDashboard`: texts for speed, distance, duration, HR, cadence, intensity (+ background Image),
     status line. Parent it to the XR Origin, low and slightly to the side so it rides along.
   * `SessionSummaryPanel`: title, stats, sync text, Ride again / Choose route buttons.
   Assign all panels on `ExerScapeApp`.
7. Environment: build one complete route first (Unity Asset Store terrain/road packs), then add others.
   The route ids must stay as in `RouteCatalog` so the phone app shows the right name and thumbnail.

## 5. Test without a headset

Press Play in the editor (XR Device Simulator from XRI samples, or just the Game view):
`W/S` effort, `A/D` steer, `Space` brake, `H` toggles the HR strap. End the ride and it appears
in the phone app within seconds (watch the Console for `[ExerScape]` logs).

## 6. Build to Quest

Enable Developer Mode on the Quest (Meta Horizon app), connect USB, *Build And Run*. After installing,
the headset runs standalone: no PC needed while riding. Rides recorded offline are kept in
`persistentDataPath/pending_sessions` and upload automatically when Wi-Fi returns.

## Plugging in the trained model

Implement `IIntensityClassifier` and call `inference.SetClassifier(new MyModel())` in `ExerScapeApp.Awake`.
The runner already computes the features from the plan: mean speed / cadence / HR, their deltas and
standard deviation over the rolling window, and `heartRateCoverage`. Two practical routes:

* **Pure C#, no runtime (recommended for Random Forest / SVM):** export the scikit-learn model with
  [`m2cgen`](https://github.com/BayesWitnesses/m2cgen) (`m2cgen.export_to_c_sharp(model)`), paste the
  generated `Score(double[] input)` into your classifier and map the arg-max to Low/Medium/High.
* **ONNX:** export with `skl2onnx` and run it with Unity **Inference Engine / Sentis**.

Use `inference.LastLatencyMs` for the "inference latency" metric on real Quest hardware. Raw 1 Hz
telemetry (with the heuristic's labels) is uploaded to `sessions/{id}/telemetry` to help build a
dataset from your own rides.
