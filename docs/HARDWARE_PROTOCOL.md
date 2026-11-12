# ESP32 ↔ Quest 2 communication

## Architecture

```
 Hall sensor (wheel) ─┐
 Hall sensor (crank) ─┤
 Steering pot (ADC) ──┤                Wi-Fi (same router)            ┌───────────────────┐
 Brake switches ──────┼──► ESP32 ── UDP broadcast :4210, 20 Hz ──────►│ Quest 2 (Unity)   │
 MPU6050 (lean) ──────┤      ▲                                         │ Esp32UdpSensorSrc │
                      │      │ BLE (Heart Rate Service 0x180D)         └───────────────────┘
 HR chest strap ──────┘──────┘
```

**Why the ESP32 reads the heart-rate strap:** the Quest would otherwise need a native Android BLE
plugin. Letting the ESP32 (which has BLE built in) relay the strap keeps the Quest side a plain UDP
socket. This still has to be validated on the real hardware, as the project plan says. A fallback is
listed below.

**Why UDP broadcast:** zero configuration. The ESP32 doesn't need to know the headset's IP, and
dropped packets don't matter at 20 Hz. The Quest app acquires an Android Wi-Fi multicast lock so
broadcasts are delivered.

## Packet (ASCII, one per datagram)

```
EXS1,<seq>,<millis>,<speedKmh>,<cadenceRpm>,<heartRate>,<steeringDeg>,<brake>,<tiltDeg>
EXS1,1532,98123,24.6,82,141,-3.5,0,1.2
```

| field | unit | notes |
|---|---|---|
| EXS1 | - | protocol id / version |
| seq | int | increments per packet (packet-loss stats) |
| millis | ms | ESP32 uptime |
| speedKmh | km/h | from wheel period × circumference; 0 after 2 s without a pulse |
| cadenceRpm | rpm | from crank period; 0 after 3 s |
| heartRate | bpm | **0 = strap not connected / stale > 3 s** |
| steeringDeg | ° | negative = left, ±35° max, 1.5° dead zone |
| brake | 0/1 | either lever |
| tiltDeg | ° | roll from MPU6050 accelerometer, 0 if absent |

The Quest marks the bike *disconnected* if no packet arrives for `sensorTimeoutSec` (2 s).

## Wiring (ESP32 DevKit v1)

| part | ESP32 pin | notes |
|---|---|---|
| Wheel Hall sensor OUT | GPIO 27 | sensor VCC 3.3 V, internal pull-up, magnet on spoke |
| Crank Hall sensor OUT | GPIO 26 | magnet on crank arm |
| Steering potentiometer wiper | GPIO 34 | ends to 3.3 V / GND. **ADC1 pins only** (ADC2 is disabled while Wi-Fi is on) |
| Left brake switch | GPIO 32 → GND | normally-open micro-switch |
| Right brake switch | GPIO 33 → GND | |
| MPU6050 SDA / SCL | GPIO 21 / 22 | optional |
| Power | USB from power bank | |

## Setup

1. Arduino IDE → Boards Manager → install **esp32 by Espressif** (2.x or 3.x).
2. Open `firmware/esp32_exerscape/esp32_exerscape.ino`, set `WIFI_SSID` / `WIFI_PASS`
   (the Quest must be on the same network) and measure `WHEEL_CIRCUMFERENCE_M`.
3. Flash, open Serial Monitor @115200. Turn the handlebar fully left / centre / right and copy the
   `raw steer=` values into `STEER_RAW_*`. Re-flash.
4. In Unity set `SensorHub.mode = Esp32Wifi`.

Quick test without the headset: any UDP listener on port 4210 on the same network
(e.g. `nc -ul 4210` on a laptop) should print packets.

## Validation checklist (do this before ordering everything)

- [ ] Quest receives broadcast packets on your router (some "guest" / campus Wi-Fi block client-to-client traffic: use a phone hotspot or a cheap travel router).
- [ ] Latency feels instant (< 100 ms) when pedalling.
- [ ] The HR strap pairs with the ESP32 (it must not be connected to a phone at the same time).
- [ ] Packet loss (`Esp32UdpSensorSource.PacketsDropped`) stays low during a 30 min ride.

**Fallbacks:** if broadcast is blocked, make the ESP32 a Wi-Fi access point (`WiFi.softAP`) and connect
the Quest to it (rides then queue offline and sync later, which is already supported). If ESP32 BLE + Wi-Fi
coexistence is unstable, use a second ESP32 just for the HR strap, or pair the strap with the Quest via a
native BLE plugin.
