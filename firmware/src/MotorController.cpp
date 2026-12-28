#include "MotorController.h"
#include "Config.h"

using namespace HomeCleanConfig;

void MotorController::initSafe() {
  // Configure direction & relay pins and force OFF immediately before PWM setup
  pinMode(PIN_IN1, OUTPUT);
  pinMode(PIN_IN2, OUTPUT);
  pinMode(PIN_IN3, OUTPUT);
  pinMode(PIN_IN4, OUTPUT);
  digitalWrite(PIN_IN1, LOW);
  digitalWrite(PIN_IN2, LOW);
  digitalWrite(PIN_IN3, LOW);
  digitalWrite(PIN_IN4, LOW);

  pinMode(PIN_RELAY_BRUSH_1, OUTPUT);
  pinMode(PIN_RELAY_BRUSH_2, OUTPUT);
  writeRelay(PIN_RELAY_BRUSH_1, false);
  writeRelay(PIN_RELAY_BRUSH_2, false);

  // Configure LEDC PWM for L298N ENA & ENB
  ledcSetup(PWM_CH_LEFT, PWM_FREQ_HZ, PWM_RES_BITS);
  ledcAttachPin(PIN_ENA, PWM_CH_LEFT);
  ledcWrite(PWM_CH_LEFT, 0);

  ledcSetup(PWM_CH_RIGHT, PWM_FREQ_HZ, PWM_RES_BITS);
  ledcAttachPin(PIN_ENB, PWM_CH_RIGHT);
  ledcWrite(PWM_CH_RIGHT, 0);

  _brushes = {false, false};
  _lastDir = MoveDirection::STOP;
}

void MotorController::drive(MoveDirection dir, uint8_t speed) {
  _lastDir = dir;
  switch (dir) {
    case MoveDirection::FORWARD:
      setLeftMotor(1, speed);
      setRightMotor(1, speed);
      break;
    case MoveDirection::BACKWARD:
      setLeftMotor(-1, speed);
      setRightMotor(-1, speed);
      break;
    case MoveDirection::LEFT:
      // Pivot left: left wheel backward, right wheel forward
      setLeftMotor(-1, speed);
      setRightMotor(1, speed);
      break;
    case MoveDirection::RIGHT:
      // Pivot right: left wheel forward, right wheel backward
      setLeftMotor(1, speed);
      setRightMotor(-1, speed);
      break;
    case MoveDirection::STOP:
    default:
      stopWheels();
      break;
  }
}

void MotorController::stopWheels() {
  digitalWrite(PIN_IN1, LOW);
  digitalWrite(PIN_IN2, LOW);
  digitalWrite(PIN_IN3, LOW);
  digitalWrite(PIN_IN4, LOW);
  ledcWrite(PWM_CH_LEFT, 0);
  ledcWrite(PWM_CH_RIGHT, 0);
  _lastDir = MoveDirection::STOP;
}

void MotorController::setBrushes(bool brush1, bool brush2) {
  _brushes.brush1 = brush1;
  _brushes.brush2 = brush2;
  writeRelay(PIN_RELAY_BRUSH_1, brush1);
  writeRelay(PIN_RELAY_BRUSH_2, brush2);
}

void MotorController::stopBrushes() {
  setBrushes(false, false);
}

void MotorController::emergencyCut() {
  stopWheels();
  stopBrushes();
}

void MotorController::setLeftMotor(int8_t dir, uint8_t speed) {
  if (dir > 0) {
    digitalWrite(PIN_IN1, HIGH);
    digitalWrite(PIN_IN2, LOW);
  } else if (dir < 0) {
    digitalWrite(PIN_IN1, LOW);
    digitalWrite(PIN_IN2, HIGH);
  } else {
    digitalWrite(PIN_IN1, LOW);
    digitalWrite(PIN_IN2, LOW);
    speed = 0;
  }
  ledcWrite(PWM_CH_LEFT, speed);
}

void MotorController::setRightMotor(int8_t dir, uint8_t speed) {
  if (dir > 0) {
    digitalWrite(PIN_IN3, HIGH);
    digitalWrite(PIN_IN4, LOW);
  } else if (dir < 0) {
    digitalWrite(PIN_IN3, LOW);
    digitalWrite(PIN_IN4, HIGH);
  } else {
    digitalWrite(PIN_IN3, LOW);
    digitalWrite(PIN_IN4, LOW);
    speed = 0;
  }
  ledcWrite(PWM_CH_RIGHT, speed);
}

void MotorController::writeRelay(uint8_t pin, bool on) {
  if (RELAY_ACTIVE_LOW) {
    digitalWrite(pin, on ? LOW : HIGH);
  } else {
    digitalWrite(pin, on ? HIGH : LOW);
  }
}
