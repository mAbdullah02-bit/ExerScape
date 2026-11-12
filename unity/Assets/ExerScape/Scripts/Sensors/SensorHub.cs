using System;
using ExerScape.Data;
using UnityEngine;

namespace ExerScape.Sensors
{
    public enum SensorMode { Simulated, Esp32Wifi }

    /// <summary>
    /// Single access point for live sensor data. Everything else (movement,
    /// dashboard, recorder, ML) reads <see cref="Current"/> from here, so
    /// switching between the simulator and real hardware is one dropdown.
    /// </summary>
    public class SensorHub : MonoBehaviour
    {
        public SensorMode mode = SensorMode.Simulated;
        public SimulatedSensorSource simulated;
        public Esp32UdpSensorSource esp32;

        ISensorSource _source;
        bool _wasConnected, _hadHeartRate;

        public SensorFrame Current => _source != null ? _source.Latest : default;
        public bool BikeConnected => _source != null && _source.IsConnected;
        public bool HeartRateConnected => _source != null && _source.HasHeartRate;
        public string SourceName => _source?.DisplayName ?? "None";

        /// <summary>(bikeConnected, heartRateConnected)</summary>
        public event Action<bool, bool> ConnectionChanged;

        public void Configure(ExerScape.Core.ExerScapeConfig cfg)
        {
            if (esp32 != null)
            {
                esp32.port = cfg.esp32UdpPort;
                esp32.timeoutSec = cfg.sensorTimeoutSec;
            }
            if (simulated != null)
            {
                simulated.restingHeartRate = cfg.restingHeartRate;
                simulated.maxHeartRate = cfg.maxHeartRate;
            }
        }

        public void StartSensors()
        {
            StopSensors();
            _source = mode == SensorMode.Esp32Wifi ? (ISensorSource)esp32 : simulated;
            if (_source == null)
            {
                Debug.LogError("[ExerScape] SensorHub: no source assigned for mode " + mode);
                return;
            }
            _source.Begin();
        }

        public void StopSensors()
        {
            _source?.End();
        }

        void Update()
        {
            bool bike = BikeConnected, hr = HeartRateConnected;
            if (bike != _wasConnected || hr != _hadHeartRate)
            {
                _wasConnected = bike; _hadHeartRate = hr;
                ConnectionChanged?.Invoke(bike, hr);
            }
        }
    }
}
