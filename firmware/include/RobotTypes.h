#pragma once
#include <Arduino.h>

enum class RobotState : uint8_t {
  IDLE = 0,
  CLEANING_AUTO,
  CLEANING_SPOT,
  MANUAL,
  PAUSED,
  EMERGENCY_STOP,
  FAULT
};

enum class CleaningMode : uint8_t {
  AUTO = 0,
  MANUAL,
  SPOT
};

enum class MoveDirection : uint8_t {
  STOP = 0,
  FORWARD,
  BACKWARD,
  LEFT,
  RIGHT
};

struct UltrasonicReading {
  float distanceCm = 0.0f;
  bool ok = false;
  uint8_t consecutiveFailures = 0;
  uint32_t lastSuccessMs = 0;
};

struct SensorSnapshot {
  UltrasonicReading front;
  UltrasonicReading left;
  UltrasonicReading right;
  bool irObstacle = false;
  bool irOk = true;
};

struct BrushState {
  bool brush1 = false;
  bool brush2 = false;
};

struct RuntimeConfig {
  uint16_t obstacleThresholdCm = 25;
  uint16_t manualTimeoutMs = 600;
  uint8_t defaultSpeed = 185;
};

inline const char* robotStateToString(RobotState state) {
  switch (state) {
    case RobotState::IDLE: return "IDLE";
    case RobotState::CLEANING_AUTO: return "CLEANING_AUTO";
    case RobotState::CLEANING_SPOT: return "CLEANING_SPOT";
    case RobotState::MANUAL: return "MANUAL";
    case RobotState::PAUSED: return "PAUSED";
    case RobotState::EMERGENCY_STOP: return "EMERGENCY_STOP";
    case RobotState::FAULT: return "FAULT";
  }
  return "UNKNOWN";
}

inline const char* cleaningModeToString(CleaningMode mode) {
  switch (mode) {
    case CleaningMode::AUTO: return "auto";
    case CleaningMode::MANUAL: return "manual";
    case CleaningMode::SPOT: return "spot";
  }
  return "auto";
}
