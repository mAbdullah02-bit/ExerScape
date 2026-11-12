/*
  ExerScape bike sensor firmware (ESP32, Arduino core 2.x / 3.x)

  Reads the bike + heart-rate strap and broadcasts one UDP packet every
  50 ms (20 Hz) on the local Wi-Fi. The Quest app (Esp32UdpSensorSource.cs)
  listens on the same port. Protocol: docs/HARDWARE_PROTOCOL.md

    EXS1,seq,millis,speedKmh,cadenceRpm,heartRate,steeringDeg,brake,tiltDeg

  Hardware (see docs/HARDWARE_PROTOCOL.md for wiring):
    - Wheel Hall sensor (A3144 / KY-003) + magnet on a spoke  -> WHEEL_PIN
    - Crank Hall sensor + magnet on the crank arm              -> CRANK_PIN
    - Steering potentiometer (10k) on the head tube            -> STEER_PIN (ADC1)
    - Brake lever micro-switches (to GND)                      -> BRAKE_L_PIN / BRAKE_R_PIN
    - MPU6050 (optional, I2C SDA 21 / SCL 22) for lean angle
    - BLE heart-rate chest strap (standard Heart Rate Service 0x180D)

  Libraries: none beyond the ESP32 Arduino core (WiFi, BLE, Wire).
  Power: USB power bank mounted on the frame.
*/

#include <WiFi.h>
#include <WiFiUdp.h>
#include <Wire.h>
#include <BLEDevice.h>

// ----------------------------- Configuration -------------------------------
const char* WIFI_SSID = "YOUR_WIFI_SSID";
const char* WIFI_PASS = "YOUR_WIFI_PASSWORD";
const uint16_t UDP_PORT = 4210;
const uint32_t SEND_INTERVAL_MS = 50;      // 20 Hz

const float WHEEL_CIRCUMFERENCE_M = 2.096; // 26" x 2.0 MTB tyre; measure yours!
const uint32_t WHEEL_TIMEOUT_MS = 2000;    // no pulse for 2 s -> speed 0
const uint32_t CRANK_TIMEOUT_MS = 3000;    // no pulse for 3 s -> cadence 0
const uint32_t DEBOUNCE_US = 15000;        // ignore pulses closer than 15 ms

// Steering calibration: raw ADC values at full left / centre / full right.
// Use the serial monitor ("raw steer=") to calibrate, then update these.
const int STEER_RAW_LEFT = 900;
const int STEER_RAW_CENTER = 2048;
const int STEER_RAW_RIGHT = 3200;
const float STEER_MAX_DEG = 35.0;

#define USE_MPU6050 1

// ----------------------------- Pins ----------------------------------------
const int WHEEL_PIN = 27;
const int CRANK_PIN = 26;
const int STEER_PIN = 34;    // ADC1 only (ADC2 is unusable while Wi-Fi is on)
const int BRAKE_L_PIN = 32;
const int BRAKE_R_PIN = 33;
const int LED_PIN = 2;

// ----------------------------- State ---------------------------------------
volatile uint32_t wheelLastUs = 0, wheelPeriodUs = 0;
volatile uint32_t crankLastUs = 0, crankPeriodUs = 0;

volatile uint16_t heartRate = 0;        // 0 = no reading
volatile uint32_t heartRateAtMs = 0;
volatile bool bleConnected = false;

WiFiUDP udp;
uint32_t seq = 0, lastSendMs = 0;
float steerFiltered = 0;

// ----------------------------- Interrupts ----------------------------------
void IRAM_ATTR onWheel() {
  uint32_t now = micros();
  uint32_t dt = now - wheelLastUs;
  if (dt > DEBOUNCE_US) { wheelPeriodUs = dt; wheelLastUs = now; }
}

void IRAM_ATTR onCrank() {
  uint32_t now = micros();
  uint32_t dt = now - crankLastUs;
  if (dt > DEBOUNCE_US * 4) { crankPeriodUs = dt; crankLastUs = now; }
}

