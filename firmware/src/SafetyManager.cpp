#include "SafetyManager.h"
#include "Config.h"
#include <esp_task_wdt.h>

using namespace HomeCleanConfig;

void SafetyManager::initWatchdog() {
  esp_task_wdt_init(WATCHDOG_TIMEOUT_SEC, true);
  esp_task_wdt_add(nullptr);
}

void SafetyManager::feedWatchdog() {
  esp_task_wdt_reset();
}

void SafetyManager::refreshManualCommand(uint32_t nowMs) {
  _lastManualCmdMs = nowMs;
  _manualTimedOut = false;
}

void SafetyManager::triggerEstop(MotorController& motors) {
  motors.emergencyCut();
}

RobotState SafetyManager::evaluate(
    RobotState currentState,
    const SensorSnapshot& sensors,
    const RuntimeConfig& cfg,
    MotorController& motors,
    uint32_t nowMs,
    String& faultReasonOut) {

  if (currentState == RobotState::EMERGENCY_STOP) {
    motors.emergencyCut();
    return RobotState::EMERGENCY_STOP;
  }

  // Manual dead-man's switch timeout
  if (currentState == RobotState::MANUAL) {
    if (motors.getLastDirection() != MoveDirection::STOP &&
        (nowMs - _lastManualCmdMs > cfg.manualTimeoutMs)) {
      motors.stopWheels();
      _manualTimedOut = true;
    }

    // Prevent manual forward collision if IR obstacle is active
    if (motors.getLastDirection() == MoveDirection::FORWARD && sensors.irObstacle) {
      motors.stopWheels();
    }
  }

  // Autonomous sensor health check: never drive blind if front ultrasonic fails
  if (currentState == RobotState::CLEANING_AUTO || currentState == RobotState::CLEANING_SPOT) {
    if (!sensors.front.ok && (nowMs > 3000)) {
      motors.emergencyCut();
      faultReasonOut = "Front ultrasonic sensor failure/timeout";
      return RobotState::FAULT;
    }
  }

  return currentState;
}
