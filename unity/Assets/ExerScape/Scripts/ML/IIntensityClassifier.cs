using ExerScape.Data;

namespace ExerScape.ML
{
    /// <summary>Features computed over one rolling window (see project plan §5).</summary>
    public struct FeatureWindow
    {
        public float meanSpeed;
        public float meanCadence;
        /// <summary>Mean of valid HR samples only; 0 if none.</summary>
        public float meanHeartRate;
        /// <summary>Fraction of samples in the window that had a heart-rate reading.</summary>
        public float heartRateCoverage;
        public float speedStd;
        public float cadenceStd;
        /// <summary>Change in speed / cadence across the window (last - first).</summary>
        public float speedDelta;
        public float cadenceDelta;
        /// <summary>HR variation (std) inside the window.</summary>
        public float heartRateStd;
        public int sampleCount;
    }

    /// <summary>
    /// Exercise intensity model. The trained Random Forest / KNN / SVM is
    /// dropped in by implementing this interface (see unity/README.md,
    /// "Plugging in the trained model").
    /// </summary>
    public interface IIntensityClassifier
    {
        string Name { get; }

        /// <summary>Returns null when the window cannot be classified (e.g. no heart rate).</summary>
        IntensityLevel? Classify(in FeatureWindow window);
    }
}
