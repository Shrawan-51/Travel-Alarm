# Travel Alarm (Android)

An Android-only, location-based travel alarm built with Flutter. Set a destination and a trigger radius (500 m – 50 km), and the app tracks your distance in the background and rings an alarm when you enter the zone — so you never miss your stop.

## Features (v1)
- **Place Search**: Search cities, stations, and landmarks via OpenStreetMap Nominatim (no API key required).
- **Recent Searches Cache**: Up to 5 recent destinations saved locally for quick offline reuse.
- **Custom Radius**: Adjustable geofence radius from `500 m` to `50 km`.
- **Background GPS Tracking**: Runs as an Android Foreground Service (`location` type) with live distance updates in the notification shade every 10 seconds, plus a last-known-location fallback for indoor signal drops.
- **Offline Distance Math**: Uses the Haversine formula locally on-device.
- **Arrival Alarm**: Fires a high-priority notification and loops the device's native alarm ringtone until dismissed.
- **Lean Release Builds**: Split-ABI release APKs (`arm64-v8a` ~18.2 MB, `armeabi-v7a` ~15.7 MB) with R8 code & resource shrinking enabled.

## Tech Stack
- **Framework**: Flutter (Android-only)
- **State Management**: `provider`
- **Location & Background**: `geolocator`, `flutter_background_service`, `permission_handler`
- **Notifications & Sound**: `flutter_local_notifications`, `flutter_ringtone_player`
- **Search & Storage**: `http` (Nominatim API), `shared_preferences`, `uuid`

## Project Structure
```text
lib/
├── main.dart                         # App entry point, dark theme, background service init
├── models/
│   └── alarm_model.dart              # Alarm data model & JSON serialization
├── providers/
│   └── alarm_provider.dart           # State management, permissions, recent searches, isolate sync
├── screens/
│   └── home_screen.dart              # Destination picker & active tracking view
├── services/
│   ├── background_tracker.dart       # Foreground service isolate, polling loop, notifications & alarm
│   ├── geo_search_service.dart       # OpenStreetMap Nominatim search client
│   └── location_service.dart         # GPS permissions, position fetch + fallback, Haversine math
└── widgets/
    ├── alarm_active_card.dart        # Live distance indicator & dismiss/stop controls
    ├── radius_selector.dart          # 500 m – 50 km radius slider card
    └── search_result_tile.dart       # Search result & recent destination row
```

## Getting Started

### Prerequisites
- Flutter SDK (`3.44+`)
- Android SDK (compileSdk `37`)
- Physical Android device or emulator

### Run in Debug Mode
```bash
flutter pub get
flutter run
```

### Build Release APKs (Split per ABI)
```bash
flutter build apk --release --split-per-abi
```
Outputs in `build/app/outputs/flutter-apk/`:
- `app-arm64-v8a-release.apk` — most modern Android phones (2017+)
- `app-armeabi-v7a-release.apk` — older 32-bit Android phones
- `app-x86_64-release.apk` — emulators / x86 devices

### Run Tests & Static Analysis
```bash
flutter analyze
flutter test
```

## Roadmap (Phase 2)
- Interactive map view (`flutter_map`) with tap-to-pin destination and live radius circle
- Adaptive GPS polling intervals based on distance to save battery
- Saved favorite stops