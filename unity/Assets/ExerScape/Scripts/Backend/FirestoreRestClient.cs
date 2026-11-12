using System.Collections.Generic;
using System.Text;
using System.Threading.Tasks;
using ExerScape.Core;
using ExerScape.Util;
using Newtonsoft.Json.Linq;
using UnityEngine.Networking;

namespace ExerScape.Backend
{
    /// <summary>
    /// Minimal Cloud Firestore REST client: atomic batched writes via
    /// documents:commit. Each write is a full document replace keyed by a
    /// client-generated id, so retrying an upload never creates duplicates.
    /// </summary>
    public class FirestoreRestClient
    {
        readonly ExerScapeConfig _cfg;
        readonly FirebaseAuthClient _auth;

        public FirestoreRestClient(ExerScapeConfig cfg, FirebaseAuthClient auth)
        {
            _cfg = cfg; _auth = auth;
        }

        string DbRoot => "projects/" + _cfg.firebaseProjectId + "/databases/(default)/documents";

        public string DocName(string path) => DbRoot + "/" + path;

        /// <summary>Create-or-replace a document.</summary>
        public JObject SetWrite(string path, IDictionary<string, object> data) => new JObject
        {
            ["update"] = new JObject
            {
                ["name"] = DocName(path),
                ["fields"] = FirestoreValueEncoder.EncodeFields(data),
            },
        };

        /// <summary>Create only if the document does not exist yet (commit fails otherwise).</summary>
        public JObject CreateWrite(string path, IDictionary<string, object> data)
        {
            var w = SetWrite(path, data);
            w["currentDocument"] = new JObject { ["exists"] = false };
            return w;
        }

        public async Task CommitAsync(IEnumerable<JObject> writes)
        {
            var token = await _auth.GetIdTokenAsync();
            var body = new JObject { ["writes"] = new JArray(writes) }.ToString(Newtonsoft.Json.Formatting.None);
            var url = "https://firestore.googleapis.com/v1/" + DbRoot + ":commit";

            using (var req = new UnityWebRequest(url, "POST"))
            {
                req.uploadHandler = new UploadHandlerRaw(Encoding.UTF8.GetBytes(body));
                req.downloadHandler = new DownloadHandlerBuffer();
                req.SetRequestHeader("Content-Type", "application/json");
                req.SetRequestHeader("Authorization", "Bearer " + token);
                req.timeout = 30;
                await req.SendAsync();

                if (req.IsNetworkError())
                    throw new BackendException("No internet connection", 0, offline: true);
                if (req.responseCode != 200)
                    throw new BackendException("Firestore " + req.responseCode + ": " + req.downloadHandler.text, req.responseCode);
            }
        }
    }
}
