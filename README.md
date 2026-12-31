# myTransport — Real-Time Public Transport Tracker & Schedule App

A Flutter Android commuter application for tracking public bus routes, stop-by-stop schedules, and crowdsourced occupancy/delay reports.

---

## Key Features
- **Map-First OLED Dark Interface:** Full-bleed dark/light street maps with fluid snapping `DraggableScrollableSheet` panels, borderless hairline-divided lists, and tabular ETA readouts (see [DESIGN.md](DESIGN.md)).
- **10 Complete Screens:**
  1. `SplashScreen` — Startup branding & active Firebase Auth session check
  2. `LoginScreen` — Validated email/password authentication
  3. `RegisterScreen` — Validated account creation + Firestore user profile initialization
  4. `HomeScreen` — Full-bleed live route map, CrowdSync delay banners, nearby GPS stops, and recent reports
  5. `RouteListScreen` — Searchable dynamic route catalog (`T01`–`T04`) with live ETA & favorite toggling
  6. `LiveTrackerScreen` — Dual Google Maps SDK & OpenStreetMap road-snapped tracking, target stop selector, live ETA, and Demo GPS simulator
  7. `ScheduleScreen` — Vertical transit-line timeline, departure chips, and pinned ETA bar
  8. `ReportFormScreen` — Validated incident & CrowdSync occupancy form with full owner-scoped CRUD (Create, Read, Update, Delete)
  9. `FavoritesScreen` — Cloud-synced bookmarked routes with one-tap live tracking
  10. `ProfileScreen` — Validated display name editor, OLED Dark/Light theme toggle, activity stats, and confirmed logout
- **CrowdSync Aggregation Engine:** Computes majority-vote bus occupancy (`Low`, `Moderate`, `Full`, or `Unknown / Unverified` on ties/expiry) over a 30-minute rolling window and triggers rule-based delay alert banners when `>= 2` recent delay reports exist.
- **Road-Snapped OSRM Routing:** Pre-computed and runtime-cached OSRM polylines so bus routes follow real roads rather than straight lines.
- **Live Firebase Backend & Security Rules:** Firebase Authentication + Cloud Firestore (`users`, `routes`, `live_buses`, `incident_reports`) protected by owner- and role-scoped `firestore.rules`.

---

## Tech Stack
- **Framework:** Flutter (Dart), Material 3
- **State Management:** `provider` (`AuthProvider`, `TransitProvider`, `ThemeProvider`)
- **Backend:** `firebase_core`, `firebase_auth`, `cloud_firestore`
- **Maps & Location:** `google_maps_flutter`, `flutter_map`, `latlong2`, `geolocator`, `http` (OSRM)
- **Testing:** `flutter_test` (9 unit & widget tests)

---

## Getting Started

### 1. Run Immediately (Offline Demo Mode)
```bash
flutter pub get
flutter run
```
Without Firebase credentials, the app automatically runs in **Local Demo Mode** with a pre-seeded test account (`student@umt.edu.my` / `password123`), interactive OpenStreetMap routing, and an in-app GPS bus simulator.

### 2. Connect Your Own Firebase & Google Maps (Optional)
1. **Firebase:** Create a Firebase project with Email/Password Auth and Cloud Firestore, download `google-services.json` into `android/app/google-services.json`, and deploy `firestore.rules`:
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes
   ```
2. **Google Maps SDK for Android:** Add your API key to `android/local.properties` (gitignored):
   ```properties
   MAPS_API_KEY=your_google_maps_android_api_key
   ```

### 3. Run Static Analysis & Tests
```bash
flutter analyze
flutter test
```

---

## Prototype Scope Note
Live bus GPS positions use an in-app **GPS Bus Simulator** for demonstration rather than a live municipal bus operator feed, while authentication, user profiles, routes, favorites, and crowdsourced incident reports run live on Cloud Firestore.
