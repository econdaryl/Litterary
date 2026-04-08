# Location Counter — Flutter App

A simple counter that records GPS coordinates, date, and time on every tap.

## Features
- **Big tap button** → records current GPS location instantly
- **Pick on map** → tap anywhere on an OSM map to place a pin instead
- **Stats screen** → summary cards, per-day bar chart, recent entries list
- **Map view** → all entries as pins, toggle to heat view (overlapping circles = density)
- **CSV export** → shares a `.csv` with ID, lat, lng, date, time, timestamp, note

---

## Setup

### 1. Copy files into your project

Drop the `lib/` folder and `pubspec.yaml` into your Flutter project root.
Run:

```bash
flutter pub get
```

### 2. Android permissions

Add these lines to `android/app/src/main/AndroidManifest.xml`,
**inside** the `<manifest>` tag but **outside** `<application>`:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

### 3. Min SDK version

In `android/app/build.gradle`, make sure `minSdkVersion` is at least **21**:

```gradle
defaultConfig {
    minSdkVersion 21
    // ...
}
```

### 4. iOS (if needed)

Add to `ios/Runner/Info.plist`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Used to record your location when you tap the counter.</string>
```

---

## Dependencies

| Package | Purpose |
|---|---|
| `geolocator` | GPS location + permission handling |
| `flutter_map` | OSM tile maps (picker + view) |
| `latlong2` | LatLng type for flutter_map |
| `sqflite` | Local SQLite database |
| `path` | DB path joining |
| `path_provider` | Temp directory for CSV export |
| `csv` | CSV serialisation |
| `share_plus` | Native share sheet |
| `intl` | Date formatting |

---

## File structure

```
lib/
├── main.dart
├── models/
│   └── entry.dart           # Data model
├── services/
│   ├── database_service.dart  # SQLite CRUD + queries
│   ├── location_service.dart  # GPS with permission flow
│   └── export_service.dart    # CSV export + share
└── screens/
    ├── home_screen.dart       # Counter button UI
    ├── map_picker_screen.dart # Tap-to-pin map
    ├── map_view_screen.dart   # All entries on map (pins / heat)
    └── stats_screen.dart      # Stats + export
```

---

## Extending it

- **Add a note field**: `home_screen.dart` → show a text dialog before `_saveEntry()`
- **Delete entries**: swipe-to-dismiss in `stats_screen.dart` entry list, call `_db.deleteEntry(id)`
- **Cluster markers**: drop in the `flutter_map_marker_cluster` package
- **True heatmap**: `flutter_map_heatmap` package, swap the `CircleLayer` in `map_view_screen.dart`
