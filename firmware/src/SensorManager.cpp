#include "SensorManager.h"
#include "Config.h"

using namespace HomeCleanConfig;

void SensorManager::init() {
  pinMode(PIN_US_FRONT_TRIG, OUTPUT);
  pinMode(PIN_US_FRONT_ECHO, INPUT);
  digitalWrite(PIN_US_FRONT_TRIG, LOW);

  pinMode(PIN_US_LEFT_TRIG, OUTPUT);
  pinMode(PIN_US_LEFT_ECHO, INPUT);
  digitalWrite(PIN_US_LEFT_TRIG, LOW);

  pinMode(PIN_US_RIGHT_TRIG, OUTPUT);
  pinMode(PIN_US_RIGHT_ECHO, INPUT);
  digitalWrite(PIN_US_RIGHT_TRIG, LOW);

  pinMode(PIN_IR_OBSTACLE, INPUT);
}

void SensorManager::update(uint32_t nowMs) {
  // Always sample IR (instant digital read)
  pollIr();

  // Staggered ultrasonic polling prevents 40kHz acoustic crosstalk
  if (nowMs - _lastPollMs < SENSOR_POLL_INTERVAL_MS) {
    return;
  }
  _lastPollMs = nowMs;

  switch (_activeChannel) {
    case 0:
      pollUltrasonic(PIN_US_FRONT_TRIG, PIN_US_FRONT_ECHO, _snapshot.front, nowMs);
      break;
    case 1:
      pollUltrasonic(PIN_US_LEFT_TRIG, PIN_US_LEFT_ECHO, _snapshot.left, nowMs);
      break;
    case 2:
      pollUltrasonic(PIN_US_RIGHT_TRIG, PIN_US_RIGHT_ECHO, _snapshot.right, nowMs);
      break;
  }
  _activeChannel = (_activeChannel + 1) % 3;
}

void SensorManager::pollUltrasonic(uint8_t trigPin, uint8_t echoPin, UltrasonicReading& target, uint32_t nowMs) {
  digitalWrite(trigPin, LOW);
  delayMicroseconds(2);
  digitalWrite(trigPin, HIGH);
  delayMicroseconds(10);
  digitalWrite(trigPin, LOW);

  uint32_t durationUs = pulseIn(echoPin, HIGH, ULTRASONIC_PULSE_TIMEOUT_US);
  if (durationUs == 0) {
    if (target.consecutiveFailures < 255) {
      target.consecutiveFailures++;
    }
    if (target.consecutiveFailures >= MAX_SENSOR_TIMEOUTS_BEFORE_FAULT) {
      target.ok = false;
    }
    return;
  }

  float rawCm = (durationUs * 0.0343f) * 0.5f;
  if (rawCm < ULTRASONIC_MIN_CM || rawCm > ULTRASONIC_MAX_CM) {
    if (target.consecutiveFailures < 255) {
      target.consecutiveFailures++;
    }
    if (target.consecutiveFailures >= MAX_SENSOR_TIMEOUTS_BEFORE_FAULT) {
      target.ok = false;
    }
    return;
  }

  // Exponential moving average for smooth reactive navigation without lag
  if (!target.ok) {
    target.distanceCm = rawCm;
  } else {
    target.distanceCm = (0.65f * rawCm) + (0.35f * target.distanceCm);
  }
  target.ok = true;
  target.consecutiveFailures = 0;
  target.lastSuccessMs = nowMs;
}

void SensorManager::pollIr() {
  int raw = digitalRead(PIN_IR_OBSTACLE);
  _snapshot.irObstacle = IR_ACTIVE_LOW ? (raw == LOW) : (raw == HIGH);
  _snapshot.irOk = true;
}
