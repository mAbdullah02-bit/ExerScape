using System;
using System.Collections.Generic;
using ExerScape.Core;
using ExerScape.Data;
using ExerScape.ML;
using ExerScape.Sensors;
using UnityEngine;

namespace ExerScape.Session
{
    public enum SessionState { Idle, Recording, Paused, Finished }

    /// <summary>
    /// Owns the ride lifecycle (start / pause / resume / end) and records
    /// everything locally. On End it builds the Firestore summary + chart
    /// details + 1 Hz telemetry, exactly as documented in docs/DATA_CONTRACT.md.
    /// Works fully offline; uploading is SessionSyncService's job.
    /// </summary>
    public class SessionRecorder : MonoBehaviour
    {
        public SensorHub sensors;
        public IntensityInferenceRunner inference;
        public BikeMovementController movement;

        public const int ChartPoints = 120;
        const int MinSegmentSec = 30;
        const string IdChars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";

        ExerScapeConfig _cfg;
        VrRoute _route;
        string _sessionId;
        DateTime _startedUtc;
        float _sampleTimer;

        // Running stats
        double _distanceKm, _hrWeighted, _hrSeconds, _cadWeighted, _cadSeconds;
        float _maxSpeed, _maxHr, _maxCad;
        readonly double[] _zoneSeconds = new double[3];
        readonly List<TelemetrySample> _samples = new List<TelemetrySample>();

        public SessionState State { get; private set; } = SessionState.Idle;
        public float ActiveSeconds { get; private set; }
        public double DistanceKm => _distanceKm;
        public VrRoute Route => _route;
        public event Action<SessionState> StateChanged;

        public void Init(ExerScapeConfig cfg) => _cfg = cfg;

        public void StartSession(VrRoute route)
        {
            _route = route;
            _sessionId = NewId();
            _startedUtc = DateTime.UtcNow;
            ActiveSeconds = 0f; _sampleTimer = 0f;
            _distanceKm = _hrWeighted = _hrSeconds = _cadWeighted = _cadSeconds = 0;
            _maxSpeed = _maxHr = _maxCad = 0f;
            Array.Clear(_zoneSeconds, 0, 3);
            _samples.Clear();

            movement?.ResetRide();
            if (movement != null) movement.Moving = true;
            inference?.Begin();
            SetState(SessionState.Recording);
        }

        public void Pause()
        {
            if (State != SessionState.Recording) return;
            if (movement != null) movement.Moving = false;
            inference?.Pause();
            SetState(SessionState.Paused);
        }

        public void Resume()
        {
            if (State != SessionState.Paused) return;
            if (movement != null) movement.Moving = true;
            inference?.Resume();
            SetState(SessionState.Recording);
        }

        /// <summary>Stops the ride. Returns null if it was too short to keep.</summary>
        public PendingUpload EndSession(bool simulatedSensors)
        {
            if (State == SessionState.Idle || State == SessionState.Finished) return null;
            if (movement != null) movement.Moving = false;
            inference?.End();
            SetState(SessionState.Finished);

            if (ActiveSeconds < _cfg.minSessionSeconds) return null;
            return Build(simulatedSensors);
        }

        void Update()
        {
            if (State != SessionState.Recording) return;
            float dt = Time.deltaTime;
            ActiveSeconds += dt;
            var f = sensors.Current;

            // Prefer the smoothed in-world speed so distance matches what the rider saw.
            float speed = movement != null ? movement.SpeedMps * 3.6f : f.speedKmh;
            _distanceKm += speed / 3600.0 * dt;
            _maxSpeed = Mathf.Max(_maxSpeed, speed);

            if (f.HasHeartRate) { _hrWeighted += f.heartRateBpm * dt; _hrSeconds += dt; _maxHr = Mathf.Max(_maxHr, f.heartRateBpm); }
            if (f.cadenceRpm > 0f) { _cadWeighted += f.cadenceRpm * dt; _cadSeconds += dt; _maxCad = Mathf.Max(_maxCad, f.cadenceRpm); }

            var level = inference != null ? inference.Current : null;
            if (level.HasValue) _zoneSeconds[(int)level.Value] += dt;

            _sampleTimer += dt;
            if (_sampleTimer >= 1f)
            {
                _sampleTimer -= 1f;
                _samples.Add(new TelemetrySample
                {
                    t = Mathf.Round(ActiveSeconds),
                    speed = Round1(speed),
                    cadence = Mathf.Round(f.cadenceRpm),
                    hr = f.HasHeartRate ? Mathf.RoundToInt(f.heartRateBpm) : 0,
                    steer = Round1(f.steeringDeg),
                    brake = f.brake,
                    intensity = level.HasValue ? (int)level.Value : -1,
                });
            }
        }

