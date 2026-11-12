using ExerScape.Backend;
using ExerScape.Data;
using ExerScape.ML;
using ExerScape.Sensors;
using ExerScape.Session;
using ExerScape.UI;
using UnityEngine;

namespace ExerScape.Core
{
    /// <summary>
    /// Entry point and state machine for the VR app (single scene):
    ///   Login -> Route select -> Pre-ride (sensor check) -> Riding/Paused -> Summary
    /// Put this on an empty "ExerScape" GameObject and wire the references
    /// (see unity/README.md, "Scene setup").
    /// </summary>
    public class ExerScapeApp : MonoBehaviour
    {
        public ExerScapeConfig config;

        [Header("Systems")]
        public SensorHub sensors;
        public IntensityInferenceRunner inference;
        public SessionRecorder recorder;
        public BikeMovementController movement;
        public SessionSyncService sync;

        [Header("UI panels")]
        public LoginPanel loginPanel;
        public RouteSelectMenu routeMenu;
        public SessionControlPanel controlPanel;
        public VRDashboard dashboard;
        public SessionSummaryPanel summaryPanel;

        public FirebaseAuthClient Auth { get; private set; }

        VrRoute _route;

        void Awake()
        {
            Auth = new FirebaseAuthClient(config);
            var db = new FirestoreRestClient(config, Auth);
            sync.Init(config, Auth, db, new LocalSessionStore());
            sensors.Configure(config);
            inference.Init(config);
            recorder.Init(config);

            routeMenu.RouteChosen += OnRouteChosen;
            controlPanel.StartPressed += StartRide;
            controlPanel.PausePressed += recorder.Pause;
            controlPanel.ResumePressed += recorder.Resume;
            controlPanel.EndPressed += EndRide;
            recorder.StateChanged += controlPanel.SetState;
            sensors.ConnectionChanged += controlPanel.SetSensorCheck;
            summaryPanel.RideAgain += () => OnRouteChosen(_route);
            summaryPanel.ChooseRoute += ShowRouteMenu;
        }

        void Start()
        {
            HideAll();
            if (Auth.IsSignedIn) ShowRouteMenu();
            else loginPanel.Show(Auth, ShowRouteMenu);

            // Upload anything left over from previous (offline) sessions.
            sync.FlushSoon();
        }

        void HideAll()
        {
            loginPanel.gameObject.SetActive(false);
            routeMenu.gameObject.SetActive(false);
            controlPanel.gameObject.SetActive(false);
            dashboard.gameObject.SetActive(false);
            summaryPanel.gameObject.SetActive(false);
        }

        void ShowRouteMenu()
        {
            HideAll();
            sensors.StopSensors();
            routeMenu.Show(Auth.IsSignedIn ? Auth.Email : null);
        }

        void OnRouteChosen(VrRoute route)
        {
            _route = route;
            HideAll();
            // Single-scene demo: environments are children toggled by route type.
            // For one scene per route, load route.sceneName here instead.
            sensors.StartSensors();
            movement.ResetRide();
            controlPanel.gameObject.SetActive(true);
            controlPanel.SetRoute(route.name);
            controlPanel.SetState(SessionState.Idle);
            controlPanel.SetSensorCheck(sensors.BikeConnected, sensors.HeartRateConnected);
            dashboard.gameObject.SetActive(true);
        }

        void StartRide()
        {
            recorder.StartSession(_route);
        }

        void EndRide()
        {
            var upload = recorder.EndSession(sensors.mode == SensorMode.Simulated);
            sensors.StopSensors();
            HideAll();
            if (upload != null)
            {
                upload.uid = Auth.IsSignedIn ? Auth.Uid : null;
                sync.Enqueue(upload); // saved locally first, uploaded when possible
            }
            summaryPanel.Show(upload?.summary, sync, Auth.IsSignedIn);
        }

        void OnApplicationPause(bool paused)
        {
            // Quest: taking the headset off pauses the app. Pause the ride too.
            if (paused && recorder.State == SessionState.Recording) recorder.Pause();
            if (!paused) sync.FlushSoon();
        }
    }
}
