using UnityEngine;

namespace ExerScape.Core
{
    /// <summary>
    /// Project-wide settings. Create one via
    /// Assets > Create > ExerScape > Config and assign it to ExerScapeApp.
    /// </summary>
    [CreateAssetMenu(menuName = "ExerScape/Config", fileName = "ExerScapeConfig")]
    public class ExerScapeConfig : ScriptableObject
    {
        [Header("Firebase (REST)")]
        [Tooltip("Web API key of the Firebase project (Project settings > General). Not a secret: access is enforced by Firebase Auth + firestore.rules.")]
        public string firebaseApiKey = "AIzaSyAFWmIXM4nXcg8uTgEBOAm2IVrydj-B2L8";
        public string firebaseProjectId = "exerscape-fyp-2026";

        [Header("Device")]
        public string deviceName = "Meta Quest 2";
        public string appVersion = "0.1.0";

        [Header("Sync")]
        [Tooltip("Seconds between automatic retries of queued uploads.")]
        public float syncRetryIntervalSec = 30f;
        [Tooltip("Upload raw 1 Hz telemetry (for training the ML model). Off saves bandwidth.")]
        public bool uploadTelemetry = true;
        [Tooltip("Rides shorter than this are not saved.")]
        public float minSessionSeconds = 30f;

        [Header("Rider (used by the heuristic intensity model)")]
        public int restingHeartRate = 62;
        public int maxHeartRate = 188;

        [Header("ML inference")]
        [Tooltip("Rolling window length. Evaluate 2 / 5 / 10 s as per the project plan.")]
        public float inferenceWindowSec = 5f;
        [Tooltip("How often a new prediction is produced.")]
        public float inferenceIntervalSec = 1f;
        [Tooltip("If false (spec default) no intensity is shown while the HR strap is disconnected.")]
        public bool classifyWithoutHeartRate = false;

        [Header("Sensors")]
        [Tooltip("UDP port the ESP32 broadcasts sensor packets to.")]
        public int esp32UdpPort = 4210;
        [Tooltip("Bike shown as disconnected after this many seconds without data.")]
        public float sensorTimeoutSec = 2f;
    }
}
