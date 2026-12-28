# HomeClean Hardware Wiring & Electrical Safety Guide

> [!CAUTION]
> **Electrical Safety First**: Never power the L298N motors or relay coils from the ESP32 `3V3` or `VIN` pins. Never connect 5V ultrasonic `ECHO` pins directly to ESP32 3.3V GPIOs without a voltage divider. Always verify your specific battery pack voltage, motor rated voltage, and regulator limits before powering on.

## 1. ESP32 DevKit V1 Pin Allocation

All chosen GPIOs avoid strapping-pin boot conflicts (`GPIO0`, `GPIO2`, `GPIO12`, `GPIO15` avoided for outputs that must not float/pull during boot) and input-only pins (`GPIO34-39` used only for inputs!).

| Subsystem | Signal | ESP32 GPIO | Direction | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **L298N Left Motor** | `ENA` (PWM) | `GPIO 14` | Output (LEDC Ch 0) | Speed control (0-255) |
| **L298N Left Motor** | `IN1` | `GPIO 27` | Output | Direction A |
| **L298N Left Motor** | `IN2` | `GPIO 26` | Output | Direction B |
| **L298N Right Motor** | `ENB` (PWM) | `GPIO 25` | Output (LEDC Ch 1) | Speed control (0-255) |
| **L298N Right Motor** | `IN3` | `GPIO 33` | Output | Direction A |
| **L298N Right Motor** | `IN4` | `GPIO 32` | Output | Direction B |
| **2-Ch Relay Module** | `RELAY_BRUSH_1` | `GPIO 16` | Output | Active-LOW or Active-HIGH (configurable in `Pins.h`) |
| **2-Ch Relay Module** | `RELAY_BRUSH_2` | `GPIO 17` | Output | Active-LOW or Active-HIGH (configurable in `Pins.h`) |
| **Ultrasonic Front** | `TRIG` | `GPIO 18` | Output | 10 us pulse |
| **Ultrasonic Front** | `ECHO` | `GPIO 34` | Input (Input-only) | **Use 1kΩ / 2kΩ voltage divider (5V -> 3.3V)** |
| **Ultrasonic Left** | `TRIG` | `GPIO 19` | Output | 10 us pulse |
| **Ultrasonic Left** | `ECHO` | `GPIO 35` | Input (Input-only) | **Use 1kΩ / 2kΩ voltage divider (5V -> 3.3V)** |
| **Ultrasonic Right** | `TRIG` | `GPIO 21` | Output | 10 us pulse |
| **Ultrasonic Right** | `ECHO` | `GPIO 36` (`VP`) | Input (Input-only) | **Use 1kΩ / 2kΩ voltage divider (5V -> 3.3V)** |
| **IR Obstacle Sensor** | `OUT` | `GPIO 39` (`VN`) | Input (Input-only) | External 10kΩ pull-up to 3.3V if open-collector |
| **Status LED** | `LED_BUILTIN` | `GPIO 2` | Output | Blinking = Wi-Fi connecting; Solid = Ready |

---

## 2. Power Distribution & Protection

```
[Battery Pack] ---> [Main Power Switch] ---> [Fuse (sized to motor stall current)]
                                                    |
                    +-------------------------------+-------------------------------+
                    |                               |                               |
                    v                               v                               v
         [L298N Motor Supply]              [2-Ch Relay Contacts]         [5V Buck Converter (LM2596 / MP1584)]
         (Battery + / GND)                 (Brush Motors Power)                    |
                                                                                   +---> [5V Rail: HC-SR04 VCC, Relay VCC]
                                                                                   +---> [ESP32 VIN (5V)]
```

### Critical Protection Checklist
1. **Common Ground**: Connect Battery `-`, L298N `GND`, Buck Converter `GND`, Relay `GND`, Sensor `GND`, and ESP32 `GND` together at a single star-ground point.
2. **Voltage Divider on `ECHO` Pins**: HC-SR04 outputs `5V` on `ECHO`. Connect `ECHO` -> `1kΩ` -> `ESP32 GPIO` -> `2kΩ` -> `GND` to step down to `3.33V`.
3. **Flyback Diodes**: Add `1N4007` or `1N5819` flyback diodes across both DC geared brush motors (cathode to `+`, anode to `-`) to suppress inductive voltage spikes when the mechanical relays open.
4. **Decoupling Capacitors**: Place a `470uF`–`1000uF` electrolytic capacitor across the L298N motor power input and a `0.1uF` ceramic capacitor across each DC motor's terminals to reduce RF/EMI noise that can reset the ESP32.
5. **Relay Polarity**: Many 2-channel opto-isolated relay boards are **Active-LOW** (`LOW` = Relay ON). Verify your module before connecting brush motors and set `RELAY_ACTIVE_LOW` in `firmware/include/Config.h`.
