#pragma once
#include <Arduino.h>
#include "RobotTypes.h"
#include "MotorController.h"

class NavigationController {
public:
  void reset();
  void startAuto(MotorController& motors, const RuntimeConfig& cfg, uint32_t nowMs);
  void startSpot(MotorController& motors, const RuntimeConfig& cfg, uint32_t nowMs);

  // Returns true if spot cleaning completed its timed cycle
  bool update(
      RobotState state,
      const SensorSnapshot& sensors,
      const RuntimeConfig& cfg,
      MotorController& motors,
      uint32_t nowMs);

  uint32_t getSpotRemainingSec(uint32_t nowMs) const;

private:
  enum class NavPhase : uint8_t {
    CRUISE = 0,
    BRAKE_BEFORE_TURN,
    BACK_UP,
    TURN,
    SPOT_TURN
  };

  NavPhase _phase = NavPhase::CRUISE;
  uint32_t _phaseStartMs = 0;
  uint32_t _phaseDurationMs = 0;
  MoveDirection _turnDir = MoveDirection::RIGHT;

  uint32_t _spotStartMs = 0;
  uint32_t _spotLastSweepMs = 0;
  bool _turnToggle = false;
};
