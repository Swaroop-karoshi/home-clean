# HomeClean

**A Smarter Way to Clean.** — An autonomous floor-cleaning robot ecosystem built with **ESP32 (C++ / PlatformIO)**, **Flutter (Material 3 / Riverpod / GoRouter)**, local **Wi-Fi WebSockets**, and **Supabase (PostgreSQL + Auth + RLS)**.

HomeClean is engineered with a **local-first, safety-first** architecture: all real-time motion, obstacle avoidance, sensor processing, and safety interlocks run deterministically on the ESP32 over local Wi-Fi, independent of internet or cloud availability.

---

## Key Features

### Mobile Application (Android-First Flutter)
- **Dashboard**: Live connection status, current robot activity, honest battery capability reporting, start/pause/stop controls, and quick-access navigation.
- **Robot Connection**: Configurable local Wi-Fi IP/port, WebSocket heartbeat latency & RSSI monitoring, and automatic reconnection.
- **Remote Control**: Hold-to-move D-Pad with immediate stop on release, dead-man's switch keepalive, prominent **Emergency Stop** + reset lock, and individual **Brush 1 / Brush 2** relay toggles.
- **Sensor Monitoring**: Live Front, Left, and Right ultrasonic distance readings (`cm`), top-down obstacle radar visualization, IR obstacle status, and per-sensor health indicators (`OK` / `Fault` / `Offline`).
- **Cleaning Modes**: Automatic (reactive autonomous), Manual (remote control), and Spot (2-minute localized cleaning).
- **Cleaning History & Analytics**: Filterable session logs (`All`, `This Week`, `This Month`) and `fl_chart` visualizations (`7D`, `30D`, `1Y` bar charts and mode distribution donut chart), cached locally in `SharedPreferences` and synced to Supabase when online.

### ESP32 Firmware & Safety
- **Boot-Safe Initialization**: Motor driver (`L298N`) and brush relays are forced `OFF` before Wi-Fi initialization.
- **Staggered Ultrasonic Polling**: Sequential Front → Left → Right `HC-SR04` polling prevents 40 kHz acoustic crosstalk.
- **Reactive Navigation**: Compares left/right clearance to pick turn direction, with side-wall avoidance and IR obstacle override.
- **Hardware & Comms Safeguards**:
  - Emergency Stop (`EMERGENCY_STOP`) latch cutting PWM & relays immediately.
  - Manual control dead-man's switch timeout (default `600 ms`).
  - Front ultrasonic fault detection (`FAULT` state if front sensor times out repeatedly).
  - ESP32 Task Watchdog Timer (`esp_task_wdt`).
  - Automatic Wi-Fi AP fallback (`HomeClean-Robot` at `192.168.4.1:81`) if router connection fails.

---

## Repository Structure

```text
homeclean/
├── firmware/                   # ESP32 DevKit V1 PlatformIO C++ firmware
│   ├── include/                # Config.h, RobotTypes.h, module headers
│   ├── src/                    # Motor, Sensor, Navigation, Safety, Comms
│   └── platformio.ini
├── lib/                        # Flutter application source
│   ├── core/                   # Theme, constants, GoRouter configuration
│   ├── models/                 # Telemetry, cleaning session, app settings
│   ├── providers/              # Riverpod state notifiers
│   ├── screens/                # Dashboard, Remote, Sensors, History, Analytics, Settings
│   ├── services/               # WebSocket client, SharedPreferences, Supabase sync
│   └── widgets/                # Reusable UI components
├── supabase/
│   └── migrations/
│       └── 001_initial_schema.sql  # PostgreSQL tables & Row Level Security policies
├── test/                       # Flutter unit and widget tests
└── docs/
    ├── ARCHITECTURE.md         # System topology, WebSocket protocol, state machine
    ├── HARDWARE_WIRING.md      # ESP32 GPIO pinout & electrical protection
    ├── SUPABASE_SETUP.md       # Cloud setup & --dart-define instructions
    └── TESTING_AND_BUILD.md    # Firmware & Android APK build commands
```

---

## Hardware Bill of Materials (Initial Robot)