        PendingUpload Build(bool simulated)
        {
            int duration = Mathf.RoundToInt(ActiveSeconds);
            int low = (int)Math.Round(_zoneSeconds[0]), med = (int)Math.Round(_zoneSeconds[1]), high = (int)Math.Round(_zoneSeconds[2]);
            var dominant = high >= med && high >= low && high > 0 ? IntensityLevel.High
                : med >= low && med > 0 ? IntensityLevel.Medium : IntensityLevel.Low;

            var summary = new SessionSummaryDto
            {
                sessionId = _sessionId,
                routeId = _route.id,
                routeName = _route.name,
                routeType = _route.type.ToWire(),
                startedAt = _startedUtc,
                // endedAt - startedAt includes pauses; durationSec is active time only.
                endedAt = DateTime.UtcNow,
                durationSec = duration,
                distanceKm = Math.Round(_distanceKm, 2),
                avgSpeedKmh = duration > 0 ? Math.Round(_distanceKm / (duration / 3600.0), 1) : 0,
                maxSpeedKmh = Math.Round(_maxSpeed, 1),
                avgHeartRate = _hrSeconds > 0 ? (int?)Math.Round(_hrWeighted / _hrSeconds) : null,
                maxHeartRate = _maxHr > 0 ? (int?)Mathf.RoundToInt(_maxHr) : null,
                avgCadenceRpm = _cadSeconds > 0 ? (int)Math.Round(_cadWeighted / _cadSeconds) : 0,
                maxCadenceRpm = Mathf.RoundToInt(_maxCad),
                lowSec = low, mediumSec = med, highSec = high,
                dominantIntensity = dominant.ToWire(),
                source = simulated ? "simulator" : "vr",
                deviceName = _cfg.deviceName,
            };

            return new PendingUpload
            {
                summary = summary,
                details = BuildDetails(duration),
                telemetry = new List<TelemetrySample>(_samples),
            };
        }

        SessionDetailsDto BuildDetails(int duration)
        {
            var d = new SessionDetailsDto { durationSec = duration };
            int n = _samples.Count;
            if (n == 0) return d;

            // Downsample 1 Hz samples to <= ChartPoints by averaging buckets.
            int step = Mathf.Max(1, Mathf.CeilToInt(n / (float)ChartPoints));
            for (int i = 0; i < n; i += step)
            {
                int end = Mathf.Min(n, i + step);
                double sp = 0, cad = 0, hr = 0; int hrN = 0;
                for (int k = i; k < end; k++)
                {
                    sp += _samples[k].speed; cad += _samples[k].cadence;
                    if (_samples[k].hr > 0) { hr += _samples[k].hr; hrN++; }
                }
                int count = end - i;
                d.t.Add(_samples[i].t);
                d.speed.Add(Math.Round(sp / count, 1));
                d.cadence.Add((int)Math.Round(cad / count));
                d.heartRate.Add(hrN > 0 ? (int)Math.Round(hr / hrN) : 0);
            }

            // Merge per-second ML labels into segments, absorbing blips < 30 s.
            int segStart = 0;
            for (int t = 1; t <= n; t++)
            {
                if (t < n && _samples[t].intensity == _samples[segStart].intensity) continue;
                int label = _samples[segStart].intensity;
                if (label >= 0)
                {
                    var last = d.intensitySegments.Count > 0 ? d.intensitySegments[d.intensitySegments.Count - 1] : null;
                    string lvl = ((IntensityLevel)label).ToWire();
                    if (last != null && (last.level == lvl || t - segStart < MinSegmentSec) && last.endSec == segStart)
                        last.endSec = t;
                    else
                        d.intensitySegments.Add(new IntensitySegmentDto { startSec = segStart, endSec = t, level = lvl });
                }
                segStart = t;
            }
            return d;
        }

        void SetState(SessionState s)
        {
            State = s;
            StateChanged?.Invoke(s);
        }

        static float Round1(float v) => Mathf.Round(v * 10f) / 10f;

        static string NewId()
        {
            var rng = new System.Random();
            var c = new char[20];
            for (int i = 0; i < c.Length; i++) c[i] = IdChars[rng.Next(IdChars.Length)];
            return new string(c);
        }
    }
}
