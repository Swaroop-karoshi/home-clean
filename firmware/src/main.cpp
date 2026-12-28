#include <Arduino.h>
#include <WiFi.h>
#include "Config.h"
#include "RobotTypes.h"
#include "MotorController.h"
#include "SensorManager.h"
#include "NavigationController.h"
#include "SafetyManager.h"
#include "CommsManager.h"

using namespace HomeCleanConfig;

class HomeCleanRobot : public RobotControllerInterface {
public:
  void begin() {
    // 1. Force motors & relays OFF before anything else
    _motors.initSafe();

    pinMode(PIN_STATUS_LED, OUTPUT);
    digitalWrite(PIN_STATUS_LED, LOW);

    Serial.begin(115200);
    delay(100);
    Serial.printf("\n=== HomeClean Firmware v%s ===\n", FW_VERSION);

    _sensors.init();
    _comms.init(this);
    _safety.initWatchdog();
  }

  void tick() {
    const uint32_t nowMs = millis();

    _sensors.update(nowMs);

    // Evaluate safety invariants
    String faultReason;
    RobotState nextState = _safety.evaluate(
        _state, _sensors.getSnapshot(), _config, _motors, nowMs, faultReason);

    if (nextState != _state) {
      _state = nextState;
      _faultReason = faultReason;
      _sessionActive = false;
      _comms.broadcastTelemetry();
    }

    // Run autonomous navigation if active
    if (_state == RobotState::CLEANING_AUTO || _state == RobotState::CLEANING_SPOT) {
      bool spotDone = _nav.update(
          _state, _sensors.getSnapshot(), _config, _motors, nowMs);
      if (spotDone) {
        _state = RobotState::IDLE;
        _sessionActive = false;
        _comms.broadcastTelemetry();
      }
    }

    _comms.update(nowMs);
    _safety.feedWatchdog();
  }

  void onCommand(uint8_t clientNum, const JsonDocument& doc) override {
    const char* type = doc["type"] | "";
    if (strlen(type) == 0) {
      _comms.sendError(clientNum, "INVALID_COMMAND", "Missing command type");
      return;
    }

    const uint32_t nowMs = millis();

    if (strcmp(type, "ping") == 0) {
      _comms.sendPong(clientNum, doc["ts"] | 0);
      return;
    }

    if (strcmp(type, "get_status") == 0) {
      _comms.broadcastTelemetry();
      return;
    }

    if (strcmp(type, "estop") == 0) {
      _safety.triggerEstop(_motors);
      _state = RobotState::EMERGENCY_STOP;
      _faultReason = "Emergency stop triggered by user";
      _sessionActive = false;
      _comms.broadcastTelemetry();
      return;
    }

    if (strcmp(type, "reset_estop") == 0) {
      _motors.emergencyCut();
      _state = RobotState::IDLE;
      _faultReason = "";
      _sessionActive = false;
      _comms.broadcastTelemetry();
      return;
    }

    // Reject motion/mode commands while E-Stop or Fault is active
    if (_state == RobotState::EMERGENCY_STOP || _state == RobotState::FAULT) {
      _comms.sendError(clientNum, "ESTOP_ACTIVE",
                       "Clear emergency stop or fault before issuing commands");
      return;
    }

    if (strcmp(type, "set_mode") == 0) {
      const char* modeStr = doc["mode"] | "";
      _motors.stopWheels();
      if (strcmp(modeStr, "auto") == 0) {
        _mode = CleaningMode::AUTO;
        _state = RobotState::IDLE;
        _motors.stopBrushes();
      } else if (strcmp(modeStr, "manual") == 0) {
        _mode = CleaningMode::MANUAL;
        _state = RobotState::MANUAL;
        _safety.refreshManualCommand(nowMs);
      } else if (strcmp(modeStr, "spot") == 0) {
        _mode = CleaningMode::SPOT;
        _state = RobotState::IDLE;
        _motors.stopBrushes();
      } else {
        _comms.sendError(clientNum, "INVALID_PARAM", "Unknown cleaning mode");
        return;
      }
      _sessionActive = false;
      _comms.broadcastTelemetry();
      return;
    }

    if (strcmp(type, "start") == 0) {
      const char* modeStr = doc["mode"] | cleaningModeToString(_mode);
      if (strcmp(modeStr, "spot") == 0) {
        _mode = CleaningMode::SPOT;
        _state = RobotState::CLEANING_SPOT;
        _sessionStartMs = nowMs;
        _sessionActive = true;
        _nav.startSpot(_motors, _config, nowMs);
      } else {
        _mode = CleaningMode::AUTO;
        _state = RobotState::CLEANING_AUTO;
        _sessionStartMs = nowMs;
        _sessionActive = true;
        _nav.startAuto(_motors, _config, nowMs);
      }
      _comms.broadcastTelemetry();
      return;
    }

    if (strcmp(type, "pause") == 0) {
      if (_state == RobotState::CLEANING_AUTO || _state == RobotState::CLEANING_SPOT) {
        _motors.emergencyCut();
        _state = RobotState::PAUSED;
        _comms.broadcastTelemetry();
      }
      return;
    }

    if (strcmp(type, "stop") == 0) {
      _motors.emergencyCut();
      _nav.reset();
      _state = RobotState::IDLE;
      _sessionActive = false;
      _comms.broadcastTelemetry();
      return;
    }

    if (strcmp(type, "move") == 0) {
      if (_state != RobotState::MANUAL) {
        _comms.sendError(clientNum, "WRONG_MODE", "Switch to manual mode before sending move commands");
        return;
      }
      const char* dirStr = doc["dir"] | "stop";
      int rawSpeed = doc["speed"] | static_cast<int>(_config.defaultSpeed);
      uint8_t speed = static_cast<uint8_t>(constrain(rawSpeed, 0, 255));

      MoveDirection dir = MoveDirection::STOP;
      if (strcmp(dirStr, "forward") == 0) dir = MoveDirection::FORWARD;
      else if (strcmp(dirStr, "backward") == 0) dir = MoveDirection::BACKWARD;
      else if (strcmp(dirStr, "left") == 0) dir = MoveDirection::LEFT;
      else if (strcmp(dirStr, "right") == 0) dir = MoveDirection::RIGHT;
      else if (strcmp(dirStr, "stop") == 0) dir = MoveDirection::STOP;
      else {
        _comms.sendError(clientNum, "INVALID_PARAM", "Invalid move direction");
        return;
      }

      if (dir == MoveDirection::FORWARD && _sensors.getSnapshot().irObstacle) {
        _motors.stopWheels();
        _comms.sendError(clientNum, "OBSTACLE_BLOCK", "IR obstacle detected ahead");
        return;
      }

      _safety.refreshManualCommand(nowMs);
      _motors.drive(dir, speed);
      return;
    }

    if (strcmp(type, "set_brushes") == 0) {
      bool b1 = doc["brush1"] | _motors.getBrushState().brush1;
      bool b2 = doc["brush2"] | _motors.getBrushState().brush2;
      _motors.setBrushes(b1, b2);
      _comms.broadcastTelemetry();
      return;
    }

    if (strcmp(type, "set_config") == 0) {
      if (doc["obstacleThresholdCm"].is<int>()) {
        _config.obstacleThresholdCm = constrain(
            doc["obstacleThresholdCm"].as<int>(),
            MIN_OBSTACLE_THRESHOLD_CM, MAX_OBSTACLE_THRESHOLD_CM);
      }
      if (doc["manualTimeoutMs"].is<int>()) {
        _config.manualTimeoutMs = constrain(
            doc["manualTimeoutMs"].as<int>(),
            MIN_MANUAL_TIMEOUT_MS, MAX_MANUAL_TIMEOUT_MS);
      }
      if (doc["defaultSpeed"].is<int>()) {
        _config.defaultSpeed = constrain(
            doc["defaultSpeed"].as<int>(),
            MIN_DRIVE_SPEED, MAX_DRIVE_SPEED);
      }
      _comms.broadcastTelemetry();
      return;
    }

    _comms.sendError(clientNum, "INVALID_COMMAND", "Unrecognized command type");
  }

