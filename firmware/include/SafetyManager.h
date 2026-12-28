#pragma once
#include <Arduino.h>
#include "RobotTypes.h"
#include "MotorController.h"

class SafetyManager {
public:
  void initWatchdog();
  void feedWatchdog();

  // Records a valid manual move command timestamp
  void refreshManualCommand(uint32_t nowMs);

  // Evaluates safety invariants each loop tick; may cut motors & return updated state
  RobotState evaluate(
      RobotState currentState,
      const SensorSnapshot& sensors,
      const RuntimeConfig& cfg,
      MotorController& motors,
      uint32_t nowMs,
      String& faultReasonOut);

  void triggerEstop(MotorController& motors);

private:
  uint32_t _lastManualCmdMs = 0;
  bool _manualTimedOut = false;
};
