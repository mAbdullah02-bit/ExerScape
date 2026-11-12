using ExerScape.Sensors;
using UnityEngine;

namespace ExerScape.Session
{
    /// <summary>
    /// Moves the XR Origin with the rider's real pedalling.
    /// - Speed comes from the sensor, smoothed with acceleration limits so the
    ///   view never jumps (comfort + "avoid unrealistic speed changes").
    /// - Brake = strong deceleration; no pedalling = gentle coasting.
    /// - With a RoutePath: follows the road, steering shifts you across the lane.
    ///   Without one: free-roam yaw steering.
    /// </summary>
    public class BikeMovementController : MonoBehaviour
    {
        public SensorHub sensors;
        [Tooltip("Usually the XR Origin. Its yaw/position are driven by this script.")]
        public Transform rig;
        public RoutePath route;

        [Header("Feel")]
        public float maxAcceleration = 2.5f;   // m/s²
        public float brakeDeceleration = 6f;   // m/s²
        public float coastDeceleration = 0.4f; // m/s²
        public float lateralSteerGain = 0.06f; // lane shift per (deg · m/s) · s
        public float freeRoamTurnRate = 1.2f;  // deg/s per steering degree at 5 m/s
        public float eyeHeightOffset = 0f;

        public float SpeedMps { get; private set; }
        public float DistanceMeters { get; private set; }
        /// <summary>Road slope (rise/run) under the rider, used by the simulator.</summary>
        public float CurrentGrade { get; private set; }
        public bool Moving { get; set; }

        float _along, _lateral;

        public void ResetRide()
        {
            SpeedMps = 0f; DistanceMeters = 0f; _along = 0f; _lateral = 0f;
            if (route != null) Place();
        }

        void Update()
        {
            if (!Moving || sensors == null || rig == null) return;
            float dt = Time.deltaTime;
            var f = sensors.Current;

            float target = sensors.BikeConnected ? f.speedKmh / 3.6f : 0f;
            float limit;
            if (f.brake) { target = 0f; limit = brakeDeceleration; }
            else if (target < SpeedMps && f.cadenceRpm < 1f) limit = coastDeceleration;
            else limit = maxAcceleration;
            SpeedMps = Mathf.MoveTowards(SpeedMps, target, limit * dt);

            float step = SpeedMps * dt;
            DistanceMeters += step;

            if (route != null && route.Length > 0f)
            {
                _along += step;
                _lateral = Mathf.Clamp(_lateral + f.steeringDeg * SpeedMps * lateralSteerGain * dt,
                    -route.roadHalfWidth, route.roadHalfWidth);
                Place();
            }
            else
            {
                float yaw = f.steeringDeg * freeRoamTurnRate * (SpeedMps / 5f) * dt;
                rig.Rotate(0f, yaw, 0f, Space.World);
                rig.position += rig.forward * step;
                CurrentGrade = 0f;
            }
        }

        void Place()
        {
            route.Evaluate(_along, out var pos, out var fwd);
            var flat = new Vector3(fwd.x, 0f, fwd.z);
            if (flat.sqrMagnitude < 1e-6f) flat = rig.forward;
            var right = Vector3.Cross(Vector3.up, flat.normalized);
            rig.position = pos + right * _lateral + Vector3.up * eyeHeightOffset;
            rig.rotation = Quaternion.LookRotation(flat.normalized, Vector3.up);
            CurrentGrade = flat.magnitude > 0f ? fwd.y / flat.magnitude : 0f;
        }
    }
}
