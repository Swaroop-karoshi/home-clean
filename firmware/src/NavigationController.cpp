#include "NavigationController.h"
#include "Config.h"

using namespace HomeCleanConfig;

void NavigationController::reset() {
  _phase = NavPhase::CRUISE;
  _phaseStartMs = 0;
  _phaseDurationMs = 0;
  _turnDir = MoveDirection::RIGHT;
  _spotStartMs = 0;
  _spotLastSweepMs = 0;
}

void NavigationController::startAuto(MotorController& motors, const RuntimeConfig& cfg, uint32_t nowMs) {
  reset();
  _phase = NavPhase::CRUISE;
  _phaseStartMs = nowMs;
  motors.setBrushes(true, true);
}

void NavigationController::startSpot(MotorController& motors, const RuntimeConfig& cfg, uint32_t nowMs) {
  reset();
  _phase = NavPhase::CRUISE;
  _phaseStartMs = nowMs;
  _spotStartMs = nowMs;
  _spotLastSweepMs = nowMs;
  motors.setBrushes(true, true);
}

uint32_t NavigationController::getSpotRemainingSec(uint32_t nowMs) const {
  if (_spotStartMs == 0) return 0;
  uint32_t elapsedSec = (nowMs - _spotStartMs) / 1000;
  if (elapsedSec >= SPOT_CLEAN_DURATION_SEC) return 0;
  return SPOT_CLEAN_DURATION_SEC - elapsedSec;
}

bool NavigationController::update(
    RobotState state,
    const SensorSnapshot& sensors,
    const RuntimeConfig& cfg,
    MotorController& motors,
    uint32_t nowMs) {

  if (state != RobotState::CLEANING_AUTO && state != RobotState::CLEANING_SPOT) {
    return false;
  }

  // Check if Spot Cleaning timer completed
  if (state == RobotState::CLEANING_SPOT &&
      (nowMs - _spotStartMs >= SPOT_CLEAN_DURATION_SEC * 1000UL)) {
    motors.stopWheels();
    motors.stopBrushes();
    return true;
  }

  const float stopDist = static_cast<float>(cfg.obstacleThresholdCm);
  const bool frontBlocked =
      sensors.irObstacle || (sensors.front.ok && sensors.front.distanceCm <= stopDist);

  switch (_phase) {
    case NavPhase::CRUISE: {
      if (frontBlocked) {
        motors.stopWheels();
        _phase = NavPhase::BRAKE_BEFORE_TURN;
        _phaseStartMs = nowMs;
        _phaseDurationMs = 80;
        return false;
      }

      // Spot cleaning periodic localized pivot every 2.5 seconds
      if (state == RobotState::CLEANING_SPOT && (nowMs - _spotLastSweepMs >= 2500)) {
        _spotLastSweepMs = nowMs;
        _phase = NavPhase::SPOT_TURN;
        _phaseStartMs = nowMs;
        _phaseDurationMs = 350;
        _turnDir = _turnToggle ? MoveDirection::LEFT : MoveDirection::RIGHT;
        _turnToggle = !_turnToggle;
        motors.drive(_turnDir, cfg.defaultSpeed);
        return false;
      }

      // Gentle side-wall avoidance while cruising
      const float sideMargin = stopDist * 0.85f;
      if (sensors.left.ok && sensors.left.distanceCm < sideMargin) {
        motors.drive(MoveDirection::RIGHT, static_cast<uint8_t>(cfg.defaultSpeed * 0.8f));
      } else if (sensors.right.ok && sensors.right.distanceCm < sideMargin) {
        motors.drive(MoveDirection::LEFT, static_cast<uint8_t>(cfg.defaultSpeed * 0.8f));
      } else {
        // Slow down smoothly when approaching an obstacle
        uint8_t speed = cfg.defaultSpeed;
        if (sensors.front.ok && sensors.front.distanceCm < stopDist * 1.7f) {
          speed = static_cast<uint8_t>(max<int>(MIN_DRIVE_SPEED, cfg.defaultSpeed * 0.72f));
        }
        motors.drive(MoveDirection::FORWARD, speed);
      }
      break;
    }

    case NavPhase::BRAKE_BEFORE_TURN: {
      if (nowMs - _phaseStartMs >= _phaseDurationMs) {
        _phase = NavPhase::BACK_UP;
        _phaseStartMs = nowMs;
        _phaseDurationMs = 300;
        motors.drive(MoveDirection::BACKWARD, static_cast<uint8_t>(cfg.defaultSpeed * 0.85f));
      }
      break;
    }

    case NavPhase::BACK_UP: {
      if (nowMs - _phaseStartMs >= _phaseDurationMs) {
        // Choose direction with more clearance
        float leftDist = sensors.left.ok ? sensors.left.distanceCm : 0.0f;
        float rightDist = sensors.right.ok ? sensors.right.distanceCm : 0.0f;

        if (leftDist > rightDist + 5.0f && leftDist > stopDist) {
          _turnDir = MoveDirection::LEFT;
          _phaseDurationMs = 420;
        } else if (rightDist > leftDist + 5.0f && rightDist > stopDist) {
          _turnDir = MoveDirection::RIGHT;
          _phaseDurationMs = 420;
        } else {
          // Boxed in or equal clearance: alternate direction and do a wider turn
          _turnDir = _turnToggle ? MoveDirection::LEFT : MoveDirection::RIGHT;
          _turnToggle = !_turnToggle;
          _phaseDurationMs = 620;
        }

        _phase = NavPhase::TURN;
        _phaseStartMs = nowMs;
        motors.drive(_turnDir, cfg.defaultSpeed);
      }
      break;
    }

    case NavPhase::TURN:
    case NavPhase::SPOT_TURN: {
      if (nowMs - _phaseStartMs >= _phaseDurationMs) {
        _phase = NavPhase::CRUISE;
        _phaseStartMs = nowMs;
      }
      break;
    }
  }

  return false;
}
