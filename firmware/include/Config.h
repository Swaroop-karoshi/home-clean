#pragma once
#include <Arduino.h>

namespace HomeCleanConfig {

// Firmware Metadata
constexpr const char* FW_VERSION = "1.0.0";

// ---------------------------------------------------------------------------
// Wi-Fi Configuration
// Replace with your local Wi-Fi credentials or enable AP_FALLBACK_ENABLED
// so the robot creates a local hotspot ("HomeClean-Robot") if STA fails.
// ---------------------------------------------------------------------------
constexpr const char* WIFI_SSID = "YOUR_WIFI_SSID";
constexpr const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";
constexpr bool AP_FALLBACK_ENABLED = true;
constexpr const char* AP_SSID = "HomeClean-Robot";
constexpr const char* AP_PASSWORD = "homeclean123"; // Min 8 chars for WPA2
constexpr uint32_t WIFI_CONNECT_TIMEOUT_MS = 12000;
constexpr uint16_t WS_PORT = 81;

// ---------------------------------------------------------------------------
// Hardware Pinout (ESP32 DevKit V1)
// ---------------------------------------------------------------------------
// L298N Left Motor
constexpr uint8_t PIN_ENA = 14;
constexpr uint8_t PIN_IN1 = 27;
constexpr uint8_t PIN_IN2 = 26;

// L298N Right Motor
constexpr uint8_t PIN_ENB = 25;
constexpr uint8_t PIN_IN3 = 33;
constexpr uint8_t PIN_IN4 = 32;

// 2-Channel Relay Module (Cleaning Brushes)
constexpr uint8_t PIN_RELAY_BRUSH_1 = 16;
constexpr uint8_t PIN_RELAY_BRUSH_2 = 17;
// Set true for opto-isolated Active-LOW relay boards; false for Active-HIGH
constexpr bool RELAY_ACTIVE_LOW = true;

// Ultrasonic Sensors (HC-SR04) - ECHO pins MUST have 5V->3.3V voltage dividers
constexpr uint8_t PIN_US_FRONT_TRIG = 18;
constexpr uint8_t PIN_US_FRONT_ECHO = 34;

constexpr uint8_t PIN_US_LEFT_TRIG = 19;
constexpr uint8_t PIN_US_LEFT_ECHO = 35;

constexpr uint8_t PIN_US_RIGHT_TRIG = 21;
constexpr uint8_t PIN_US_RIGHT_ECHO = 36;

// IR Obstacle Sensor
constexpr uint8_t PIN_IR_OBSTACLE = 39;
// Most FC-51 / TCRT5000 IR obstacle modules output LOW when obstacle detected
constexpr bool IR_ACTIVE_LOW = true;

// Built-in Status LED
constexpr uint8_t PIN_STATUS_LED = 2;

// ---------------------------------------------------------------------------
// PWM & Timing Constants
// ---------------------------------------------------------------------------
constexpr uint8_t PWM_CH_LEFT = 0;
constexpr uint8_t PWM_CH_RIGHT = 1;
constexpr uint32_t PWM_FREQ_HZ = 20000; // 20 kHz (above audible motor whine)
constexpr uint8_t PWM_RES_BITS = 8;

constexpr uint32_t SENSOR_POLL_INTERVAL_MS = 35; // Staggered 3-sensor cycle (~105ms full sweep)
constexpr uint32_t TELEMETRY_INTERVAL_MS = 200;  // 5 Hz telemetry broadcast
constexpr uint32_t WATCHDOG_TIMEOUT_SEC = 5;

// ---------------------------------------------------------------------------
// Default Safety & Navigation Limits
// ---------------------------------------------------------------------------
constexpr uint16_t DEFAULT_OBSTACLE_THRESHOLD_CM = 25;
constexpr uint16_t MIN_OBSTACLE_THRESHOLD_CM = 10;
constexpr uint16_t MAX_OBSTACLE_THRESHOLD_CM = 80;

constexpr uint16_t DEFAULT_MANUAL_TIMEOUT_MS = 600;
constexpr uint16_t MIN_MANUAL_TIMEOUT_MS = 200;
constexpr uint16_t MAX_MANUAL_TIMEOUT_MS = 2000;

constexpr uint8_t DEFAULT_DRIVE_SPEED = 185;
constexpr uint8_t MIN_DRIVE_SPEED = 90;
constexpr uint8_t MAX_DRIVE_SPEED = 255;

constexpr uint32_t SPOT_CLEAN_DURATION_SEC = 120; // 2 minutes
constexpr uint8_t MAX_SENSOR_TIMEOUTS_BEFORE_FAULT = 6;
constexpr float ULTRASONIC_MIN_CM = 2.0f;
constexpr float ULTRASONIC_MAX_CM = 400.0f;
constexpr uint32_t ULTRASONIC_PULSE_TIMEOUT_US = 25000; // ~4.2m max

} // namespace HomeCleanConfig
