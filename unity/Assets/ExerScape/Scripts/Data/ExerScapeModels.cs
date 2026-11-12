using System;
using System.Collections.Generic;
using UnityEngine;

namespace ExerScape.Data
{
    // ------------------------------------------------------------------
    // Shared vocabulary. MUST match the Flutter app (lib/models/*) and
    // docs/DATA_CONTRACT.md. Wire values are lowercase strings.
    // ------------------------------------------------------------------

    public enum RouteType { Mountain, Forest, Road, City }

    public enum IntensityLevel { Low = 0, Medium = 1, High = 2 }

    public static class Wire
    {
        public static string ToWire(this RouteType t) => t.ToString().ToLowerInvariant();
        public static string ToWire(this IntensityLevel l) => l.ToString().ToLowerInvariant();

        public static Color ToColor(this IntensityLevel l)
        {
            switch (l)
            {
                case IntensityLevel.High: return new Color32(0xEF, 0x5B, 0x5B, 0xFF);
                case IntensityLevel.Medium: return new Color32(0xFF, 0x8A, 0x35, 0xFF);
                default: return new Color32(0x60, 0xA5, 0xFA, 0xFF);
            }
        }
    }

    [Serializable]
    public class VrRoute
    {
        public string id;
        public string name;
        public RouteType type;
        [Tooltip("Scene to load for this route. Empty = stay in the current scene.")]
        public string sceneName;

        public VrRoute(string id, string name, RouteType type, string sceneName = "")
        {
            this.id = id; this.name = name; this.type = type; this.sceneName = sceneName;
        }
    }

    /// <summary>Same ids and names as VrRoute.catalog in the Flutter app.</summary>
    public static class RouteCatalog
    {
        public static readonly VrRoute[] All =
        {
            new VrRoute("alpine_valley", "Alpine Valley", RouteType.Mountain),
            new VrRoute("summit_climb", "Summit Climb", RouteType.Mountain),
            new VrRoute("forest_trail", "Forest Trail", RouteType.Forest),
            new VrRoute("countryside_road", "Countryside Road", RouteType.Road),
            new VrRoute("coastal_highway", "Coastal Highway", RouteType.Road),
            new VrRoute("city_circuit", "City Circuit", RouteType.City),
        };

        public static VrRoute ById(string id) => Array.Find(All, r => r.id == id);
    }

    /// <summary>One reading from the bike (ESP32 or simulator).</summary>
    public struct SensorFrame
    {
        public float speedKmh;
        public float cadenceRpm;
        /// <summary>0 = no reading (strap disconnected). Never treat 0 as a real value.</summary>
        public float heartRateBpm;
        /// <summary>Handlebar angle, negative = left.</summary>
        public float steeringDeg;
        public bool brake;
        public float tiltDeg;

        public bool HasHeartRate => heartRateBpm > 0f;
    }

    /// <summary>1 Hz raw sample kept for the telemetry upload (ML training data).</summary>
    [Serializable]
    public struct TelemetrySample
    {
        public float t;
        public float speed;
        public float cadence;
        public int hr;          // 0 = none
        public float steer;
        public bool brake;
        public int intensity;   // -1 = not classified, else IntensityLevel
    }

    [Serializable]
    public class IntensitySegmentDto
    {
        public int startSec;
        public int endSec;
        public string level;
    }

    /// <summary>users/{uid}/sessions/{sessionId}</summary>
    [Serializable]
    public class SessionSummaryDto
    {
        public int schemaVersion = 1;
        public string sessionId;
        public string routeId;
        public string routeName;
        public string routeType;
        public DateTime startedAt;
        public DateTime endedAt;
        public int durationSec;
        public double distanceKm;
        public double avgSpeedKmh;
        public double maxSpeedKmh;
        public int? avgHeartRate;
        public int? maxHeartRate;
        public int avgCadenceRpm;
        public int maxCadenceRpm;
        public int lowSec, mediumSec, highSec;
        public string dominantIntensity;
        public string source = "vr";        // "vr" | "simulator"
        public string deviceName;

        public Dictionary<string, object> ToFirestore() => new Dictionary<string, object>
        {
            { "schemaVersion", schemaVersion },
            { "sessionId", sessionId },
            { "routeId", routeId },
            { "routeName", routeName },
            { "routeType", routeType },
            { "startedAt", startedAt },
            { "endedAt", endedAt },
            { "durationSec", durationSec },
            { "distanceKm", distanceKm },
            { "avgSpeedKmh", avgSpeedKmh },
            { "maxSpeedKmh", maxSpeedKmh },
            { "avgHeartRate", avgHeartRate },
            { "maxHeartRate", maxHeartRate },
            { "avgCadenceRpm", avgCadenceRpm },
            { "maxCadenceRpm", maxCadenceRpm },
            { "intensitySeconds", new Dictionary<string, object> { { "low", lowSec }, { "medium", mediumSec }, { "high", highSec } } },
            { "dominantIntensity", dominantIntensity },
            { "source", source },
            { "deviceName", deviceName },
            { "syncedAt", DateTime.UtcNow },
        };
    }

    /// <summary>users/{uid}/sessions/{sessionId}/details/series (parallel arrays).</summary>
    [Serializable]
    public class SessionDetailsDto
    {
        public int durationSec;
        public List<double> t = new List<double>();
        public List<double> speed = new List<double>();
        public List<int> heartRate = new List<int>();
        public List<int> cadence = new List<int>();
        public List<IntensitySegmentDto> intensitySegments = new List<IntensitySegmentDto>();

        public Dictionary<string, object> ToFirestore()
        {
            var segs = new List<object>();
            foreach (var s in intensitySegments)
                segs.Add(new Dictionary<string, object> { { "startSec", s.startSec }, { "endSec", s.endSec }, { "level", s.level } });
            return new Dictionary<string, object>
            {
                { "durationSec", durationSec },
                { "t", t }, { "speed", speed }, { "heartRate", heartRate }, { "cadence", cadence },
                { "intensitySegments", segs },
            };
        }
    }

    /// <summary>A finished ride waiting in the on-device queue.</summary>
    [Serializable]
    public class PendingUpload
    {
        /// <summary>Null when recorded without signing in; assigned at upload.</summary>
        public string uid;
        public SessionSummaryDto summary;
        public SessionDetailsDto details;
        public List<TelemetrySample> telemetry = new List<TelemetrySample>();
        public int attempts;
        public string lastError;
        public DateTime queuedAt;
    }
}
