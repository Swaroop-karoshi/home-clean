#pragma once
#include <Arduino.h>
#include "RobotTypes.h"

class SensorManager {
public:
  void init();
  // Non-blocking staggered polling of Front -> Left -> Right ultrasonic + IR
  void update(uint32_t nowMs);

  const SensorSnapshot& getSnapshot() const { return _snapshot; }
  bool isFrontHealthy() const { return _snapshot.front.ok; }
  bool areAllHealthy() const {
    return _snapshot.front.ok && _snapshot.left.ok && _snapshot.right.ok && _snapshot.irOk;
  }

private:
  void pollUltrasonic(uint8_t trigPin, uint8_t echoPin, UltrasonicReading& target, uint32_t nowMs);
  void pollIr();

  SensorSnapshot _snapshot{};
  uint32_t _lastPollMs = 0;
  uint8_t _activeChannel = 0; // 0 = Front, 1 = Left, 2 = Right
};
