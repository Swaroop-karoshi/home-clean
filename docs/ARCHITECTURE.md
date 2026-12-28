# HomeClean System Architecture

## 1. Architectural Principles

HomeClean is engineered as a decoupled, safety-first smart-home robotics ecosystem:

1. **Local-First Real-Time Control**: All motion, obstacle avoidance, sensor reading, and safety interlocks execute deterministically on the **ESP32 DevKit V1**. The Flutter mobile app communicates directly with the ESP32 over local Wi-Fi using WebSockets (`ws://<robot-ip>:81/ws`). Real-time robot control **never** depends on Supabase or an internet connection.
2. **Autonomous Continuity**: Once started in `AUTO` or `SPOT` mode, the robot continues operating autonomously even if the phone disconnects or goes to sleep, governed by its onboard safety policy.
3. **Manual Dead-Man's Switch**: In `MANUAL` mode, continuous movement requires periodic keepalive/drive commands from the app. If communication drops or the command times out (default `600 ms`), the ESP32 halts all wheel motors immediately.
4. **Honest Telemetry**: The firmware never fabricates sensor values or battery percentages. Unavailable or timed-out sensors report explicit health flags (`ok: false`), and unsupported hardware (such as battery voltage sensing on the initial BOM) reports `batterySupported: false, batteryPercent: null`.
5. **Cloud Offloading**: **Supabase** (PostgreSQL + Auth + RLS) stores user profiles, registered robots, cleaning session history, and aggregated analytics. The Flutter app caches/queues session records locally when offline and syncs to Supabase when authenticated and online.

---

## 2. System Topology

```
+-----------------------------------+          Local Wi-Fi (WebSocket :81/ws)
|       Flutter Mobile App          | <======================================> +---------------------------+
|  (Riverpod + GoRouter + fl_chart) |                                          |     ESP32 DevKit V1       |
+-----------------------------------+                                          |  - FreeRTOS / Arduino C++ |
                 |                                                             |  - Reactive Navigation    |
                 | HTTPS / REST (When online)                                  |  - Safety Watchdog        |
                 v                                                             |  - L298N + 2-Ch Relay     |
+-----------------------------------+                                          |  - 3x HC-SR04 + 1x IR     |
|        Supabase Cloud             |                                          +---------------------------+
|  - PostgreSQL + RLS               |
|  - Auth (Email / Anonymous-opt)   |
|  - Cleaning Sessions & Analytics  |
+-----------------------------------+
```

---

## 3. WebSocket Communication Protocol (v1)

Transport: WebSocket text frames (JSON), port `81`, path `/ws` (or root `/`).

### 3.1 App -> ESP32 Commands

Every command includes `type` and optional `seq` (sequence number) for acknowledgment/debugging.

| `type` | Payload Fields | Description |
| :--- | :--- | :--- |
| `ping` | `{ "type": "ping", "ts": 123456 }` | Heartbeat from app; ESP32 replies with `pong`. |
| `set_mode` | `{ "type": "set_mode", "mode": "auto" \| "manual" \| "spot" }` | Switch operating mode (rejected if E-Stop active). |
| `start` | `{ "type": "start", "mode": "auto" \| "spot" }` | Start autonomous or spot cleaning. |
| `pause` | `{ "type": "pause" }` | Pause active cleaning; stops wheels & brushes safely. |
| `stop` | `{ "type": "stop" }` | Stop cleaning and return to `IDLE`. |
| `move` | `{ "type": "move", "dir": "forward" \| "backward" \| "left" \| "right" \| "stop", "speed": 0-255 }` | Manual movement command (valid only in `MANUAL` mode). Refreshes manual watchdog timer. |
| `set_brushes` | `{ "type": "set_brushes", "brush1": bool, "brush2": bool }` | Individual control of cleaning brush relays (rejected if E-Stop active). |
| `estop` | `{ "type": "estop" }` | Immediately latches `EMERGENCY_STOP`, cuts PWM & relays. |
| `reset_estop` | `{ "type": "reset_estop" }` | Clears `EMERGENCY_STOP` latch and transitions to `IDLE`. |
| `set_config` | `{ "type": "set_config", "obstacleThresholdCm": int, "manualTimeoutMs": int, "defaultSpeed": int }` | Updates runtime safety/navigation parameters. |
| `get_status` | `{ "type": "get_status" }` | Requests immediate full telemetry frame. |

### 3.2 ESP32 -> App Telemetry & Events

Broadcast at `5 Hz` (every `200 ms`) while clients are connected, and immediately on state transitions.