// ----------------------------- BLE heart rate ------------------------------
static BLEUUID HR_SERVICE((uint16_t)0x180D);
static BLEUUID HR_MEASUREMENT((uint16_t)0x2A37);
static BLEAdvertisedDevice* hrDevice = nullptr;
static BLEClient* hrClient = nullptr;

static void onHeartRate(BLERemoteCharacteristic*, uint8_t* data, size_t len, bool) {
  if (len < 2) return;
  bool sixteenBit = data[0] & 0x01;
  uint16_t bpm = sixteenBit && len >= 3 ? (data[1] | (data[2] << 8)) : data[1];
  if (bpm > 25 && bpm < 240) { heartRate = bpm; heartRateAtMs = millis(); }
}

class ScanCallbacks : public BLEAdvertisedDeviceCallbacks {
  void onResult(BLEAdvertisedDevice dev) override {
    if (dev.haveServiceUUID() && dev.isAdvertisingService(HR_SERVICE)) {
      if (hrDevice) delete hrDevice;
      hrDevice = new BLEAdvertisedDevice(dev);
      BLEDevice::getScan()->stop();
    }
  }
};

class ClientCallbacks : public BLEClientCallbacks {
  void onConnect(BLEClient*) override {}
  void onDisconnect(BLEClient*) override { bleConnected = false; heartRate = 0; }
};

bool connectHeartRate() {
  if (!hrClient) {
    hrClient = BLEDevice::createClient();
    hrClient->setClientCallbacks(new ClientCallbacks());
  }
  if (!hrClient->connect(hrDevice)) return false;
  BLERemoteService* svc = hrClient->getService(HR_SERVICE);
  if (!svc) { hrClient->disconnect(); return false; }
  BLERemoteCharacteristic* ch = svc->getCharacteristic(HR_MEASUREMENT);
  if (!ch || !ch->canNotify()) { hrClient->disconnect(); return false; }
  ch->registerForNotify(onHeartRate);
  bleConnected = true;
  Serial.println("[BLE] Heart-rate strap connected");
  return true;
}

// Runs on core 0 so slow BLE scans never delay the 20 Hz UDP stream.
void bleTask(void*) {
  BLEDevice::init("ExerScape-Bike");
  BLEScan* scan = BLEDevice::getScan();
  scan->setAdvertisedDeviceCallbacks(new ScanCallbacks());
  scan->setActiveScan(true);
  for (;;) {
    if (!bleConnected) {
      if (hrDevice == nullptr) {
        scan->start(5, false);          // blocking 5 s scan
        scan->clearResults();
      }
      if (hrDevice != nullptr && !connectHeartRate()) {
        delete hrDevice; hrDevice = nullptr;
      }
    }
    vTaskDelay(pdMS_TO_TICKS(1000));
  }
}

// ----------------------------- MPU6050 (raw, no library) -------------------
#if USE_MPU6050
const uint8_t MPU = 0x68;
bool mpuOk = false;

void mpuInit() {
  Wire.begin(21, 22);
  Wire.beginTransmission(MPU);
  Wire.write(0x6B); Wire.write(0);       // wake up
  mpuOk = Wire.endTransmission() == 0;
}

float readTiltDeg() {
  if (!mpuOk) return 0;
  Wire.beginTransmission(MPU);
  Wire.write(0x3B);
  if (Wire.endTransmission(false) != 0) return 0;
  Wire.requestFrom(MPU, (uint8_t)6);
  if (Wire.available() < 6) return 0;
  int16_t ax = (Wire.read() << 8) | Wire.read();
  int16_t ay = (Wire.read() << 8) | Wire.read();
  int16_t az = (Wire.read() << 8) | Wire.read();
  (void)ax;
  return atan2f((float)ay, (float)az) * 57.2958f;   // roll (lean) in degrees
}
#endif

// ----------------------------- Helpers -------------------------------------
float readSpeedKmh() {
  noInterrupts();
  uint32_t period = wheelPeriodUs, last = wheelLastUs;
  interrupts();
  if (period == 0 || (micros() - last) > WHEEL_TIMEOUT_MS * 1000UL) return 0;
  float mps = WHEEL_CIRCUMFERENCE_M / (period / 1e6f);
  return mps * 3.6f;
}

