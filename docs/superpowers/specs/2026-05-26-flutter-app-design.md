# Flutter iPad App Design

**Date:** 2026-05-26
**Status:** Approved

## Goal

Build a Flutter Web app that replicates all features of the Virdexa desktop application, optimised for iPad display, connecting to the live GCP backend at `https://agrosense-api-278864526227.us-central1.run.app`.

## Scope

Full feature parity with the desktop app:
- Login / JWT authentication
- Farm and field management
- Full ML analysis dashboard
- Satellite imagery viewer (6 band types)
- Analytics / prediction history
- Smart farming / weather

## Architecture

### Folder Structure

```
flutter/
├── lib/
│   ├── main.dart              # App entry, MaterialApp, theme, routes
│   ├── config.dart            # kApiBase URL constant
│   ├── l10n.dart              # English + Urdu string maps
│   ├── models/
│   │   ├── farm.dart          # Farm data class
│   │   ├── field.dart         # Field data class
│   │   └── analysis.dart      # FullAnalysis, CropStress, Irrigation, etc.
│   ├── services/
│   │   └── api_service.dart   # All HTTP calls, token injection, error handling
│   ├── screens/
│   │   ├── login_screen.dart
│   │   ├── main_shell.dart    # Bottom tab bar shell
│   │   ├── farms_screen.dart
│   │   ├── dashboard_screen.dart
│   │   ├── imagery_screen.dart
│   │   ├── analytics_screen.dart
│   │   └── smart_farming_screen.dart
│   └── widgets/
│       ├── stat_card.dart     # Reusable metric card (label + value + icon)
│       ├── status_badge.dart  # Coloured chip (Healthy/Stressed/Diseased)
│       └── loading_card.dart  # Skeleton loading placeholder
├── pubspec.yaml
└── web/
    └── index.html
```

### Dependencies (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.2.0
  fl_chart: ^0.68.0
  cached_network_image: ^3.3.1
  shared_preferences: ^2.2.3
  intl: ^0.19.0
  google_fonts: ^6.2.1
```

## UI Theme

**Color Palette:**

| Token | Hex | Usage |
|---|---|---|
| Primary | `#2D6A4F` | App bar, primary buttons |
| Accent | `#52B788` | Highlights, active tab, badges |
| Background | `#F8FAFC` | Screen background |
| Card | `#FFFFFF` | Card backgrounds |
| Text primary | `#1A1A2E` | Headings, labels |
| Text secondary | `#64748B` | Subtitles, hints |
| Warning | `#F59E0B` | Stressed status |
| Danger | `#EF4444` | Diseased status, errors |
| Success | `#22C55E` | Healthy status |

**Typography:** Poppins (via google_fonts). Headings 24px bold, card titles 16px semibold, body 14px regular.

**Layout:** 2-column card grid in landscape on iPad. 16px border radius on all cards. Soft shadow: `BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))`. Minimum tap target 48px height.

## Screens

### 1. Login Screen (`login_screen.dart`)

- Centered card (max width 400px) on gradient background
- Virdexa logo + app name at top
- Email + password text fields
- Login button → `POST /auth/login`
- On success: save token to `shared_preferences`, navigate to `MainShell`
- On failure: show `SnackBar` with error message
- Language toggle in top-right corner

### 2. Main Shell (`main_shell.dart`)

- `Scaffold` with `BottomNavigationBar` — 5 tabs:
  - 0: Farms (icon: `home`)
  - 1: Dashboard (icon: `bar_chart`)
  - 2: Imagery (icon: `satellite_alt`)
  - 3: Analytics (icon: `show_chart`)
  - 4: Smart Farming (icon: `wb_sunny`)
- `AppBar` on every tab: app name left, language toggle button right
- Persistent `IndexedStack` so tab state is preserved when switching

### 3. Farms Screen (`farms_screen.dart`)

- Fetches `GET /farms/` on load
- Displays farms in a 2-column `GridView`
- Each farm card: name, district, area (ha), field count
- Tap farm → bottom sheet showing fields list (`GET /fields/farm/{id}`)
- Each field row: name, crop type, area — tap to select as active field
- Active field stored in app state and used by Dashboard + Imagery tabs
- FAB to add new farm (`POST /farms/`)

### 4. Dashboard Screen (`dashboard_screen.dart`)

- Shows currently selected field name at top (prompt to select if none)
- "Run Analysis" button → `POST /ml/field/{id}/full-analysis`
- Loading spinner while analysis runs (~5–10 seconds)
- Results displayed as cards in 2-column grid:
  - Crop Health card: prediction badge + confidence bar
  - Irrigation card: recommendation + soil moisture + water amount
  - Yield Forecast card: predicted t/ha + harvest readiness progress bar
  - Soil Health card: pH + salinity + organic matter
  - VRA Zones card: zone (Low/Medium/High) + fertiliser recommendation
  - Vegetation Indices card: NDVI, EVI, NDWI, NDRE values
