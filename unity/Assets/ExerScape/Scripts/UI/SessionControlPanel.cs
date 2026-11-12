using System;
using ExerScape.Session;
using TMPro;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace ExerScape.UI
{
    /// <summary>
    /// Start / Pause / Resume / End buttons, plus an optional controller
    /// shortcut (e.g. the Menu button) that toggles pause.
    /// </summary>
    public class SessionControlPanel : MonoBehaviour
    {
        public Button startButton;
        public Button pauseButton;
        public Button resumeButton;
        public Button endButton;
        public TMP_Text routeText;
        public TMP_Text sensorCheckText;
        public InputActionReference pauseToggleAction;

        public event Action StartPressed, PausePressed, ResumePressed, EndPressed;

        SessionState _state;

        void Awake()
        {
            startButton.onClick.AddListener(() => StartPressed?.Invoke());
            pauseButton.onClick.AddListener(() => PausePressed?.Invoke());
            resumeButton.onClick.AddListener(() => ResumePressed?.Invoke());
            endButton.onClick.AddListener(() => EndPressed?.Invoke());
        }

        void OnEnable()
        {
            if (pauseToggleAction == null) return;
            pauseToggleAction.action.Enable();
            pauseToggleAction.action.performed += OnPauseToggle;
        }

        void OnDisable()
        {
            if (pauseToggleAction != null) pauseToggleAction.action.performed -= OnPauseToggle;
        }

        void OnPauseToggle(InputAction.CallbackContext _)
        {
            if (_state == SessionState.Recording) PausePressed?.Invoke();
            else if (_state == SessionState.Paused) ResumePressed?.Invoke();
        }

        public void SetRoute(string routeName) { if (routeText != null) routeText.text = routeName; }

        /// <summary>Pre-ride check text, e.g. "Bike ✓  HR ✗ (ride anyway?)".</summary>
        public void SetSensorCheck(bool bike, bool hr)
        {
            if (sensorCheckText == null) return;
            sensorCheckText.text = (bike ? "Bike sensors connected" : "Waiting for bike sensors…") + "\n" +
                                   (hr ? "Heart-rate strap connected" : "Heart-rate strap not connected (intensity will show 'waiting')");
            startButton.interactable = bike;
        }

        public void SetState(SessionState state)
        {
            _state = state;
            startButton.gameObject.SetActive(state == SessionState.Idle);
            pauseButton.gameObject.SetActive(state == SessionState.Recording);
            resumeButton.gameObject.SetActive(state == SessionState.Paused);
            endButton.gameObject.SetActive(state == SessionState.Recording || state == SessionState.Paused);
            if (sensorCheckText != null) sensorCheckText.gameObject.SetActive(state == SessionState.Idle);
        }
    }
}