  void buildTelemetry(JsonDocument& doc) override {
    const uint32_t nowMs = millis();
    const SensorSnapshot& s = _sensors.getSnapshot();
    const BrushState b = _motors.getBrushState();

    doc["type"] = "telemetry";
    doc["fwVersion"] = FW_VERSION;
    doc["uptimeMs"] = nowMs;
    doc["state"] = robotStateToString(_state);
    doc["mode"] = cleaningModeToString(_mode);
    doc["estop"] = (_state == RobotState::EMERGENCY_STOP);
    if (_faultReason.length() > 0) {
      doc["faultReason"] = _faultReason;
    } else {
      doc["faultReason"] = nullptr;
    }

    // Honest hardware reporting: no voltage/current sensor in initial BOM
    doc["batterySupported"] = false;
    doc["batteryPercent"] = nullptr;

    JsonObject brushes = doc["brushes"].to<JsonObject>();
    brushes["brush1"] = b.brush1;
    brushes["brush2"] = b.brush2;

    JsonObject sensors = doc["sensors"].to<JsonObject>();
    sensors["frontCm"] = s.front.ok ? serialized(String(s.front.distanceCm, 1)) : serialized("null");
    sensors["frontOk"] = s.front.ok;
    sensors["leftCm"] = s.left.ok ? serialized(String(s.left.distanceCm, 1)) : serialized("null");
    sensors["leftOk"] = s.left.ok;
    sensors["rightCm"] = s.right.ok ? serialized(String(s.right.distanceCm, 1)) : serialized("null");
    sensors["rightOk"] = s.right.ok;
    sensors["irObstacle"] = s.irObstacle;
    sensors["irOk"] = s.irOk;

    JsonObject session = doc["session"].to<JsonObject>();
    session["active"] = _sessionActive;
    session["mode"] = cleaningModeToString(_mode);
    session["elapsedSec"] = _sessionActive ? ((nowMs - _sessionStartMs) / 1000) : 0;

    JsonObject cfg = doc["config"].to<JsonObject>();
    cfg["obstacleThresholdCm"] = _config.obstacleThresholdCm;
    cfg["manualTimeoutMs"] = _config.manualTimeoutMs;
    cfg["defaultSpeed"] = _config.defaultSpeed;

    doc["wifiRssi"] = WiFi.status() == WL_CONNECTED ? WiFi.RSSI() : 0;
  }

private:
  MotorController _motors;
  SensorManager _sensors;
  NavigationController _nav;
  SafetyManager _safety;
  CommsManager _comms;

  RobotState _state = RobotState::IDLE;
  CleaningMode _mode = CleaningMode::AUTO;
  RuntimeConfig _config{};
  String _faultReason;

  bool _sessionActive = false;
  uint32_t _sessionStartMs = 0;
};

HomeCleanRobot robot;

void setup() {
  robot.begin();
}

void loop() {
  robot.tick();
}
