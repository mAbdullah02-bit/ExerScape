using System;
using ExerScape.Backend;
using ExerScape.Data;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace ExerScape.UI
{
    /// <summary>Post-ride results + live sync status.</summary>
    public class SessionSummaryPanel : MonoBehaviour
    {
        public TMP_Text titleText;
        public TMP_Text statsText;
        public TMP_Text syncText;
        public Button rideAgainButton;
        public Button chooseRouteButton;

        public event Action RideAgain, ChooseRoute;

        SessionSyncService _sync;

        void Awake()
        {
            rideAgainButton.onClick.AddListener(() => RideAgain?.Invoke());
            chooseRouteButton.onClick.AddListener(() => ChooseRoute?.Invoke());
        }

        public void Show(SessionSummaryDto s, SessionSyncService sync, bool signedIn)
        {
            gameObject.SetActive(true);
            _sync = sync;
            if (s == null)
            {
                titleText.text = "Ride too short";
                statsText.text = "Rides shorter than the minimum length are not saved.";
                syncText.text = "";
                return;
            }
            titleText.text = s.routeName + " complete!";
            var total = Mathf.Max(1, s.lowSec + s.mediumSec + s.highSec);
            statsText.text =
                $"Distance   {s.distanceKm:0.00} km\n" +
                $"Time       {s.durationSec / 60}:{s.durationSec % 60:00}\n" +
                $"Avg speed  {s.avgSpeedKmh:0.0} km/h   (max {s.maxSpeedKmh:0.0})\n" +
                $"Heart rate {(s.avgHeartRate.HasValue ? s.avgHeartRate + " bpm avg, " + s.maxHeartRate + " max" : "not connected")}\n" +
                $"Cadence    {s.avgCadenceRpm} rpm\n" +
                (s.lowSec + s.mediumSec + s.highSec > 0
                    ? $"Intensity  Low {100 * s.lowSec / total}%  •  Medium {100 * s.mediumSec / total}%  •  High {100 * s.highSec / total}%"
                    : "Intensity  not classified (no heart-rate data)");
            syncText.text = signedIn ? "Saving…" : "Saved on headset. Sign in to sync to your phone.";
        }

        void Update()
        {
            if (_sync == null || syncText == null || !gameObject.activeInHierarchy) return;
            if (_sync.IsSyncing) syncText.text = "Syncing to your phone…";
            else if (_sync.PendingCount == 0 && _sync.LastSyncUtc.HasValue) syncText.text = "✓ Synced. Open ExerScape on your phone.";
            else if (_sync.PendingCount > 0)
                syncText.text = "Saved on headset (" + _sync.PendingCount + " waiting). Will sync when online." +
                                (string.IsNullOrEmpty(_sync.LastError) ? "" : "\n<size=70%>" + _sync.LastError + "</size>");
        }
    }
}