- 1× **ESP32 DevKit V1**
- 3× **HC-SR04 Ultrasonic Sensors** (Front, Left, Right)
- 1× **IR Obstacle Detection Sensor**
- 2× **DC Wheel Motors** + **1× L298N Motor Driver**
- 2× **DC Geared Cleaning Brush Motors** + **1× 2-Channel Relay Module**
- Rechargeable battery pack, 5V buck converter, fuse, and robot chassis

> **Note on Battery Monitoring**: The initial hardware BOM does not include a voltage/current sensor (such as an `INA219` or protected ADC voltage divider). The firmware and app honestly report `Not Supported` for battery percentage until a voltage sensor is added.

---

## Complete Setup Guide

### 1. Hardware Wiring
Follow [docs/HARDWARE_WIRING.md](docs/HARDWARE_WIRING.md) carefully:
- Wire all motors, relays, and sensors to the exact GPIOs defined in `firmware/include/Config.h`.
- **Important**: Add `1kΩ / 2kΩ` voltage dividers on all 3 ultrasonic `ECHO` pins to step `5V` down to `3.3V` for the ESP32.
- Ensure a **common ground (`GND`)** across the battery, L298N, buck converter, relay module, sensors, and ESP32.
- Prop the robot chassis up (wheels off the ground) for your first motor/direction test.

### 2. Flash the ESP32 Firmware
1. Install **VS Code** with the **PlatformIO IDE** extension (or PlatformIO CLI).
2. Open the `firmware/` directory.
3. Edit `firmware/include/Config.h`:
   - Set `WIFI_SSID` and `WIFI_PASSWORD` to your local Wi-Fi network *(or leave them as-is to use the automatic `HomeClean-Robot` hotspot fallback)*.
   - Verify `RELAY_ACTIVE_LOW` (`true` for opto-isolated Active-LOW relay boards, `false` for Active-HIGH).
4. Build and upload to the ESP32:
   ```bash
   cd firmware
   pio run -t upload
   pio device monitor -b 115200
   ```
5. Note the IP address printed in the Serial Monitor (or `192.168.4.1` if using the `HomeClean-Robot` AP fallback, password `homeclean123`).

### 3. Set Up Supabase (Optional — Cloud History & Analytics)
> The app works in **Local-Only Mode** without Supabase. Complete this step if you want cloud sync and multi-device history.

1. Create a project at [supabase.com](https://supabase.com/dashboard).
2. Open the **SQL Editor** and execute [supabase/migrations/001_initial_schema.sql](supabase/migrations/001_initial_schema.sql).
3. In **Authentication → Providers**, ensure **Email** is enabled.
4. Keep your **Project URL** and **Anon Key** ready for Step 4.

### 4. Build & Run the Flutter Mobile App
Prerequisites: **Flutter SDK** (`>= 3.x`) and **Android SDK**.

1. Install dependencies:
   ```bash
   flutter pub get
   ```
2. Run unit & widget tests:
   ```bash
   flutter test --no-pub
   ```
3. Build the Android release APK:
   - **Local-Only Mode**:
     ```bash
     flutter build apk --release --no-pub
     ```
   - **With Supabase Cloud Sync**:
     ```bash
     flutter build apk --release --no-pub \
       --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
       --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
     ```
   The APK is generated at `build/app/outputs/flutter-apk/app-release.apk`.

### 5. Connect & Test End-to-End
1. Install `app-release.apk` on your Android phone.
2. Connect your phone to the same Wi-Fi network as the ESP32 (or connect to `HomeClean-Robot`, password `homeclean123`, and tap **Stay connected** if Android warns about no internet).
3. Open **HomeClean** → **Connect Robot** → enter the robot's IP (`192.168.4.1` for AP mode) and port `81` → tap **Connect**.
4. Verify **Sensor Monitor** live readings, test **Remote Control** (D-Pad, brush toggles, Emergency Stop), and run **Automatic** or **Spot** cleaning on the floor.

---

## Documentation Index
- [System Architecture & WebSocket Protocol](docs/ARCHITECTURE.md)
- [Hardware Wiring & Electrical Safety](docs/HARDWARE_WIRING.md)
- [Supabase Setup](docs/SUPABASE_SETUP.md)
- [Testing & Build Guide](docs/TESTING_AND_BUILD.md)
