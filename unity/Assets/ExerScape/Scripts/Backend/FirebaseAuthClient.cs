using System;
using System.Text;
using System.Threading.Tasks;
using ExerScape.Core;
using ExerScape.Util;
using Newtonsoft.Json.Linq;
using UnityEngine;
using UnityEngine.Networking;

namespace ExerScape.Backend
{
    public class BackendException : Exception
    {
        public readonly long Status;
        public readonly bool IsOffline;
        public BackendException(string message, long status = 0, bool offline = false) : base(message)
        {
            Status = status; IsOffline = offline;
        }
    }

    /// <summary>
    /// Firebase Authentication over REST (email + password). The refresh token
    /// is stored in PlayerPrefs so the rider stays signed in across launches
    /// and can keep recording rides offline.
    /// Same account as the Flutter app.
    /// </summary>
    public class FirebaseAuthClient
    {
        const string PrefRefresh = "exs_refresh_token";
        const string PrefUid = "exs_uid";
        const string PrefEmail = "exs_email";

        readonly ExerScapeConfig _cfg;
        string _idToken;
        DateTime _idTokenExpiresUtc;
        string _refreshToken;

        public string Uid { get; private set; }
        public string Email { get; private set; }
        public bool IsSignedIn => !string.IsNullOrEmpty(Uid) && !string.IsNullOrEmpty(_refreshToken);
        public event Action<bool> SignedInChanged;

        public FirebaseAuthClient(ExerScapeConfig cfg)
        {
            _cfg = cfg;
            _refreshToken = PlayerPrefs.GetString(PrefRefresh, "");
            Uid = PlayerPrefs.GetString(PrefUid, "");
            Email = PlayerPrefs.GetString(PrefEmail, "");
        }

        public async Task SignInAsync(string email, string password)
        {
            var body = new JObject
            {
                ["email"] = email.Trim(),
                ["password"] = password,
                ["returnSecureToken"] = true,
            };
            var url = "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" + _cfg.firebaseApiKey;
            var json = await PostJson(url, body.ToString(), "application/json");
            _idToken = (string)json["idToken"];
            _refreshToken = (string)json["refreshToken"];
            _idTokenExpiresUtc = DateTime.UtcNow.AddSeconds(ParseSeconds(json["expiresIn"]));
            Uid = (string)json["localId"];
            Email = email.Trim();
            Persist();
            SignedInChanged?.Invoke(true);
        }

        public void SignOut()
        {
            _idToken = null; _refreshToken = ""; Uid = ""; Email = "";
            PlayerPrefs.DeleteKey(PrefRefresh);
            PlayerPrefs.DeleteKey(PrefUid);
            PlayerPrefs.DeleteKey(PrefEmail);
            PlayerPrefs.Save();
            SignedInChanged?.Invoke(false);
        }

        /// <summary>Returns a valid ID token, refreshing it if it expires within a minute.</summary>
        public async Task<string> GetIdTokenAsync()
        {
            if (!IsSignedIn) throw new BackendException("Not signed in");
            if (!string.IsNullOrEmpty(_idToken) && DateTime.UtcNow < _idTokenExpiresUtc.AddSeconds(-60))
                return _idToken;

            var url = "https://securetoken.googleapis.com/v1/token?key=" + _cfg.firebaseApiKey;
            var form = "grant_type=refresh_token&refresh_token=" + Uri.EscapeDataString(_refreshToken);
            var json = await PostJson(url, form, "application/x-www-form-urlencoded");
            _idToken = (string)json["id_token"];
            _refreshToken = (string)json["refresh_token"];
            _idTokenExpiresUtc = DateTime.UtcNow.AddSeconds(ParseSeconds(json["expires_in"]));
            Uid = (string)json["user_id"];
            Persist();
            return _idToken;
        }

        void Persist()
        {
            PlayerPrefs.SetString(PrefRefresh, _refreshToken);
            PlayerPrefs.SetString(PrefUid, Uid);
            PlayerPrefs.SetString(PrefEmail, Email);
            PlayerPrefs.Save();
        }

        static double ParseSeconds(JToken t) => double.TryParse((string)t, out var s) ? s : 3600;

        static async Task<JObject> PostJson(string url, string payload, string contentType)
        {
            using (var req = new UnityWebRequest(url, "POST"))
            {
                req.uploadHandler = new UploadHandlerRaw(Encoding.UTF8.GetBytes(payload));
                req.downloadHandler = new DownloadHandlerBuffer();
                req.SetRequestHeader("Content-Type", contentType);
                req.timeout = 20;
                await req.SendAsync();

                if (req.IsNetworkError())
                    throw new BackendException("No internet connection", 0, offline: true);
                if (req.responseCode != 200)
                    throw new BackendException(FriendlyError(req.downloadHandler.text), req.responseCode);
                return JObject.Parse(req.downloadHandler.text);
            }
        }

        static string FriendlyError(string body)
        {
            string code;
            try { code = (string)JObject.Parse(body)["error"]?["message"] ?? body; }
            catch { code = body; }

            if (code.StartsWith("INVALID_LOGIN_CREDENTIALS") || code.StartsWith("INVALID_PASSWORD") ||
                code.StartsWith("EMAIL_NOT_FOUND"))
                return "Incorrect email or password.";
            if (code.StartsWith("TOO_MANY_ATTEMPTS")) return "Too many attempts. Try again later.";
            if (code.StartsWith("USER_DISABLED")) return "This account is disabled.";
            if (code.StartsWith("TOKEN_EXPIRED") || code.StartsWith("INVALID_REFRESH_TOKEN"))
                return "Session expired. Please sign in again.";
            return code;
        }
    }
}
