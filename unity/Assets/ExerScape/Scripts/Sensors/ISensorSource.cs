using ExerScape.Data;

namespace ExerScape.Sensors
{
    /// <summary>A provider of live bike readings (simulator, ESP32, ...).</summary>
    public interface ISensorSource
    {
        string DisplayName { get; }

        /// <summary>True while bike data (speed/cadence) is arriving.</summary>
        bool IsConnected { get; }

        /// <summary>True while the heart-rate strap is delivering readings.</summary>
        bool HasHeartRate { get; }

        /// <summary>Most recent reading. heartRateBpm is 0 when HasHeartRate is false.</summary>
        SensorFrame Latest { get; }

        void Begin();
        void End();
    }
}