float readCadenceRpm() {
  noInterrupts();
  uint32_t period = crankPeriodUs, last = crankLastUs;
  interrupts();
  if (period == 0 || (micros() - last) > CRANK_TIMEOUT_MS * 1000UL) return 0;
  return 60e6f / period;
}

float readSteeringDeg() {
  int raw = analogRead(STEER_PIN);
  float deg;
  if (raw >= STEER_RAW_CENTER)
    deg = (raw - STEER_RAW_CENTER) / (float)(STEER_RAW_RIGHT - STEER_RAW_CENTER) * STEER_MAX_DEG;
  else
    deg = -(STEER_RAW_CENTER - raw) / (float)(STEER_RAW_CENTER - STEER_RAW_LEFT) * STEER_MAX_DEG;
  deg = constrain(deg, -STEER_MAX_DEG, STEER_MAX_DEG);
  steerFiltered += (deg - steerFiltered) * 0.3f;            // light smoothing
  if (fabsf(steerFiltered) < 1.5f) return 0;                 // dead zone
  return steerFiltered;
}

void connectWifi() {
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);                                      // lower latency
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  Serial.print("[WiFi] Connecting");
  uint32_t start = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - start < 15000) {
    delay(250); Serial.print('.');
    digitalWrite(LED_PIN, !digitalRead(LED_PIN));
  }
  Serial.println();
  if (WiFi.status() == WL_CONNECTED) {
    Serial.printf("[WiFi] %s  broadcast %s:%u\n", WiFi.localIP().toString().c_str(),
                  WiFi.broadcastIP().toString().c_str(), UDP_PORT);
    digitalWrite(LED_PIN, HIGH);
  }
}

// ----------------------------- Setup / loop --------------------------------
void setup() {
  Serial.begin(115200);
  pinMode(LED_PIN, OUTPUT);
  pinMode(WHEEL_PIN, INPUT_PULLUP);
  pinMode(CRANK_PIN, INPUT_PULLUP);
  pinMode(BRAKE_L_PIN, INPUT_PULLUP);
  pinMode(BRAKE_R_PIN, INPUT_PULLUP);
  analogReadResolution(12);
  attachInterrupt(digitalPinToInterrupt(WHEEL_PIN), onWheel, FALLING);
  attachInterrupt(digitalPinToInterrupt(CRANK_PIN), onCrank, FALLING);
#if USE_MPU6050
  mpuInit();
#endif
  connectWifi();
  udp.begin(UDP_PORT);
  xTaskCreatePinnedToCore(bleTask, "ble", 8192, nullptr, 1, nullptr, 0);
}

void loop() {
  if (WiFi.status() != WL_CONNECTED) { digitalWrite(LED_PIN, LOW); connectWifi(); return; }

  uint32_t now = millis();
  if (now - lastSendMs < SEND_INTERVAL_MS) return;
  lastSendMs = now;

  // Stale HR (strap out of range) -> report 0, never a frozen value.
  uint16_t hr = (now - heartRateAtMs) < 3000 ? heartRate : 0;
  bool brake = digitalRead(BRAKE_L_PIN) == LOW || digitalRead(BRAKE_R_PIN) == LOW;
#if USE_MPU6050
  float tilt = readTiltDeg();
#else
  float tilt = 0;
#endif

  char buf[96];
  int n = snprintf(buf, sizeof(buf), "EXS1,%lu,%lu,%.1f,%.0f,%u,%.1f,%d,%.1f",
                   (unsigned long)seq++, (unsigned long)now, readSpeedKmh(), readCadenceRpm(),
                   hr, readSteeringDeg(), brake ? 1 : 0, tilt);
  udp.beginPacket(WiFi.broadcastIP(), UDP_PORT);
  udp.write((const uint8_t*)buf, n);
  udp.endPacket();

  if (seq % 20 == 0) {   // once a second, for calibration
    Serial.printf("%s   raw steer=%d  ble=%d\n", buf, analogRead(STEER_PIN), bleConnected);
  }
}
