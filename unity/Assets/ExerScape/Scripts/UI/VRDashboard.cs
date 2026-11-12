using ExerScape.Backend;
using ExerScape.Data;
using ExerScape.ML;
using ExerScape.Sensors;
using ExerScape.Session;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace ExerScape.UI
{
    /// <summary>
    /// Live ride HUD on a world-space canvas (keep it low and to the side so
    /// it doesn't block the view). Refreshes 5x per second.
    /// </summary>
    public class VRDashboard : MonoBehaviour
    {
        [Header("Sources")]
        public SensorHub sensors;
        public SessionRecorder recorder;
        public IntensityInferenceRunner inference;
        public BikeMovementController movement;
        public SessionSyncService sync;

        [Header("Texts")]
        public TMP_Text speedText;
        public TMP_Text distanceText;
        public TMP_Text durationText;
        public TMP_Text heartRateText;
        public TMP_Text cadenceText;
        public TMP_Text intensityText;
        public TMP_Text statusText;

        [Header("Intensity indicator")]
        public Image intensityBackground;
        public Color unknownColor = new Color(0.43f, 0.49f, 0.58f);

        float _timer;

        void Update()
        {
            _timer += Time.deltaTime;
            if (_timer < 0.2f) return;
            _timer = 0f;

            var f = sensors != null ? sensors.Current : default;
            float speed = movement != null ? movement.SpeedMps * 3.6f : f.speedKmh;

            Set(speedText, speed.ToString("0.0") + " <size=60%>km/h</size>");
            Set(cadenceText, sensors != null && sensors.BikeConnected ? Mathf.RoundToInt(f.cadenceRpm) + " <size=60%>rpm</size>" : "--");
            Set(heartRateText, f.HasHeartRate ? Mathf.RoundToInt(f.heartRateBpm) + " <size=60%>bpm</size>" : "<size=60%>HR sensor disconnected</size>");

            if (recorder != null)
            {
                Set(distanceText, recorder.DistanceKm.ToString("0.00") + " <size=60%>km</size>");
                int s = Mathf.FloorToInt(recorder.ActiveSeconds);
                Set(durationText, (s / 3600 > 0 ? (s / 3600) + ":" : "") + ((s / 60) % 60).ToString("00") + ":" + (s % 60).ToString("00"));
            }

            if (inference != null)
            {
                var level = inference.Current;
                string label;
                switch (inference.Status)
                {
                    case InferenceStatus.Ok: label = level.HasValue ? level.Value.ToString().ToUpper() : "--"; break;
                    case InferenceStatus.WaitingForHeartRate: label = "WAITING FOR HR"; break;
                    case InferenceStatus.NoBikeSignal: label = "NO BIKE SIGNAL"; break;
                    default: label = "--"; break;
                }
                Set(intensityText, label);
                if (intensityBackground != null)
                    intensityBackground.color = level.HasValue && inference.Status == InferenceStatus.Ok
                        ? level.Value.ToColor() : unknownColor;
            }

            if (statusText != null)
            {
                string bike = sensors == null ? "-" : sensors.BikeConnected ? "Bike ✓" : "Bike ✗";
                string hr = sensors == null ? "" : sensors.HeartRateConnected ? "HR ✓" : "HR ✗";
                string net = Application.internetReachability == NetworkReachability.NotReachable ? "Offline" : "Online";
                string q = sync != null && sync.PendingCount > 0 ? "  •  " + sync.PendingCount + " ride(s) to sync" : "";
                statusText.text = bike + "   " + hr + "   " + net + q;
            }
        }

        static void Set(TMP_Text t, string v) { if (t != null) t.text = v; }
    }
}