```json
{
  "type": "telemetry",
  "fwVersion": "1.0.0",
  "uptimeMs": 45210,
  "state": "IDLE | CLEANING_AUTO | CLEANING_SPOT | MANUAL | PAUSED | EMERGENCY_STOP | FAULT",
  "mode": "auto | manual | spot",
  "estop": false,
  "faultReason": null,
  "batterySupported": false,
  "batteryPercent": null,
  "brushes": {
    "brush1": false,
    "brush2": false
  },
  "sensors": {
    "frontCm": 42.5,
    "frontOk": true,
    "leftCm": 78.0,
    "leftOk": true,
    "rightCm": 65.2,
    "rightOk": true,
    "irObstacle": false,
    "irOk": true
  },
  "session": {
    "active": false,
    "mode": "auto",
    "elapsedSec": 0
  },
  "config": {
    "obstacleThresholdCm": 25,
    "manualTimeoutMs": 600,
    "defaultSpeed": 180
  },
  "wifiRssi": -54
}
```

Command errors return:
```json
{
  "type": "error",
  "code": "INVALID_COMMAND | ESTOP_ACTIVE | WRONG_MODE | INVALID_PARAM",
  "message": "Human-readable explanation"
}
```

---

## 4. Robot State Machine & Safety Policy

```
             +--------+
             |  BOOT  | (Motors & relays forced OFF before Wi-Fi init)
             +--------+
                 |
                 v
             +--------+  start(auto/spot)  +---------------------+
   +-------->|  IDLE  |------------------->| CLEANING_AUTO/SPOT  |
   |         +--------+                    +---------------------+
   |           |    ^                        |           |
   |  set_mode |    | stop()          pause()|           | stop() / spot_done
   |  (manual) v    |                        v           |
   |         +--------+                    +--------+    |
   |         | MANUAL |                    | PAUSED |<---+
   |         +--------+                    +--------+
   |           |                                |
   |           +-------(estop / fault)----------+
   |                            |
   |                            v
   |                  +------------------+
   +------------------| EMERGENCY_STOP / |
     reset_estop()    |      FAULT       |
                      +------------------+
```

### Safety Guarantees
- **Boot-Safe Initialization**: Motor driver pins (`IN1..IN4`, `ENA`, `ENB`) and brush relay pins (`RELAY1`, `RELAY2`) are configured as `OUTPUT` and driven to their `OFF` state as the very first instructions in `setup()`.
- **Manual Dead-Man's Switch**: In `MANUAL` state, if no `move` command arrives within `manualTimeoutMs` (default `600 ms`, clamped `200..2000 ms`), wheel motors are stopped immediately.
- **Sensor Fault Handling**:
  - Ultrasonic readings are filtered and validated (`2 cm` to `400 cm`). Consecutive timeouts (`>= 5`) mark that sensor `ok: false`.
  - In `CLEANING_AUTO` or `CLEANING_SPOT`, if the **front ultrasonic** AND **IR sensor** both fail or the front sensor fails while moving forward, the robot halts wheels & brushes and enters `FAULT` (`"Front sensor failure"`) rather than driving blind.
- **IR Safety Override**: If the IR sensor triggers (`irObstacle == true`) while moving forward in `AUTO`, `SPOT`, or `MANUAL`, forward motion is immediately blocked/reversed.
- **Hardware Watchdog**: ESP32 Task Watchdog Timer (`esp_task_wdt`) resets the MCU cleanly if the control loop ever hangs, and boot-safe initialization ensures motors stay off after reset.
- **Network Security**: ESP32 WebSocket server binds only to the local Wi-Fi interface and is never port-forwarded or exposed to the public internet.

---

## 5. Hardware Capabilities & Upgrade Roadmap

### Current Hardware Boundaries
| Component | Capability | Limitation |
| :--- | :--- | :--- |
| **3x HC-SR04 Ultrasonic** | Front, Left, Right distance (`2-400 cm`) | Wide beam cone; soft fabrics/angled walls may scatter echoes. |
| **1x IR Obstacle Sensor** | Short-range binary front obstacle/bumper | No distance measurement; affected by bright sunlight or dark matte surfaces. |
| **2x DC Wheel Motors + L298N** | Differential drive + PWM speed | No wheel encoders -> no odometry, no SLAM, no straight-line PID correction. |
| **2x DC Geared Brush Motors + 2-Ch Relay** | Independent ON/OFF brush control | No PWM speed control on brushes; relay switching only. |
| **Rechargeable Battery** | Powers motors and logic (via buck/regulator) | **No voltage/current sensor** in initial BOM -> battery % cannot be measured. |

### Recommended Hardware Upgrades (Future Phases)
1. **Battery Monitoring**: Voltage divider + ADC (with protection) or **INA219** I2C current/voltage sensor -> enables real battery percentage, low-battery auto-stop, and charging dock detection.
2. **Wheel Encoders + IMU (MPU6050/BNO085)**: Enables odometry, accurate 90°/180° turns, stuck-wheel detection, and systematic coverage (boustrophedon/zig-zag).
3. **2D LiDAR (e.g., RPLIDAR A1) or ToF Array**: Enables SLAM room mapping, virtual walls, and multi-room navigation.
4. **Cliff Sensors (4x downward IR)**: Essential for multi-story homes with stairs.
5. **MOSFET Brush Drivers**: Replace mechanical relays with logic-level MOSFETs for silent PWM brush speed control and jam current sensing.
