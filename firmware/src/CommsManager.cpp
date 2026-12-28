#include "CommsManager.h"
#include "Config.h"
#include <WiFi.h>

using namespace HomeCleanConfig;

void CommsManager::init(RobotControllerInterface* controller) {
  _controller = controller;
  setupWifi();

  _ws.begin();
  _ws.onEvent([this](uint8_t num, WStype_t type, uint8_t* payload, size_t length) {
    this->handleWsEvent(num, type, payload, length);
  });
}

void CommsManager::setupWifi() {
  WiFi.mode(WIFI_STA);
  WiFi.setHostname("homeclean-robot");
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  Serial.printf("[WiFi] Connecting to %s", WIFI_SSID);
  uint32_t startMs = millis();
  while (WiFi.status() != WL_CONNECTED && (millis() - startMs < WIFI_CONNECT_TIMEOUT_MS)) {
    delay(250);
    digitalWrite(PIN_STATUS_LED, !digitalRead(PIN_STATUS_LED));
    Serial.print(".");
  }
  Serial.println();

  if (WiFi.status() == WL_CONNECTED) {
    _apMode = false;
    digitalWrite(PIN_STATUS_LED, HIGH);
    Serial.printf("[WiFi] Connected! IP: %s\n", WiFi.localIP().toString().c_str());
    return;
  }

  if (AP_FALLBACK_ENABLED) {
    _apMode = true;
    WiFi.mode(WIFI_AP);
    WiFi.softAP(AP_SSID, AP_PASSWORD);
    digitalWrite(PIN_STATUS_LED, HIGH);
    Serial.printf("[WiFi] STA failed. AP started: %s | IP: %s\n",
                  AP_SSID, WiFi.softAPIP().toString().c_str());
  } else {
    digitalWrite(PIN_STATUS_LED, LOW);
    Serial.println("[WiFi] Connection failed and AP fallback disabled.");
  }
}

bool CommsManager::isWifiConnected() const {
  return _apMode || (WiFi.status() == WL_CONNECTED);
}

String CommsManager::getIpAddress() const {
  return _apMode ? WiFi.softAPIP().toString() : WiFi.localIP().toString();
}

void CommsManager::update(uint32_t nowMs) {
  _ws.loop();

  if (nowMs - _lastTelemetryMs >= TELEMETRY_INTERVAL_MS) {
    _lastTelemetryMs = nowMs;
    if (_ws.connectedClients() > 0) {
      broadcastTelemetry();
    }
  }
}

void CommsManager::broadcastTelemetry() {
  if (_controller == nullptr || _ws.connectedClients() == 0) return;

  JsonDocument doc;
  _controller->buildTelemetry(doc);
  String out;
  serializeJson(doc, out);
  _ws.broadcastTXT(out);
}

void CommsManager::sendError(uint8_t clientNum, const char* code, const char* message) {
  JsonDocument doc;
  doc["type"] = "error";
  doc["code"] = code;
  doc["message"] = message;
  String out;
  serializeJson(doc, out);
  _ws.sendTXT(clientNum, out);
}

void CommsManager::sendPong(uint8_t clientNum, uint32_t ts) {
  JsonDocument doc;
  doc["type"] = "pong";
  doc["ts"] = ts;
  String out;
  serializeJson(doc, out);
  _ws.sendTXT(clientNum, out);
}

void CommsManager::handleWsEvent(uint8_t num, WStype_t type, uint8_t* payload, size_t length) {
  switch (type) {
    case WStype_CONNECTED: {
      IPAddress ip = _ws.remoteIP(num);
      Serial.printf("[WS] Client #%u connected from %s\n", num, ip.toString().c_str());
      broadcastTelemetry();
      break;
    }
    case WStype_DISCONNECTED:
      Serial.printf("[WS] Client #%u disconnected\n", num);
      break;

    case WStype_TEXT: {
      if (_controller == nullptr) return;
      JsonDocument doc;
      DeserializationError err = deserializeJson(doc, payload, length);
      if (err) {
        sendError(num, "INVALID_JSON", "Malformed JSON command");
        return;
      }
      _controller->onCommand(num, doc);
      break;
    }

    default:
      break;
  }
}
