# HomeClean Testing, Flashing & Build Guide

## 1. ESP32 Firmware (PlatformIO)

1. Open `firmware/` in VS Code with the **PlatformIO IDE** extension, or use PlatformIO CLI.
2. Update `WIFI_SSID` and `WIFI_PASSWORD` in `firmware/include/Config.h` (or leave as-is to use the automatic `HomeClean-Robot` Wi-Fi AP fallback at `192.168.4.1`).
3. Verify `RELAY_ACTIVE_LOW` matches your 2-channel relay module.
4. Build and upload to ESP32 DevKit V1:
   ```bash
   cd firmware
   pio run -t upload
   pio device monitor -b 115200
   ```
5. Confirm `[WiFi] Connected! IP: ...` (or AP fallback IP `192.168.4.1`) in the serial monitor.

---

## 2. Flutter Static Analysis & Automated Tests

```bash
flutter analyze
flutter test
```

---

## 3. Android APK Build

For local-only mode (no Supabase):
```bash
flutter build apk --release
```

With Supabase cloud sync enabled:
```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Output APK location: `build/app/outputs/flutter-apk/app-release.apk`.
