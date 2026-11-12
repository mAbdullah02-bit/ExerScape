using System;
using System.Collections.Generic;
using System.IO;
using ExerScape.Data;
using Newtonsoft.Json;
using UnityEngine;

namespace ExerScape.Backend
{
    /// <summary>
    /// On-headset queue of finished rides (one JSON file per session) in
    /// Application.persistentDataPath/pending_sessions. A ride is only deleted
    /// after Firestore confirmed the upload, so nothing is lost offline.
    /// </summary>
    public class LocalSessionStore
    {
        readonly string _dir;
        static readonly JsonSerializerSettings Json = new JsonSerializerSettings
        {
            DateTimeZoneHandling = DateTimeZoneHandling.Utc,
            Formatting = Formatting.None,
        };

        public LocalSessionStore()
        {
            _dir = Path.Combine(Application.persistentDataPath, "pending_sessions");
            Directory.CreateDirectory(_dir);
        }

        string PathFor(string sessionId) => Path.Combine(_dir, sessionId + ".json");

        public void Save(PendingUpload upload)
        {
            // Write to a temp file then move, so a crash never leaves half a file.
            var final = PathFor(upload.summary.sessionId);
            var tmp = final + ".tmp";
            File.WriteAllText(tmp, JsonConvert.SerializeObject(upload, Json));
            if (File.Exists(final)) File.Delete(final);
            File.Move(tmp, final);
        }

        public List<PendingUpload> LoadAll()
        {
            var list = new List<PendingUpload>();
            foreach (var file in Directory.GetFiles(_dir, "*.json"))
            {
                try
                {
                    var item = JsonConvert.DeserializeObject<PendingUpload>(File.ReadAllText(file), Json);
                    if (item?.summary != null) list.Add(item);
                }
                catch (Exception e)
                {
                    Debug.LogWarning("[ExerScape] Skipping unreadable queued ride " + file + ": " + e.Message);
                }
            }
            list.Sort((a, b) => a.queuedAt.CompareTo(b.queuedAt));
            return list;
        }

        public void Delete(string sessionId)
        {
            var p = PathFor(sessionId);
            if (File.Exists(p)) File.Delete(p);
        }

        public int Count => Directory.GetFiles(_dir, "*.json").Length;
    }
}
