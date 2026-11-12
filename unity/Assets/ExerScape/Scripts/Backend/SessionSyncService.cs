using System;
using System.Collections;
using System.Collections.Generic;
using System.Threading.Tasks;
using ExerScape.Core;
using ExerScape.Data;
using Newtonsoft.Json.Linq;
using UnityEngine;

namespace ExerScape.Backend
{
    /// <summary>
    /// Uploads queued rides to Firestore whenever the headset is online and
    /// signed in. Retries every <see cref="ExerScapeConfig.syncRetryIntervalSec"/>.
    ///
    /// Per ride (see docs/DATA_CONTRACT.md):
    ///   1. commit: sessions/{id} + sessions/{id}/details/series   (atomic, idempotent)
    ///   2. commit: sessions/{id}/telemetry/{chunk}                 (optional, ML data)
    ///   3. commit: notifications/session_{id}                      (create-only)
    ///   then delete the local file and write the device heartbeat.
    /// </summary>
    public class SessionSyncService : MonoBehaviour
    {
        public const int TelemetryChunkSize = 300; // 5 minutes at 1 Hz

        ExerScapeConfig _cfg;
        FirebaseAuthClient _auth;
        FirestoreRestClient _db;
        LocalSessionStore _store;
        bool _flushing;
        string _deviceId;

        public int PendingCount { get; private set; }
        public DateTime? LastSyncUtc { get; private set; }
        public string LastError { get; private set; }
        public bool IsSyncing => _flushing;

        /// <summary>Raised whenever pending count / sync state changes.</summary>
        public event Action StatusChanged;

        public void Init(ExerScapeConfig cfg, FirebaseAuthClient auth, FirestoreRestClient db, LocalSessionStore store)
        {
            _cfg = cfg; _auth = auth; _db = db; _store = store;
            _deviceId = PlayerPrefs.GetString("exs_device_id", "");
            if (string.IsNullOrEmpty(_deviceId))
            {
                _deviceId = "quest-" + Guid.NewGuid().ToString("N").Substring(0, 12);
                PlayerPrefs.SetString("exs_device_id", _deviceId);
                PlayerPrefs.Save();
            }
            PendingCount = _store.Count;
            _auth.SignedInChanged += signedIn => { if (signedIn) FlushSoon(); };
            StartCoroutine(RetryLoop());
        }

        /// <summary>Saves a finished ride locally first, then tries to upload it.</summary>
        public void Enqueue(PendingUpload upload)
        {
            upload.queuedAt = DateTime.UtcNow;
            _store.Save(upload);
            PendingCount = _store.Count;
            StatusChanged?.Invoke();
            FlushSoon();
        }

        public void FlushSoon() => _ = FlushAsync();

        IEnumerator RetryLoop()
        {
            var wait = new WaitForSecondsRealtime(_cfg.syncRetryIntervalSec);
            while (true)
            {
                yield return wait;
                if (PendingCount > 0) FlushSoon();
            }
        }

        public async Task FlushAsync()
        {
            if (_flushing || !_auth.IsSignedIn) return;
            if (Application.internetReachability == NetworkReachability.NotReachable) return;

            _flushing = true;
            StatusChanged?.Invoke();
            try
            {
                foreach (var item in _store.LoadAll())
                {
                    try
                    {
                        await Upload(item);
                        _store.Delete(item.summary.sessionId);
                        LastSyncUtc = DateTime.UtcNow;
                        LastError = null;
                    }
                    catch (BackendException e)
                    {
                        item.attempts++;
                        item.lastError = e.Message;
                        _store.Save(item);
                        LastError = e.Message;
                        Debug.LogWarning("[ExerScape] Upload failed (" + item.summary.sessionId + "): " + e.Message);
                        if (e.IsOffline || e.Status == 401) break; // retry later
                    }
                    PendingCount = _store.Count;
                    StatusChanged?.Invoke();
                }
                await Heartbeat();
            }
            catch (Exception e)
            {
                LastError = e.Message;
                Debug.LogWarning("[ExerScape] Sync error: " + e.Message);
            }
            finally
            {
                _flushing = false;
                PendingCount = _store.Count;
                StatusChanged?.Invoke();
            }
        }

        async Task Upload(PendingUpload item)
        {
            // Rides recorded before sign-in belong to whoever signs in on this headset.
            if (string.IsNullOrEmpty(item.uid)) item.uid = _auth.Uid;
            if (item.uid != _auth.Uid)
            {
                // Recorded by a different account: keep it until that user signs in again.
                throw new BackendException("Ride belongs to another account", 0, offline: false);
            }

            var id = item.summary.sessionId;
            var basePath = "users/" + item.uid + "/sessions/" + id;

            await _db.CommitAsync(new[]
            {
                _db.SetWrite(basePath, item.summary.ToFirestore()),
                _db.SetWrite(basePath + "/details/series", item.details.ToFirestore()),
            });

            if (_cfg.uploadTelemetry && item.telemetry != null && item.telemetry.Count > 0)
            {
                var writes = new List<JObject>();
                for (int start = 0, chunk = 0; start < item.telemetry.Count; start += TelemetryChunkSize, chunk++)
                {
                    var count = Math.Min(TelemetryChunkSize, item.telemetry.Count - start);
                    writes.Add(_db.SetWrite(basePath + "/telemetry/" + chunk.ToString("D3"),
                        TelemetryChunk(item.telemetry.GetRange(start, count))));
                }
                await _db.CommitAsync(writes);
            }

            try
            {
                var s = item.summary;
                await _db.CommitAsync(new[]
                {
                    _db.CreateWrite("users/" + item.uid + "/notifications/session_" + id, new Dictionary<string, object>
                    {
                        { "type", "session" },
                        { "title", "Ride synced from your headset" },
                        { "body", s.routeName + " • " + s.distanceKm.ToString("0.0") + " km in " + (s.durationSec / 60) + " min" },
                        { "read", false },
                        { "createdAt", DateTime.UtcNow },
                        { "sessionId", id },
                    }),
                });
            }
            catch (BackendException e) when (e.Status == 409 || e.Message.Contains("ALREADY_EXISTS"))
            {
                // Already notified on a previous attempt: keep the user's read state.
            }
        }

        static Dictionary<string, object> TelemetryChunk(List<TelemetrySample> samples)
        {
            var t = new List<double>(); var speed = new List<double>(); var cadence = new List<double>();
            var hr = new List<int>(); var steer = new List<double>(); var brake = new List<bool>();
            var intensity = new List<int>();
            foreach (var s in samples)
            {
                t.Add(s.t); speed.Add(s.speed); cadence.Add(s.cadence); hr.Add(s.hr);
                steer.Add(s.steer); brake.Add(s.brake); intensity.Add(s.intensity);
            }
            return new Dictionary<string, object>
            {
                { "t", t }, { "speed", speed }, { "cadence", cadence }, { "heartRate", hr },
                { "steering", steer }, { "brake", brake }, { "intensity", intensity },
            };
        }

        async Task Heartbeat()
        {
            if (!_auth.IsSignedIn) return;
            try
            {
                await _db.CommitAsync(new[]
                {
                    _db.SetWrite("users/" + _auth.Uid + "/devices/" + _deviceId, new Dictionary<string, object>
                    {
                        { "name", _cfg.deviceName },
                        { "appVersion", _cfg.appVersion },
                        { "lastSyncAt", DateTime.UtcNow },
                        { "pendingUploads", _store.Count },
                    }),
                });
            }
            catch (BackendException e)
            {
                Debug.Log("[ExerScape] Heartbeat skipped: " + e.Message);
            }
        }
    }
}
