using System;
using System.Diagnostics;
using ExerScape.Core;
using ExerScape.Data;
using ExerScape.Sensors;
using UnityEngine;
using Debug = UnityEngine.Debug;

namespace ExerScape.ML
{
    public enum InferenceStatus { Idle, Ok, WaitingForHeartRate, NoBikeSignal }

    /// <summary>
    /// Runs the intensity model on-device: samples the SensorHub at 10 Hz into
    /// a ring buffer and classifies the last N seconds every interval.
    /// Also measures inference latency (an evaluation metric in the plan).
    /// </summary>
    public class IntensityInferenceRunner : MonoBehaviour
    {
        public SensorHub sensors;

        const float SampleHz = 10f;

        IIntensityClassifier _classifier;
        ExerScapeConfig _cfg;
        Sample[] _buffer;
        int _head, _count;
        float _sampleTimer, _inferTimer;
        bool _running;

        struct Sample { public float speed, cadence, hr; }

        public IntensityLevel? Current { get; private set; }
        public InferenceStatus Status { get; private set; } = InferenceStatus.Idle;
        public double LastLatencyMs { get; private set; }
        public string ModelName => _classifier?.Name ?? "-";

        public event Action<IntensityLevel?, InferenceStatus> IntensityChanged;

        public void Init(ExerScapeConfig cfg, IIntensityClassifier classifier = null)
        {
            _cfg = cfg;
            _classifier = classifier ?? new HeuristicIntensityClassifier(
                cfg.restingHeartRate, cfg.maxHeartRate, cfg.classifyWithoutHeartRate);
            _buffer = new Sample[Mathf.CeilToInt(cfg.inferenceWindowSec * SampleHz) + 1];
        }

        /// <summary>Swap in a trained model at runtime.</summary>
        public void SetClassifier(IIntensityClassifier classifier) => _classifier = classifier;

        public void Begin() { _running = true; _head = _count = 0; Set(null, InferenceStatus.Idle); }
        public void Pause() => _running = false;
        public void Resume() => _running = true;
        public void End() { _running = false; Set(null, InferenceStatus.Idle); }

        void Update()
        {
            if (!_running || _cfg == null || sensors == null) return;

            _sampleTimer += Time.deltaTime;
            while (_sampleTimer >= 1f / SampleHz)
            {
                _sampleTimer -= 1f / SampleHz;
                var f = sensors.Current;
                _buffer[_head] = new Sample { speed = f.speedKmh, cadence = f.cadenceRpm, hr = f.heartRateBpm };
                _head = (_head + 1) % _buffer.Length;
                _count = Mathf.Min(_count + 1, _buffer.Length);
            }

            _inferTimer += Time.deltaTime;
            if (_inferTimer < _cfg.inferenceIntervalSec) return;
            _inferTimer = 0f;

            if (!sensors.BikeConnected) { Set(null, InferenceStatus.NoBikeSignal); return; }

            var window = BuildWindow();
            var sw = Stopwatch.StartNew();
            var level = _classifier.Classify(window);
            sw.Stop();
            LastLatencyMs = sw.Elapsed.TotalMilliseconds;

            Set(level, level.HasValue ? InferenceStatus.Ok : InferenceStatus.WaitingForHeartRate);
        }

        FeatureWindow BuildWindow()
        {
            int n = _count;
            if (n == 0) return default;
            int start = (_head - n + _buffer.Length) % _buffer.Length;

            float sumS = 0, sumC = 0, sumH = 0, sqS = 0, sqC = 0, sqH = 0; int hrN = 0;
            for (int i = 0; i < n; i++)
            {
                var s = _buffer[(start + i) % _buffer.Length];
                sumS += s.speed; sqS += s.speed * s.speed;
                sumC += s.cadence; sqC += s.cadence * s.cadence;
                if (s.hr > 0) { sumH += s.hr; sqH += s.hr * s.hr; hrN++; }
            }
            var first = _buffer[start];
            var last = _buffer[(start + n - 1) % _buffer.Length];
            float meanS = sumS / n, meanC = sumC / n, meanH = hrN > 0 ? sumH / hrN : 0f;
            return new FeatureWindow
            {
                sampleCount = n,
                meanSpeed = meanS,
                meanCadence = meanC,
                meanHeartRate = meanH,
                heartRateCoverage = hrN / (float)n,
                speedStd = Mathf.Sqrt(Mathf.Max(0, sqS / n - meanS * meanS)),
                cadenceStd = Mathf.Sqrt(Mathf.Max(0, sqC / n - meanC * meanC)),
                heartRateStd = hrN > 0 ? Mathf.Sqrt(Mathf.Max(0, sqH / hrN - meanH * meanH)) : 0f,
                speedDelta = last.speed - first.speed,
                cadenceDelta = last.cadence - first.cadence,
            };
        }

        void Set(IntensityLevel? level, InferenceStatus status)
        {
            if (level == Current && status == Status) return;
            Current = level; Status = status;
            IntensityChanged?.Invoke(level, status);
        }
    }
}