- "Send Email Alert" button → `POST /ml/field/{id}/crop-stress` then email (existing backend logic)
- Results persist in screen state until field changes or app restarts

### 5. Imagery Screen (`imagery_screen.dart`)

- Shows currently selected field
- 6 band type selector chips: True Color, False Color, NDVI, Agriculture, Vegetation, NDRE
- Selected chip → `GET /imagery/field/{id}/bands/{type}` (returns PNG bytes)
- Image displayed in a rounded `ClipRRect` frame, full-width
- Loading indicator while fetching (GEE calls take 5–15 seconds)
- Date range pickers for start/end date (default: last 3 months)
- Error state with retry button if GEE fails

### 6. Analytics Screen (`analytics_screen.dart`)

- Fetches `GET /predictions/field/{id}/ml?limit=20`
- Line chart (fl_chart) of NDVI over time
- Bar chart of crop stress prediction history
- Yield history table: date, predicted t/ha, harvest readiness
- Filter chips: All / Crop Stress / Irrigation / VRA / Yield

### 7. Smart Farming Screen (`smart_farming_screen.dart`)

- Fetches `GET /weather/field/{id}`
- Current weather card: temperature, humidity, wind, condition icon
- 7-day forecast row of day cards
- Alerts section: heatwave / frost / heavy rain / drought warnings as coloured banners
- Planting suitability score: circular progress indicator (0–100%)
- Ideal planting date chip (if available)
- Water requirement card

## API Service (`api_service.dart`)

```dart
class ApiService {
  static const String base = kApiBase;
  static String? _token;

  static Future<void> loadToken() async { ... }  // loads from shared_prefs
  static Future<void> saveToken(String t) async { ... }
  static Future<void> clearToken() async { ... }

  static Map<String, String> get _headers => {
    "Content-Type": "application/json",
    if (_token != null) "Authorization": "Bearer $_token",
  };

  // Auth
  static Future<String> login(String email, String password) async { ... }

  // Farms
  static Future<List<Farm>> getFarms() async { ... }
  static Future<List<Field>> getFields(String farmId) async { ... }

  // ML
  static Future<Map<String, dynamic>> fullAnalysis(String fieldId) async { ... }

  // Imagery — returns Uint8List PNG bytes
  static Future<Uint8List> getBandImage(String fieldId, String bandType,
      String startDate, String endDate) async { ... }

  // Analytics
  static Future<List<dynamic>> getPredictionHistory(String fieldId) async { ... }

  // Weather
  static Future<Map<String, dynamic>> getWeather(String fieldId) async { ... }
}
```

**Error handling:**
- HTTP 401 → clear token → navigate to login
- HTTP 404 → return empty / show "no data" message
- HTTP 500 / timeout → throw exception → show retry button in UI

## Localisation (`l10n.dart`)

```dart
const Map<String, Map<String, String>> strings = {
  "en": {
    "farms": "Farms",
    "dashboard": "Dashboard",
    "imagery": "Imagery",
    "analytics": "Analytics",
    "smart_farming": "Smart Farming",
    "run_analysis": "Run Analysis",
    "crop_health": "Crop Health",
    ...
  },
  "ur": {
    "farms": "فارم",
    "dashboard": "ڈیش بورڈ",
    "imagery": "سیٹلائٹ تصاویر",
    "analytics": "تجزیہ",
    "smart_farming": "سمارٹ فارمنگ",
    "run_analysis": "تجزیہ چلائیں",
    "crop_health": "فصل کی صحت",
    ...
  },
};
```

Language stored in `shared_preferences` as `"lang"`. Toggle rebuilds root widget via `ValueNotifier<String>`.

## Data Flow

```
App start
  → load token from shared_prefs
  → token exists? → MainShell : LoginScreen

LoginScreen
  → user submits → POST /auth/login
  → save token → push MainShell

MainShell (IndexedStack, 5 tabs)
  → tab 0: FarmsScreen
      → GET /farms/ → GridView
      → tap farm → GET /fields/farm/{id} → BottomSheet
      → tap field → set selectedField in MainShell state

  → tab 1: DashboardScreen
      → selectedField set? show Run Analysis button
      → tap Run Analysis → POST /ml/field/{id}/full-analysis
      → display results cards

  → tab 2: ImageryScreen
      → selectedField set? show band chips
      → tap chip → GET /imagery/field/{id}/bands/{type}
      → display PNG image

  → tab 3: AnalyticsScreen
      → GET /predictions/field/{id}/ml
      → render fl_chart line + bar charts

  → tab 4: SmartFarmingScreen
      → GET /weather/field/{id}
      → display forecast + alerts + planting score
```

## Error States

Every screen has three states:
1. **Loading** — `CircularProgressIndicator` centered in card
2. **Success** — content displayed
3. **Error** — error message + "Retry" `TextButton`

## Out of Scope

- PDF export (desktop-only feature — file download on web is complex)
- Push notifications
- Offline mode
- User registration (login only — register via desktop or API)
- Farm/field deletion UI (can be done via API directly)
