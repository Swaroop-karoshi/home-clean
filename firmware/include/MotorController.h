#pragma once
#include <Arduino.h>
#include "RobotTypes.h"

class MotorController {
public:
  // Must be called as early as possible in setup() to guarantee safe OFF states.
  void initSafe();

  // Differential drive movement with PWM speed (0-255).
  void drive(MoveDirection dir, uint8_t speed);

  // Immediately cuts wheel PWM and direction pins.
  void stopWheels();

  // Controls the 2-channel relay module for cleaning brushes.
  void setBrushes(bool brush1, bool brush2);
  void stopBrushes();

  // Cuts both wheels and brushes immediately (Emergency Stop / Fault).
  void emergencyCut();

  BrushState getBrushState() const { return _brushes; }
  MoveDirection getLastDirection() const { return _lastDir; }

private:
  void setLeftMotor(int8_t dir, uint8_t speed);
  void setRightMotor(int8_t dir, uint8_t speed);
  void writeRelay(uint8_t pin, bool on);

  BrushState _brushes{};
  MoveDirection _lastDir = MoveDirection::STOP;
};
