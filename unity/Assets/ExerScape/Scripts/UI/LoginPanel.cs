using System;
using ExerScape.Backend;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace ExerScape.UI
{
    /// <summary>
    /// Sign in with the same email + password as the mobile app.
    /// On Quest, selecting a TMP_InputField opens the system keyboard
    /// (enable "Requires System Keyboard" in the Meta/OVR project settings),
    /// or use the XR Interaction Toolkit Spatial Keyboard sample.
    /// </summary>
    public class LoginPanel : MonoBehaviour
    {
        public TMP_InputField emailInput;
        public TMP_InputField passwordInput;
        public Button signInButton;
        public Button guestButton;
        public TMP_Text statusText;

        FirebaseAuthClient _auth;
        Action _onDone;

        public void Show(FirebaseAuthClient auth, Action onDone)
        {
            _auth = auth; _onDone = onDone;
            gameObject.SetActive(true);
            passwordInput.contentType = TMP_InputField.ContentType.Password;
            emailInput.text = auth.Email;
            statusText.text = "Use your ExerScape account from the mobile app.";
            signInButton.onClick.RemoveAllListeners();
            signInButton.onClick.AddListener(SignIn);
            if (guestButton != null)
            {
                guestButton.onClick.RemoveAllListeners();
                guestButton.onClick.AddListener(() =>
                {
                    // Rides are saved locally and uploaded after the next sign-in.
                    gameObject.SetActive(false);
                    _onDone?.Invoke();
                });
            }
        }

        async void SignIn()
        {
            if (string.IsNullOrWhiteSpace(emailInput.text) || string.IsNullOrEmpty(passwordInput.text))
            {
                statusText.text = "Enter your email and password.";
                return;
            }
            signInButton.interactable = false;
            statusText.text = "Signing in…";
            try
            {
                await _auth.SignInAsync(emailInput.text, passwordInput.text);
                passwordInput.text = "";
                gameObject.SetActive(false);
                _onDone?.Invoke();
            }
            catch (BackendException e)
            {
                statusText.text = e.IsOffline
                    ? "No internet. You can ride now and sign in later to sync."
                    : e.Message;
            }
            finally
            {
                signInButton.interactable = true;
            }
        }
    }
}
