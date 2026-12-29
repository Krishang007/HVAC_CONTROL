#include <Arduino.h>
#include <DHT.h>

constexpr uint32_t period = SAMPLE_MS;
static_assert(period >= 2000 && period < 0x80000000UL, "Invalid DHT period");
DHT sensor(4, DHT11);
uint32_t lastSlot, sequence;

void setup() {
  Serial.begin(115200);
  sensor.begin();
  lastSlot = millis();
  Serial.printf("{\"event\":\"boot\",\"period_ms\":%u,\"gpio\":4}\n", period);
}

void loop() {
  const uint32_t now = millis();
  const uint32_t slots = (now - lastSlot) / period;
  if (!slots) {
    yield();
    return;
  }
  lastSlot += slots * period;
  sequence += slots;
  const float t = sensor.readTemperature();
  const float h = sensor.readHumidity();
  Serial.printf("{\"seq\":%u,\"ms\":%u,", sequence, now);
  if (isfinite(t) && isfinite(h) && h >= 0 && h <= 100) {
    Serial.printf("\"valid\":true,\"c\":%.2f,\"rh\":%.2f}\n", t, h);
  } else {
    Serial.println("\"valid\":false,\"c\":null,\"rh\":null}");
  }
}
