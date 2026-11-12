using System.Collections.Generic;
using UnityEngine;

namespace ExerScape.Session
{
    /// <summary>
    /// A ride route defined by child Transforms (waypoints), smoothed with a
    /// Catmull-Rom spline. Add empty GameObjects as children along the road,
    /// in order. The rider is moved along it by BikeMovementController
    /// ("on rails" with limited sideways steering = far less VR sickness).
    /// </summary>
    [ExecuteAlways]
    public class RoutePath : MonoBehaviour
    {
        public bool loop = true;
        [Tooltip("Spline samples between two waypoints.")]
        public int resolution = 16;
        [Tooltip("Half the road width (m): how far steering can move the rider sideways.")]
        public float roadHalfWidth = 2.5f;

        readonly List<Vector3> _points = new List<Vector3>();
        readonly List<float> _cumulative = new List<float>();

        public float Length { get; private set; }

        void Awake() => Build();
        void OnValidate() => Build();

        public void Build()
        {
            _points.Clear(); _cumulative.Clear(); Length = 0f;
            var wps = new List<Vector3>();
            foreach (Transform c in transform) wps.Add(c.position);
            if (wps.Count < 2) return;

            int segments = loop ? wps.Count : wps.Count - 1;
            for (int i = 0; i < segments; i++)
            {
                Vector3 p0 = wps[Wrap(i - 1, wps.Count, loop)], p1 = wps[i],
                        p2 = wps[Wrap(i + 1, wps.Count, loop)], p3 = wps[Wrap(i + 2, wps.Count, loop)];
                for (int s = 0; s < resolution; s++)
                    _points.Add(CatmullRom(p0, p1, p2, p3, s / (float)resolution));
            }
            _points.Add(loop ? _points[0] : wps[wps.Count - 1]);

            _cumulative.Add(0f);
            for (int i = 1; i < _points.Count; i++)
            {
                Length += Vector3.Distance(_points[i - 1], _points[i]);
                _cumulative.Add(Length);
            }
        }

        static int Wrap(int i, int n, bool loop) => loop ? (i % n + n) % n : Mathf.Clamp(i, 0, n - 1);

        static Vector3 CatmullRom(Vector3 p0, Vector3 p1, Vector3 p2, Vector3 p3, float t)
        {
            float t2 = t * t, t3 = t2 * t;
            return 0.5f * (2f * p1 + (-p0 + p2) * t + (2f * p0 - 5f * p1 + 4f * p2 - p3) * t2 + (-p0 + 3f * p1 - 3f * p2 + p3) * t3);
        }

        /// <summary>Position and forward direction at a distance along the path.</summary>
        public void Evaluate(float distance, out Vector3 position, out Vector3 forward)
        {
            if (_points.Count < 2) { position = transform.position; forward = transform.forward; return; }
            distance = loop ? Mathf.Repeat(distance, Length) : Mathf.Clamp(distance, 0f, Length);

            int lo = 0, hi = _cumulative.Count - 1;
            while (hi - lo > 1) { int mid = (lo + hi) / 2; if (_cumulative[mid] < distance) lo = mid; else hi = mid; }
            float segLen = _cumulative[hi] - _cumulative[lo];
            float t = segLen > 0f ? (distance - _cumulative[lo]) / segLen : 0f;
            position = Vector3.Lerp(_points[lo], _points[hi], t);
            forward = (_points[hi] - _points[lo]).normalized;
        }

        void OnDrawGizmos()
        {
            Gizmos.color = new Color(1f, 0.54f, 0.21f);
            for (int i = 1; i < _points.Count; i++) Gizmos.DrawLine(_points[i - 1], _points[i]);
        }
    }
}
