using ExerScape.Data;
using UnityEngine;
using UnityEngine.InputSystem;

namespace ExerScape.Sensors
{
    /// <summary>
    /// Realistic simulated bike for the December demo (no hardware needed).
    /// Same dynamics as the phone's SessionGenerator: speed follows effort
    /// with a ~4 s lag, heart rate lags effort by ~25 s, cadence tracks effort.
    ///
    /// Controls (all optional):
    ///   effortAxis   (e.g. right thumbstick Y)  push harder / easier
    ///   steerAxis    (e.g. right thumbstick X)  steer
    ///   brakeAction  (e.g. right grip)          brake
    ///   Editor keyboard: W/S effort, A/D steer, Space brake, H toggle HR strap.
    /// </summary>
    public class SimulatedSensorSource : MonoBehaviour, ISensorSource
    {
        [Header("Rider")]
        [Range(0.2f, 1f)] public float baseEffort = 0.55f;
        public float baseSpeedKmh = 30f;
        public int restingHeartRate = 62;
        public int maxHeartRate = 188;

        [Header("Heart-rate strap")]
        public bool heartRateConnected = true;
        [Tooltip("Chance per minute that the strap drops out for ~20 s (tests the disconnected UI).")]
        [Range(0f, 1f)] public float dropoutChancePerMinute = 0.05f;

        [Header("Optional XR controller input")]
        public InputActionReference effortAxis;
        public InputActionReference steerAxis;
        public InputActionReference brakeAction;

        [Tooltip("Optional: reads terrain slope so climbs feel harder.")]
        public Session.BikeMovementController terrain;

        float _speed, _hr, _effort, _dropoutUntil;
        bool _running;
        SensorFrame _latest;

        public string DisplayName => "Simulated bike";
        public bool IsConnected => _running;
        public bool HasHeartRate => _running && heartRateConnected && Time.time >= _dropoutUntil;
        public SensorFrame Latest => _latest;

        public void Begin()
        {
            _running = true;
            _hr = restingHeartRate + 15;
            _effort = baseEffort;
            Enable(effortAxis); Enable(steerAxis); Enable(brakeAction);
        }

        public void End() => _running = false;

        static void Enable(InputActionReference a) { if (a != null) a.action.Enable(); }

        void Update()
        {
            if (!_running) return;
            float dt = Time.deltaTime;

            // --- Inputs ---
            float effortInput = effortAxis != null ? effortAxis.action.ReadValue<Vector2>().y : 0f;
            float steer = steerAxis != null ? steerAxis.action.ReadValue<Vector2>().x : 0f;
            bool brake = brakeAction != null && brakeAction.action.IsPressed();
            var kb = Keyboard.current;
            if (kb != null)
            {
                if (kb.wKey.isPressed) effortInput = 1f;
                if (kb.sKey.isPressed) effortInput = -1f;
                if (kb.aKey.isPressed) steer = -1f;
                if (kb.dKey.isPressed) steer = 1f;
                if (kb.spaceKey.isPressed) brake = true;
                if (kb.hKey.wasPressedThisFrame) heartRateConnected = !heartRateConnected;
            }

            // --- Effort: drifts back to base, input pushes it, climbs add load ---
            float grade = terrain != null ? terrain.CurrentGrade : 0f;
            float target = Mathf.Clamp(baseEffort + effortInput * 0.4f + grade * 2.5f, 0.15f, 1f);
            _effort = Mathf.MoveTowards(_effort, target, dt * 0.25f);

            // --- Speed (km/h) ---
            float targetSpeed = brake ? 0f : Mathf.Max(0f, baseSpeedKmh * (0.55f + 0.6f * _effort) - grade * 120f);
            _speed += (targetSpeed - _speed) * Mathf.Clamp01(dt / (brake ? 1.2f : 4f));
            _speed = Mathf.Clamp(_speed + Random.Range(-0.3f, 0.3f) * dt, 0f, 60f);

            // --- Cadence (rpm) ---
            float cadence = brake || _speed < 1f ? 0f : 55f + _effort * 40f + Random.Range(-3f, 3f);

            // --- Heart rate (bpm), lags effort ---
            float hrTarget = restingHeartRate + (maxHeartRate - restingHeartRate) * (0.3f + 0.62f * _effort);
            _hr += (hrTarget - _hr) * Mathf.Clamp01(dt / 25f);

            // --- Random strap dropouts ---
            if (heartRateConnected && Time.time >= _dropoutUntil &&
                Random.value < dropoutChancePerMinute * dt / 60f)
                _dropoutUntil = Time.time + 20f;

            _latest = new SensorFrame
            {
                speedKmh = _speed,
                cadenceRpm = cadence,
                heartRateBpm = HasHeartRate ? Mathf.Round(_hr + Random.Range(-1f, 1f)) : 0f,
                steeringDeg = steer * 25f,
                brake = brake,
                tiltDeg = steer * 5f,
            };
        }
    }
}
