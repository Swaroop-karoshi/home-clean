#pragma once
#include <Arduino.h>
#include <WebSocketsServer.h>
#include <ArduinoJson.h>
#include "RobotTypes.h"

class RobotControllerInterface {
public:
  virtual ~RobotControllerInterface() = default;
  virtual void onCommand(uint8_t clientNum, const JsonDocument& doc) = 0;
  virtual void buildTelemetry(JsonDocument& doc) = 0;
};

class CommsManager {
public:
  void init(RobotControllerInterface* controller);
  void update(uint32_t nowMs);
  void broadcastTelemetry();
  void sendError(uint8_t clientNum, const char* code, const char* message);
  void sendPong(uint8_t clientNum, uint32_t ts);

  bool isWifiConnected() const;
  String getIpAddress() const;

private:
  void setupWifi();
  void handleWsEvent(uint8_t num, WStype_t type, uint8_t* payload, size_t length);

  WebSocketsServer _ws{81};
  RobotControllerInterface* _controller = nullptr;
  uint32_t _lastTelemetryMs = 0;
  bool _apMode = false;
};
