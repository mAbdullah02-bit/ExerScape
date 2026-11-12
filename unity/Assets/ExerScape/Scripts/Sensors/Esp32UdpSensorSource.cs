using System;
using System.Globalization;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading;
using ExerScape.Data;
using UnityEngine;

namespace ExerScape.Sensors
{
    /// <summary>
    /// Receives bike data from the ESP32 over Wi-Fi (UDP broadcast).
    /// The ESP32 also reads the BLE heart-rate strap and forwards it, so the
    /// Quest needs no Bluetooth plugin. Packet format (docs/HARDWARE_PROTOCOL.md):
    ///
    ///   EXS1,seq,millis,speedKmh,cadenceRpm,heartRate,steeringDeg,brake,tiltDeg
    ///   e.g.  EXS1,1532,98123,24.6,82,141,-3.5,0,1.2
    ///
    /// heartRate = 0 means the strap is not connected.
    /// </summary>
    public class Esp32UdpSensorSource : MonoBehaviour, ISensorSource
    {
        public int port = 4210;
        public float timeoutSec = 2f;

        UdpClient _udp;
        Thread _thread;
        volatile bool _running;
        readonly object _lock = new object();
        SensorFrame _frame;
        long _lastPacketTicks;
        long _lastHrTicks;
        int _lastSeq = -1;
        public int PacketsReceived { get; private set; }
        public int PacketsDropped { get; private set; }
        public string LastSenderIp { get; private set; }

#if UNITY_ANDROID && !UNITY_EDITOR
        AndroidJavaObject _multicastLock;
#endif

        public string DisplayName => "ESP32 (Wi-Fi)";
        public bool IsConnected => Age(_lastPacketTicks) < timeoutSec;
        public bool HasHeartRate => IsConnected && Age(_lastHrTicks) < timeoutSec;

        public SensorFrame Latest
        {
            get
            {
                lock (_lock)
                {
                    var f = _frame;
                    if (!HasHeartRate) f.heartRateBpm = 0f;
                    if (!IsConnected) { f.speedKmh = 0f; f.cadenceRpm = 0f; }
                    return f;
                }
            }
        }

        static double Age(long ticks) =>
            ticks == 0 ? double.MaxValue : (DateTime.UtcNow.Ticks - ticks) / (double)TimeSpan.TicksPerSecond;

        public void Begin()
        {
            if (_running) return;
            AcquireMulticastLock();
            _udp = new UdpClient(new IPEndPoint(IPAddress.Any, port)) { EnableBroadcast = true };
            _running = true;
            _thread = new Thread(ReceiveLoop) { IsBackground = true, Name = "ExerScape-ESP32-UDP" };
            _thread.Start();
            Debug.Log("[ExerScape] Listening for ESP32 on UDP " + port);
        }

        public void End()
        {
            _running = false;
            try { _udp?.Close(); } catch { /* socket already closed */ }
            _udp = null;
            ReleaseMulticastLock();
        }

        void OnDestroy() => End();

        void ReceiveLoop()
        {
            var remote = new IPEndPoint(IPAddress.Any, 0);
            while (_running)
            {
                try
                {
                    var bytes = _udp.Receive(ref remote); // blocking
                    if (TryParse(Encoding.ASCII.GetString(bytes), out var frame, out var seq))
                    {
                        lock (_lock)
                        {
                            if (_lastSeq >= 0 && seq > _lastSeq + 1) PacketsDropped += seq - _lastSeq - 1;
                            _lastSeq = seq;
                            _frame = frame;
                            _lastPacketTicks = DateTime.UtcNow.Ticks;
                            if (frame.heartRateBpm > 0) _lastHrTicks = _lastPacketTicks;
                            PacketsReceived++;
                            LastSenderIp = remote.Address.ToString();
                        }
                    }
                }
                catch (SocketException) { if (!_running) return; }
                catch (ObjectDisposedException) { return; }
                catch (Exception e) { Debug.LogWarning("[ExerScape] UDP error: " + e.Message); }
            }
        }

        /// <summary>Parses one packet. Public for unit tests.</summary>
        public static bool TryParse(string line, out SensorFrame frame, out int seq)
        {
            frame = default; seq = -1;
            var p = line.Trim().Split(',');
            if (p.Length < 9 || p[0] != "EXS1") return false;
            var inv = CultureInfo.InvariantCulture;
            try
            {
                seq = int.Parse(p[1], inv);
                frame = new SensorFrame
                {
                    speedKmh = Mathf.Clamp(float.Parse(p[3], inv), 0f, 120f),
                    cadenceRpm = Mathf.Clamp(float.Parse(p[4], inv), 0f, 250f),
                    heartRateBpm = Mathf.Clamp(float.Parse(p[5], inv), 0f, 230f),
                    steeringDeg = Mathf.Clamp(float.Parse(p[6], inv), -90f, 90f),
                    brake = p[7] == "1",
                    tiltDeg = float.Parse(p[8], inv),
                };
                return true;
            }
            catch (FormatException) { return false; }
        }

        // Android drops broadcast packets unless a Wi-Fi multicast lock is held.
        // Requires CHANGE_WIFI_MULTICAST_STATE in the Android manifest.
        void AcquireMulticastLock()
        {
#if UNITY_ANDROID && !UNITY_EDITOR
            try
            {
                using (var player = new AndroidJavaClass("com.unity3d.player.UnityPlayer"))
                {
                    var activity = player.GetStatic<AndroidJavaObject>("currentActivity");
                    var wifi = activity.Call<AndroidJavaObject>("getSystemService", "wifi");
                    _multicastLock = wifi.Call<AndroidJavaObject>("createMulticastLock", "exerscape-udp");
                    _multicastLock.Call("acquire");
                }
            }
            catch (Exception e) { Debug.LogWarning("[ExerScape] Multicast lock failed: " + e.Message); }
#endif
        }

        void ReleaseMulticastLock()
        {
#if UNITY_ANDROID && !UNITY_EDITOR
            try { _multicastLock?.Call("release"); } catch { /* already released */ }
            _multicastLock = null;
#endif
        }
    }
}
