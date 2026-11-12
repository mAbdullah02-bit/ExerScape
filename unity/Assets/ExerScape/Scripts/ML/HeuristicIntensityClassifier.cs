using ExerScape.Data;

namespace ExerScape.ML
{
    /// <summary>
    /// Rule-based placeholder until the trained model is exported.
    /// IDENTICAL thresholds to lib/services/intensity_heuristic.dart in the
    /// Flutter app, so simulated phone data and headset data agree.
    /// </summary>
    public class HeuristicIntensityClassifier : IIntensityClassifier
    {
        public const float HrrMedium = 0.55f;
        public const float HrrHigh = 0.75f;
        public const float EffortMedium = 0.55f;
        public const float EffortHigh = 0.80f;

        readonly int _restHr, _maxHr;
        readonly bool _classifyWithoutHr;

        public HeuristicIntensityClassifier(int restingHr, int maxHr, bool classifyWithoutHeartRate)
        {
            _restHr = restingHr; _maxHr = maxHr; _classifyWithoutHr = classifyWithoutHeartRate;
        }

        public string Name => "Heuristic (HR reserve)";

        public IntensityLevel? Classify(in FeatureWindow w)
        {
            if (w.sampleCount == 0) return null;

            // Need HR for most of the window; otherwise report "unknown".
            if (w.heartRateCoverage >= 0.6f && w.meanHeartRate > 0f)
            {
                float hrr = (w.meanHeartRate - _restHr) / (float)(_maxHr - _restHr);
                if (hrr >= HrrHigh) return IntensityLevel.High;
                if (hrr >= HrrMedium) return IntensityLevel.Medium;
                return IntensityLevel.Low;
            }

            if (!_classifyWithoutHr) return null;
            float effort = 0.6f * (w.meanSpeed / 35f) + 0.4f * (w.meanCadence / 100f);
            if (effort >= EffortHigh) return IntensityLevel.High;
            if (effort >= EffortMedium) return IntensityLevel.Medium;
            return IntensityLevel.Low;
        }
    }
}
