# Flutter iPad App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Flutter Web app with 5 tabs (Farms, Dashboard, Imagery, Analytics, Smart Farming) connecting to the live GCP backend, optimised for iPad display.

**Architecture:** Single Flutter Web project in `flutter/` inside the repo. StatefulWidget + setState for state management. One `ApiService` class handles all HTTP calls with JWT injection. `selectedField` flows from the Farms tab down through all other tabs via the MainShell parent state.

**Tech Stack:** Flutter 3.44, Dart, http, fl_chart, shared_preferences, google_fonts, Material 3.

---

## File Map

| File | Responsibility |
|---|---|
| `flutter/pubspec.yaml` | Dependencies and project config |
| `flutter/lib/config.dart` | API base URL constant |
| `flutter/lib/l10n.dart` | English + Urdu string maps + `tr()` helper |
| `flutter/lib/models/farm.dart` | Farm data class |
| `flutter/lib/models/field.dart` | Field data class |
| `flutter/lib/services/api_service.dart` | All HTTP calls, token storage |
| `flutter/lib/theme.dart` | AppTheme colors + ThemeData |
| `flutter/lib/main.dart` | App entry, MaterialApp, language notifier |
| `flutter/lib/widgets/stat_card.dart` | Reusable metric card |
| `flutter/lib/widgets/status_badge.dart` | Coloured status chip |
| `flutter/lib/widgets/loading_card.dart` | Loading / error / empty state card |
| `flutter/lib/screens/login_screen.dart` | Login form |
| `flutter/lib/screens/main_shell.dart` | Bottom tab bar + AppBar shell |
| `flutter/lib/screens/farms_screen.dart` | Farm grid + field selector |
| `flutter/lib/screens/dashboard_screen.dart` | Run analysis + results cards |
| `flutter/lib/screens/imagery_screen.dart` | Band selector + satellite image |
| `flutter/lib/screens/analytics_screen.dart` | Prediction history + charts |
| `flutter/lib/screens/smart_farming_screen.dart` | Weather + planting score |

---

### Task 1: Scaffold Flutter project and configure pubspec.yaml

**Files:**
- Create: `flutter/` (new Flutter project)
- Modify: `flutter/pubspec.yaml`

- [ ] **Step 1: Create the Flutter Web project**

```bash
cd /home/ali/Agrosense/agrosense
flutter create flutter --platforms=web
cd flutter
```

Expected: Flutter creates project structure with `lib/main.dart`, `web/`, `pubspec.yaml`.

- [ ] **Step 2: Replace pubspec.yaml with production config**

Replace the entire contents of `flutter/pubspec.yaml`:

```yaml
name: agrosense_flutter
description: Virdexa - Satellite-Based AI Crop Monitoring System
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  http: ^1.2.0
  fl_chart: ^0.68.0
  shared_preferences: ^2.2.3
  google_fonts: ^6.2.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

flutter:
  uses-material-design: true
```

- [ ] **Step 3: Install dependencies**

```bash
cd /home/ali/Agrosense/agrosense/flutter
flutter pub get
```

Expected: `Got dependencies!` with no errors.

- [ ] **Step 4: Verify web build works on the scaffold**

```bash
flutter build web 2>&1 | tail -5
```

Expected: `✓ Built build/web`

- [ ] **Step 5: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/
git commit -m "feat: scaffold Flutter Web project"
```

---

### Task 2: config.dart and l10n.dart

**Files:**
- Create: `flutter/lib/config.dart`
- Create: `flutter/lib/l10n.dart`

- [ ] **Step 1: Create config.dart**

```dart
// flutter/lib/config.dart
const String kApiBase =
    'https://agrosense-api-278864526227.us-central1.run.app';
```

- [ ] **Step 2: Create l10n.dart**

```dart
// flutter/lib/l10n.dart
import 'main.dart';

const Map<String, Map<String, String>> _strings = {
  'en': {
    'app_name': 'Virdexa',
    'login': 'Login',
    'email': 'Email',
    'password': 'Password',
    'logging_in': 'Logging in...',
    'login_failed': 'Login failed',
    'logout': 'Logout',
    'farms': 'Farms',
    'dashboard': 'Dashboard',
    'imagery': 'Imagery',
    'analytics': 'Analytics',
    'smart_farming': 'Smart Farming',
    'select_field': 'Select a field from the Farms tab to begin.',
    'run_analysis': 'Run Analysis',
    'running': 'Running analysis...',
    'crop_health': 'Crop Health',
    'irrigation': 'Irrigation',
    'yield_forecast': 'Yield Forecast',
    'soil_health': 'Soil Health',
    'vra_zones': 'VRA Zones',
    'vegetation_indices': 'Vegetation Indices',
    'prediction': 'Prediction',
    'confidence': 'Confidence',
    'recommendation': 'Recommendation',
    'soil_moisture': 'Soil Moisture',
    'water_needed': 'Water Needed',
    'predicted_yield': 'Predicted Yield',
    'harvest_readiness': 'Harvest Readiness',
    'ph': 'pH',
    'salinity': 'Salinity',
    'organic_matter': 'Organic Matter',
    'zone': 'Zone',
    'fertiliser': 'Fertiliser',
    'ndvi': 'NDVI',
    'evi': 'EVI',
    'ndwi': 'NDWI',
    'ndre': 'NDRE',
    'true_color': 'True Color',
    'false_color': 'False Color',
    'agriculture': 'Agriculture',
    'vegetation': 'Vegetation',
    'start_date': 'Start Date',
    'end_date': 'End Date',
    'load_image': 'Load Image',
    'loading_image': 'Loading satellite image...',
    'prediction_history': 'Prediction History',
    'no_history': 'No prediction history yet. Run an analysis first.',
    'current_weather': 'Current Weather',
    'forecast': '7-Day Forecast',
    'alerts': 'Weather Alerts',
    'planting_score': 'Planting Suitability',
    'ideal_date': 'Ideal Planting Date',
    'water_req': 'Water Requirement',
    'no_alerts': 'No active weather alerts.',
    'retry': 'Retry',
    'no_farms': 'No farms yet.',
    'fields': 'Fields',
    'area': 'Area',
    'crop': 'Crop',
    'district': 'District',
    'selected': 'Selected',
    'tap_to_select': 'Tap a field to select it for analysis',
    'temperature': 'Temperature',
    'humidity': 'Humidity',
    'wind': 'Wind Speed',
    'precipitation': 'Precipitation',
    'analysis_done': 'Analysis complete',
    'send_alert': 'Send Email Alert',
  },
  'ur': {
    'app_name': 'ورڈیکسا',
    'login': 'لاگ ان',
    'email': 'ای میل',
    'password': 'پاس ورڈ',
    'logging_in': 'لاگ ان ہو رہا ہے...',
    'login_failed': 'لاگ ان ناکام',
    'logout': 'لاگ آؤٹ',
    'farms': 'فارم',
    'dashboard': 'ڈیش بورڈ',
    'imagery': 'سیٹلائٹ',
    'analytics': 'تجزیہ',
    'smart_farming': 'سمارٹ فارمنگ',
    'select_field': 'تجزیہ شروع کرنے کے لیے فارم ٹیب سے کھیت منتخب کریں۔',
    'run_analysis': 'تجزیہ چلائیں',
    'running': 'تجزیہ چل رہا ہے...',
    'crop_health': 'فصل کی صحت',
    'irrigation': 'آبپاشی',
    'yield_forecast': 'پیداوار کا اندازہ',
    'soil_health': 'مٹی کی صحت',
    'vra_zones': 'وی آر اے زون',
    'vegetation_indices': 'نباتاتی اشاریے',
    'prediction': 'پیشگوئی',
    'confidence': 'اعتماد',
    'recommendation': 'سفارش',
    'soil_moisture': 'مٹی کی نمی',
    'water_needed': 'پانی کی ضرورت',
    'predicted_yield': 'متوقع پیداوار',
    'harvest_readiness': 'کٹائی کی تیاری',
    'ph': 'پی ایچ',
    'salinity': 'نمکیات',
    'organic_matter': 'نامیاتی مادہ',
    'zone': 'زون',
    'fertiliser': 'کھاد',
    'ndvi': 'این ڈی وی آئی',
    'evi': 'ای وی آئی',
    'ndwi': 'این ڈی ڈبلیو آئی',
    'ndre': 'این ڈی آر ای',
    'true_color': 'حقیقی رنگ',
    'false_color': 'جھوٹا رنگ',
    'agriculture': 'زراعت',
    'vegetation': 'نباتات',
    'start_date': 'شروع کی تاریخ',
    'end_date': 'ختم کی تاریخ',
    'load_image': 'تصویر لوڈ کریں',
    'loading_image': 'سیٹلائٹ تصویر لوڈ ہو رہی ہے...',
    'prediction_history': 'پیشگوئی کی تاریخ',
    'no_history': 'ابھی تک کوئی تاریخ نہیں۔ پہلے تجزیہ چلائیں۔',
    'current_weather': 'موجودہ موسم',
    'forecast': '7 دن کی پیشگوئی',
    'alerts': 'موسمی الرٹ',
    'planting_score': 'بوائی کی موزونیت',
    'ideal_date': 'بہترین بوائی کی تاریخ',
    'water_req': 'پانی کی ضرورت',
    'no_alerts': 'کوئی موسمی الرٹ نہیں۔',
    'retry': 'دوبارہ کوشش',
    'no_farms': 'ابھی کوئی فارم نہیں۔',
    'fields': 'کھیت',
    'area': 'رقبہ',
    'crop': 'فصل',
    'district': 'ضلع',
    'selected': 'منتخب',
    'tap_to_select': 'تجزیہ کے لیے کھیت منتخب کریں',
    'temperature': 'درجہ حرارت',
    'humidity': 'نمی',
    'wind': 'ہوا کی رفتار',
    'precipitation': 'بارش',
    'analysis_done': 'تجزیہ مکمل',
    'send_alert': 'ای میل الرٹ بھیجیں',
  },
};

String tr(String key) {
  final lang = langNotifier.value;
  return _strings[lang]?[key] ?? _strings['en']?[key] ?? key;
}
```

- [ ] **Step 3: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/config.dart flutter/lib/l10n.dart
git commit -m "feat: add config and localisation strings"
```

---

### Task 3: Data models

**Files:**
- Create: `flutter/lib/models/farm.dart`
- Create: `flutter/lib/models/field.dart`

- [ ] **Step 1: Create farm.dart**

```dart
// flutter/lib/models/farm.dart
class Farm {
  final String id;
  final String name;
  final String? district;
  final String? province;
  final double? areaHa;

  Farm({
    required this.id,
    required this.name,
    this.district,
    this.province,
    this.areaHa,
  });

  factory Farm.fromJson(Map<String, dynamic> j) => Farm(
        id: j['id'] as String,
        name: j['name'] as String,
        district: j['district'] as String?,
        province: j['province'] as String?,
        areaHa: (j['area_ha'] as num?)?.toDouble(),
      );
}
```

- [ ] **Step 2: Create field.dart**

```dart
// flutter/lib/models/field.dart
class Field {
  final String id;
  final String name;
  final String farmId;
  final String? cropType;
  final double? areaHa;

  Field({
    required this.id,
    required this.name,
    required this.farmId,
    this.cropType,
    this.areaHa,
  });

  factory Field.fromJson(Map<String, dynamic> j) => Field(
        id: j['id'] as String,
        name: j['name'] as String,
        farmId: j['farm_id'] as String,
        cropType: j['crop_type'] as String?,
        areaHa: (j['area_ha'] as num?)?.toDouble(),
      );
}
```

- [ ] **Step 3: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/models/
git commit -m "feat: add Farm and Field data models"
```

---

### Task 4: ApiService

**Files:**
- Create: `flutter/lib/services/api_service.dart`

- [ ] **Step 1: Create api_service.dart**

```dart
// flutter/lib/services/api_service.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models/farm.dart';
import '../models/field.dart';

class ApiService {
  static String? token;

  static Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('jwt_token');
  }

  static Future<void> saveToken(String t) async {
    token = t;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', t);
  }

  static Future<void> clearToken() async {
    token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
  }

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  // ── Auth ──────────────────────────────────────────────────────────────────

  static Future<void> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$kApiBase/auth/login'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': email, 'password': password},
    );
    if (res.statusCode == 200) {
      await saveToken(jsonDecode(res.body)['access_token'] as String);
      return;
    }
    throw Exception('Login failed. Check your email and password.');
  }

  static Future<Map<String, dynamic>> getMe() async {
    final res = await http.get(
      Uri.parse('$kApiBase/auth/me'),
      headers: _headers,
    );
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception('Could not fetch user info');
  }

  // ── Farms ─────────────────────────────────────────────────────────────────

  static Future<List<Farm>> getFarms() async {
    final res =
        await http.get(Uri.parse('$kApiBase/farms/'), headers: _headers);
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Failed to load farms');
    return (jsonDecode(res.body) as List)
        .map((j) => Farm.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  static Future<List<Field>> getFields(String farmId) async {
    final res = await http.get(
        Uri.parse('$kApiBase/fields/farm/$farmId'),
        headers: _headers);
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Failed to load fields');
    return (jsonDecode(res.body) as List)
        .map((j) => Field.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  // ── ML ────────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> fullAnalysis(String fieldId) async {
    final res = await http
        .post(
          Uri.parse('$kApiBase/ml/field/$fieldId/full-analysis'),
          headers: _headers,
          body: jsonEncode({}),
        )
        .timeout(const Duration(seconds: 60));
    _checkAuth(res);
    if (res.statusCode != 200) {
      throw Exception('Analysis failed: ${res.statusCode}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Imagery ───────────────────────────────────────────────────────────────

  static Future<Uint8List> getBandImage(
    String fieldId,
    String bandType,
    String startDate,
    String endDate,
  ) async {
    final uri = Uri.parse(
        '$kApiBase/imagery/field/$fieldId/bands/$bandType'
        '?start_date=$startDate&end_date=$endDate');
    final res =
        await http.get(uri, headers: _headers).timeout(const Duration(seconds: 90));
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Imagery request failed');
    return res.bodyBytes;
  }

  // ── Analytics ─────────────────────────────────────────────────────────────

  static Future<List<dynamic>> getPredictionHistory(String fieldId) async {
    final res = await http.get(
      Uri.parse('$kApiBase/predictions/field/$fieldId/ml?limit=20'),
      headers: _headers,
    );
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Failed to load history');
    return jsonDecode(res.body) as List<dynamic>;
  }

  // ── Weather ───────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getWeather(String fieldId) async {
    final res = await http.get(
      Uri.parse('$kApiBase/weather/field/$fieldId'),
      headers: _headers,
    );
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Failed to load weather');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Internal ──────────────────────────────────────────────────────────────

  static void _checkAuth(http.Response res) {
    if (res.statusCode == 401) {
      clearToken();
      throw Exception('Session expired. Please log in again.');
    }
  }
}
```

- [ ] **Step 2: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/services/
git commit -m "feat: add ApiService with all HTTP calls"
```

---

### Task 5: AppTheme and main.dart

**Files:**
- Create: `flutter/lib/theme.dart`
- Modify: `flutter/lib/main.dart`

- [ ] **Step 1: Create theme.dart**

```dart
// flutter/lib/theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primary = Color(0xFF2D6A4F);
  static const Color accent = Color(0xFF52B788);
  static const Color background = Color(0xFFF8FAFC);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color success = Color(0xFF22C55E);

  static final BoxDecoration cardDecoration = BoxDecoration(
    color: cardColor,
    borderRadius: BorderRadius.circular(16),
    boxShadow: const [
      BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
    ],
  );

  static ThemeData get theme => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          primary: primary,
        ),
        primaryColor: primary,
        scaffoldBackgroundColor: background,
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(),
        appBarTheme: AppBarTheme(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          selectedItemColor: primary,
          unselectedItemColor: textSecondary,
          backgroundColor: Colors.white,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            textStyle: GoogleFonts.poppins(
                fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border:
              OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primary, width: 2),
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        cardTheme: CardTheme(
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          color: cardColor,
        ),
      );
}
```

- [ ] **Step 2: Replace main.dart**

```dart
// flutter/lib/main.dart
import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

final ValueNotifier<String> langNotifier = ValueNotifier('en');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.loadToken();
  runApp(const VirdexaApp());
}

class VirdexaApp extends StatelessWidget {
  const VirdexaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) {
        return MaterialApp(
          title: 'Virdexa',
          theme: AppTheme.theme,
          debugShowCheckedModeBanner: false,
          home: ApiService.token != null
              ? const MainShell()
              : const LoginScreen(),
        );
      },
    );
  }
}
```

- [ ] **Step 3: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/theme.dart flutter/lib/main.dart
git commit -m "feat: add AppTheme and app entry point"
```

---

### Task 6: Reusable widgets

**Files:**
- Create: `flutter/lib/widgets/stat_card.dart`
- Create: `flutter/lib/widgets/status_badge.dart`
- Create: `flutter/lib/widgets/loading_card.dart`

- [ ] **Step 1: Create stat_card.dart**

```dart
// flutter/lib/widgets/stat_card.dart
import 'package:flutter/material.dart';
import '../theme.dart';

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color? iconColor;
  final Widget? trailing;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.subtitle,
    this.iconColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (iconColor ?? AppTheme.primary).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon,
                    color: iconColor ?? AppTheme.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: const TextStyle(
                  fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(height: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Create status_badge.dart**

```dart
// flutter/lib/widgets/status_badge.dart
import 'package:flutter/material.dart';
import '../theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;

  const StatusBadge({super.key, required this.label});

  Color get _color {
    switch (label.toLowerCase()) {
      case 'healthy':
        return AppTheme.success;
      case 'stressed':
        return AppTheme.warning;
      case 'diseased':
        return AppTheme.danger;
      case 'low':
        return AppTheme.danger;
      case 'medium':
        return AppTheme.warning;
      case 'high':
        return AppTheme.success;
      case 'irrigate_now':
        return AppTheme.danger;
      case 'irrigate_soon':
        return AppTheme.warning;
      case 'adequate':
        return AppTheme.success;
      case 'overwatered':
        return const Color(0xFF3B82F6);
      default:
        return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withOpacity(0.4)),
      ),
      child: Text(
        label.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: _color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: Create loading_card.dart**

```dart
// flutter/lib/widgets/loading_card.dart
import 'package:flutter/material.dart';
import '../theme.dart';
import '../l10n.dart';

class LoadingCard extends StatelessWidget {
  final String? message;
  const LoadingCard({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppTheme.primary),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message!, style: const TextStyle(color: AppTheme.textSecondary)),
          ],
        ],
      ),
    );
  }
}

class ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorCard({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppTheme.danger, size: 40),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, color: AppTheme.primary),
            label: Text(tr('retry'),
                style: const TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }
}

class EmptyCard extends StatelessWidget {
  final String message;
  final IconData icon;

  const EmptyCard(
      {super.key, required this.message, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 40),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/widgets/
git commit -m "feat: add reusable StatCard, StatusBadge, LoadingCard widgets"
```

---

### Task 7: Login screen

**Files:**
- Create: `flutter/lib/screens/login_screen.dart`

- [ ] **Step 1: Create login_screen.dart**

```dart
// flutter/lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../main.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() { _loading = true; _error = null; });
    try {
      await ApiService.login(_emailCtrl.text.trim(), _passCtrl.text);
      if (mounted) {
        Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const MainShell()));
      }
    } catch (e) {
      setState(() { _error = e.toString().replaceAll('Exception: ', ''); });
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B4332), Color(0xFF2D6A4F), Color(0xFF52B788)],
          ),
        ),
        child: Stack(
          children: [
            // Language toggle top-right
            Positioned(
              top: 40,
              right: 20,
              child: ValueListenableBuilder<String>(
                valueListenable: langNotifier,
                builder: (ctx, lang, _) => TextButton(
                  onPressed: () =>
                      langNotifier.value = lang == 'en' ? 'ur' : 'en',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      lang == 'en' ? 'اردو' : 'EN',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                            color: Colors.black26,
                            blurRadius: 24,
                            offset: Offset(0, 8)),
                      ],
                    ),
                    padding: const EdgeInsets.all(36),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(Icons.grass,
                              color: Colors.white, size: 40),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Virdexa',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Satellite Crop Intelligence',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 13),
                        ),
                        const SizedBox(height: 32),
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: tr('email'),
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _passCtrl,
                          obscureText: true,
                          onSubmitted: (_) => _login(),
                          decoration: InputDecoration(
                            labelText: tr('password'),
                            prefixIcon: const Icon(Icons.lock_outlined),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.danger.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: AppTheme.danger, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(_error!,
                                      style: const TextStyle(
                                          color: AppTheme.danger,
                                          fontSize: 13)),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        _loading
                            ? const CircularProgressIndicator(
                                color: AppTheme.primary)
                            : ElevatedButton(
                                onPressed: _login,
                                child: Text(tr('login')),
                              ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Test the login screen compiles**

```bash
cd /home/ali/Agrosense/agrosense/flutter
flutter build web 2>&1 | tail -8
```

Expected: `✓ Built build/web` — no compile errors.

- [ ] **Step 3: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/screens/login_screen.dart
git commit -m "feat: add login screen with gradient background"
```

---

### Task 8: Main shell (bottom navigation)

**Files:**
- Create: `flutter/lib/screens/main_shell.dart`

- [ ] **Step 1: Create main_shell.dart**

```dart
// flutter/lib/screens/main_shell.dart
import 'package:flutter/material.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'login_screen.dart';
import 'farms_screen.dart';
import 'dashboard_screen.dart';
import 'imagery_screen.dart';
import 'analytics_screen.dart';
import 'smart_farming_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  Field? _selectedField;

  void _onFieldSelected(Field field) {
    setState(() {
      _selectedField = field;
      _tab = 1; // jump to Dashboard after selecting
    });
  }

  Future<void> _logout() async {
    await ApiService.clearToken();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      FarmsScreen(
          onFieldSelected: _onFieldSelected,
          selectedField: _selectedField),
      DashboardScreen(selectedField: _selectedField),
      ImageryScreen(selectedField: _selectedField),
      AnalyticsScreen(selectedField: _selectedField),
      SmartFarmingScreen(selectedField: _selectedField),
    ];

    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.grass, size: 22),
                const SizedBox(width: 8),
                const Text('Virdexa'),
                if (_selectedField != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _selectedField!.name,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.white70),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => langNotifier.value =
                    langNotifier.value == 'en' ? 'ur' : 'en',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    lang == 'en' ? 'اردو' : 'EN',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: tr('logout'),
                onPressed: _logout,
              ),
            ],
          ),
          body: IndexedStack(index: _tab, children: tabs),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            items: [
              BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home),
                  label: tr('farms')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.bar_chart_outlined),
                  activeIcon: const Icon(Icons.bar_chart),
                  label: tr('dashboard')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.satellite_alt_outlined),
                  activeIcon: const Icon(Icons.satellite_alt),
                  label: tr('imagery')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.show_chart),
                  label: tr('analytics')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.wb_sunny_outlined),
                  activeIcon: const Icon(Icons.wb_sunny),
                  label: tr('smart_farming')),
            ],
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 2: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/screens/main_shell.dart
git commit -m "feat: add main shell with bottom navigation and language toggle"
```

---

### Task 9: Farms screen

**Files:**
- Create: `flutter/lib/screens/farms_screen.dart`

- [ ] **Step 1: Create farms_screen.dart**

```dart
// flutter/lib/screens/farms_screen.dart
import 'package:flutter/material.dart';
import '../models/farm.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';

class FarmsScreen extends StatefulWidget {
  final void Function(Field) onFieldSelected;
  final Field? selectedField;

  const FarmsScreen({
    super.key,
    required this.onFieldSelected,
    this.selectedField,
  });

  @override
  State<FarmsScreen> createState() => _FarmsScreenState();
}

class _FarmsScreenState extends State<FarmsScreen> {
  List<Farm>? _farms;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _farms = null; _error = null; });
    try {
      final farms = await ApiService.getFarms();
      setState(() => _farms = farms);
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    }
  }

  void _showFields(BuildContext context, Farm farm) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FieldSheet(
        farm: farm,
        selectedField: widget.selectedField,
        onFieldSelected: (f) {
          Navigator.pop(context);
          widget.onFieldSelected(f);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('farms'),
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          Text(tr('tap_to_select'),
              style: const TextStyle(
                  fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 16),
          if (_error != null)
            ErrorCard(message: _error!, onRetry: _load)
          else if (_farms == null)
            const LoadingCard()
          else if (_farms!.isEmpty)
            EmptyCard(
                message: tr('no_farms'), icon: Icons.agriculture_outlined)
          else
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: GridView.builder(
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 340,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.4,
                  ),
                  itemCount: _farms!.length,
                  itemBuilder: (ctx, i) {
                    final farm = _farms![i];
                    return GestureDetector(
                      onTap: () => _showFields(ctx, farm),
                      child: Container(
                        decoration: AppTheme.cardDecoration,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.agriculture,
                                      color: AppTheme.primary, size: 22),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    farm.name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            if (farm.district != null)
                              Row(children: [
                                const Icon(Icons.location_on_outlined,
                                    size: 14,
                                    color: AppTheme.textSecondary),
                                const SizedBox(width: 4),
                                Text(farm.district!,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary)),
                              ]),
                            const SizedBox(height: 4),
                            if (farm.areaHa != null)
                              Text(
                                '${farm.areaHa!.toStringAsFixed(1)} ha',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary),
                              ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.accent.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                tr('fields'),
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FieldSheet extends StatefulWidget {
  final Farm farm;
  final Field? selectedField;
  final void Function(Field) onFieldSelected;

  const _FieldSheet({
    required this.farm,
    required this.onFieldSelected,
    this.selectedField,
  });

  @override
  State<_FieldSheet> createState() => _FieldSheetState();
}

class _FieldSheetState extends State<_FieldSheet> {
  List<Field>? _fields;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final fields = await ApiService.getFields(widget.farm.id);
      setState(() => _fields = fields);
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (_, ctrl) => Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.agriculture, color: AppTheme.primary),
                const SizedBox(width: 8),
                Text(widget.farm.name,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary)),
              ],
            ),
          ),
          const Divider(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(_error!,
                  style: const TextStyle(color: AppTheme.danger)),
            )
          else if (_fields == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          else
            Expanded(
              child: ListView.builder(
                controller: ctrl,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _fields!.length,
                itemBuilder: (ctx, i) {
                  final field = _fields![i];
                  final isSelected =
                      widget.selectedField?.id == field.id;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isSelected
                        ? AppTheme.primary.withOpacity(0.08)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isSelected
                          ? const BorderSide(color: AppTheme.primary)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.crop_square,
                            color: AppTheme.primary, size: 20),
                      ),
                      title: Text(field.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary)),
                      subtitle: Text(
                        [
                          if (field.cropType != null)
                            field.cropType!.toUpperCase(),
                          if (field.areaHa != null)
                            '${field.areaHa!.toStringAsFixed(1)} ha',
                        ].join(' · '),
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle,
                              color: AppTheme.primary)
                          : const Icon(Icons.chevron_right,
                              color: AppTheme.textSecondary),
                      onTap: () => widget.onFieldSelected(field),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/screens/farms_screen.dart
git commit -m "feat: add farms screen with grid and field selector sheet"
```

---

### Task 10: Dashboard screen

**Files:**
- Create: `flutter/lib/screens/dashboard_screen.dart`

- [ ] **Step 1: Create dashboard_screen.dart**

```dart
// flutter/lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/stat_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/loading_card.dart';

class DashboardScreen extends StatefulWidget {
  final Field? selectedField;
  const DashboardScreen({super.key, this.selectedField});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _data;
  bool _loading = false;
  String? _error;

  Future<void> _runAnalysis() async {
    if (widget.selectedField == null) return;
    setState(() { _loading = true; _error = null; _data = null; });
    try {
      final d = await ApiService.fullAnalysis(widget.selectedField!.id);
      setState(() => _data = d);
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedField == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: EmptyCard(
            message: tr('select_field'),
            icon: Icons.agriculture_outlined,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.selectedField!.name,
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary)),
                    if (widget.selectedField!.cropType != null)
                      Text(
                        widget.selectedField!.cropType!.toUpperCase(),
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _runAnalysis,
              icon: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.play_arrow),
              label: Text(_loading ? tr('running') : tr('run_analysis')),
            ),
          ),
          const SizedBox(height: 20),
          if (_error != null)
            ErrorCard(message: _error!, onRetry: _runAnalysis)
          else if (_data != null)
            _buildResults(_data!),
        ],
      ),
    );
  }

  Widget _buildResults(Map<String, dynamic> d) {
    final stress = d['crop_stress'] as Map<String, dynamic>? ?? {};
    final irrig = d['irrigation'] as Map<String, dynamic>? ?? {};
    final yld = d['yield_prediction'] as Map<String, dynamic>? ?? {};
    final soil = d['soil_assessment'] as Map<String, dynamic>? ?? {};
    final vra = d['vra_zones'] as Map<String, dynamic>? ?? {};
    final vi = d['vegetation_indices'] as Map<String, dynamic>? ?? {};

    final conf = ((stress['confidence'] as num?)?.toDouble() ?? 0) * 100;
    final readiness =
        (yld['harvest_readiness_pct'] as num?)?.toDouble() ?? 0;

    return Column(
      children: [
        _grid([
          // Crop Health
          StatCard(
            title: tr('crop_health'),
            value: stress['prediction']?.toString() ?? '—',
            icon: Icons.eco,
            iconColor: _stressColor(stress['prediction']?.toString()),
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(
                    label: stress['prediction']?.toString() ?? '—'),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: conf / 100,
                  backgroundColor: Colors.grey.shade200,
                  color: AppTheme.primary,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 2),
                Text('${conf.toStringAsFixed(0)}% ${tr('confidence')}',
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          // Irrigation
          StatCard(
            title: tr('irrigation'),
            value: (irrig['recommendation']?.toString() ?? '—')
                .replaceAll('_', ' ')
                .toUpperCase(),
            icon: Icons.water_drop,
            iconColor: AppTheme.accent,
            subtitle:
                '${tr('soil_moisture')}: ${(irrig['soil_moisture_pct'] as num?)?.toStringAsFixed(1) ?? '—'}%  |  '
                '${tr('water_needed')}: ${(irrig['water_amount_mm'] as num?)?.toStringAsFixed(1) ?? '—'} mm',
          ),
        ]),
        const SizedBox(height: 12),
        _grid([
          // Yield
          StatCard(
            title: tr('yield_forecast'),
            value:
                '${(yld['predicted_yield_tha'] as num?)?.toStringAsFixed(2) ?? '—'} t/ha',
            icon: Icons.grain,
            iconColor: const Color(0xFF8B5CF6),
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: readiness / 100,
                  backgroundColor: Colors.grey.shade200,
                  color: const Color(0xFF8B5CF6),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 2),
                Text(
                    '${tr('harvest_readiness')}: ${readiness.toStringAsFixed(0)}%',
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          // Soil
          StatCard(
            title: tr('soil_health'),
            value: soil['ph_status']?.toString() ?? '—',
            icon: Icons.layers,
            iconColor: const Color(0xFFD97706),
            subtitle:
                '${tr('ph')}: ${(soil['soil_ph'] as num?)?.toStringAsFixed(1) ?? '—'}  |  '
                '${tr('salinity')}: ${(soil['salinity_ds_m'] as num?)?.toStringAsFixed(2) ?? '—'} dS/m  |  '
                '${tr('organic_matter')}: ${(soil['organic_matter_pct'] as num?)?.toStringAsFixed(1) ?? '—'}%',
          ),
        ]),
        const SizedBox(height: 12),
        _grid([
          // VRA
          StatCard(
            title: tr('vra_zones'),
            value: vra['zone']?.toString() ?? '—',
            icon: Icons.map,
            iconColor: AppTheme.warning,
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(label: vra['zone']?.toString() ?? '—'),
                const SizedBox(height: 6),
                Text(
                  vra['fertiliser_recommendation']?.toString() ?? '—',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Vegetation Indices
          StatCard(
            title: tr('vegetation_indices'),
            value:
                'NDVI: ${(vi['ndvi'] as num?)?.toStringAsFixed(3) ?? '—'}',
            icon: Icons.satellite_alt,
            iconColor: AppTheme.success,
            subtitle:
                'EVI: ${(vi['evi'] as num?)?.toStringAsFixed(3) ?? '—'}  |  '
                'NDWI: ${(vi['ndwi'] as num?)?.toStringAsFixed(3) ?? '—'}  |  '
                'NDRE: ${(vi['ndre'] as num?)?.toStringAsFixed(3) ?? '—'}',
          ),
        ]),
      ],
    );
  }

  Widget _grid(List<Widget> children) {
    return LayoutBuilder(builder: (ctx, constraints) {
      final twoCol = constraints.maxWidth > 600;
      if (twoCol) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children
              .map((c) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          right: c == children.first ? 6 : 0,
                          left: c == children.last ? 6 : 0),
                      child: c,
                    ),
                  ))
              .toList(),
        );
      }
      return Column(
          children: children
              .map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12), child: c))
              .toList());
    });
  }

  Color _stressColor(String? p) {
    switch (p) {
      case 'Healthy':
        return AppTheme.success;
      case 'Stressed':
        return AppTheme.warning;
      case 'Diseased':
        return AppTheme.danger;
      default:
        return AppTheme.textSecondary;
    }
  }
}
```

- [ ] **Step 2: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/screens/dashboard_screen.dart
git commit -m "feat: add dashboard screen with full ML analysis results"
```

---

### Task 11: Imagery screen

**Files:**
- Create: `flutter/lib/screens/imagery_screen.dart`

- [ ] **Step 1: Create imagery_screen.dart**

```dart
// flutter/lib/screens/imagery_screen.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';

class ImageryScreen extends StatefulWidget {
  final Field? selectedField;
  const ImageryScreen({super.key, this.selectedField});

  @override
  State<ImageryScreen> createState() => _ImageryScreenState();
}

class _ImageryScreenState extends State<ImageryScreen> {
  String _bandType = 'truecolor';
  String _startDate = '2024-01-01';
  String _endDate = '2024-06-01';
  Uint8List? _imageBytes;
  bool _loading = false;
  String? _error;

  final List<Map<String, String>> _bands = [
    {'key': 'truecolor', 'label': 'True Color'},
    {'key': 'falsecolor', 'label': 'False Color'},
    {'key': 'ndvi', 'label': 'NDVI'},
    {'key': 'agriculture', 'label': 'Agriculture'},
    {'key': 'vegetation', 'label': 'Vegetation'},
    {'key': 'ndre', 'label': 'NDRE'},
  ];

  Future<void> _loadImage() async {
    if (widget.selectedField == null) return;
    setState(() { _loading = true; _error = null; });
    try {
      final bytes = await ApiService.getBandImage(
        widget.selectedField!.id,
        _bandType,
        _startDate,
        _endDate,
      );
      setState(() => _imageBytes = bytes);
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = DateTime.tryParse(isStart ? _startDate : _endDate) ??
        DateTime(2024, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      final s =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        if (isStart) {
          _startDate = s;
        } else {
          _endDate = s;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedField == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: EmptyCard(
              message: tr('select_field'), icon: Icons.satellite_alt),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.selectedField!.name,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 16),

          // Band selector chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _bands.map((b) {
              final selected = _bandType == b['key'];
              return ChoiceChip(
                label: Text(b['label']!),
                selected: selected,
                onSelected: (_) => setState(() => _bandType = b['key']!),
                selectedColor: AppTheme.primary,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: selected ? AppTheme.primary : Colors.grey.shade300,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Date range row
          Row(
            children: [
              Expanded(
                child: _DateButton(
                  label: tr('start_date'),
                  value: _startDate,
                  onTap: () => _pickDate(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DateButton(
                  label: tr('end_date'),
                  value: _endDate,
                  onTap: () => _pickDate(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _loadImage,
              icon: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.satellite_alt),
              label: Text(_loading ? tr('loading_image') : tr('load_image')),
            ),
          ),
          const SizedBox(height: 20),

          if (_error != null)
            ErrorCard(message: _error!, onRetry: _loadImage)
          else if (_loading)
            LoadingCard(message: tr('loading_image'))
          else if (_imageBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                _imageBytes!,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateButton(
      {required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today,
                size: 16, color: AppTheme.primary),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 10, color: AppTheme.textSecondary)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/screens/imagery_screen.dart
git commit -m "feat: add imagery screen with band selector and satellite view"
```

---

### Task 12: Analytics screen

**Files:**
- Create: `flutter/lib/screens/analytics_screen.dart`

- [ ] **Step 1: Create analytics_screen.dart**

```dart
// flutter/lib/screens/analytics_screen.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';
import '../widgets/status_badge.dart';

class AnalyticsScreen extends StatefulWidget {
  final Field? selectedField;
  const AnalyticsScreen({super.key, this.selectedField});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  List<dynamic>? _history;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.selectedField != null) _load();
  }

  @override
  void didUpdateWidget(AnalyticsScreen old) {
    super.didUpdateWidget(old);
    if (widget.selectedField?.id != old.selectedField?.id &&
        widget.selectedField != null) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() { _history = null; _error = null; });
    try {
      final h = await ApiService.getPredictionHistory(widget.selectedField!.id);
      setState(() => _history = h);
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedField == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: EmptyCard(
              message: tr('select_field'), icon: Icons.show_chart),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('analytics'),
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary)),
          Text(widget.selectedField!.name,
              style: const TextStyle(
                  fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 16),
          if (_error != null)
            ErrorCard(message: _error!, onRetry: _load)
          else if (_history == null)
            const LoadingCard()
          else if (_history!.isEmpty)
            EmptyCard(message: tr('no_history'), icon: Icons.history)
          else ...[
            _buildNdviChart(),
            const SizedBox(height: 16),
            _buildHistoryList(),
          ],
        ],
      ),
    );
  }

  Widget _buildNdviChart() {
    final stressItems = _history!
        .where((h) => h['model_type'] == 'crop_stress')
        .toList();
    if (stressItems.isEmpty) return const SizedBox.shrink();

    final spots = stressItems.asMap().entries.map((e) {
      final vi = e.value['input_data']?['vegetation_indices'];
      final ndvi = (vi?['ndvi'] as num?)?.toDouble() ?? 0;
      return FlSpot(e.key.toDouble(), ndvi);
    }).toList();

    return Container(
      decoration: AppTheme.cardDecoration,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('NDVI Trend',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: 0.1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: Colors.grey.shade200,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (v, _) => Text(
                        v.toStringAsFixed(1),
                        style: const TextStyle(
                            fontSize: 10, color: AppTheme.textSecondary),
                      ),
                    ),
                  ),
                  bottomTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                minY: 0,
                maxY: 1,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppTheme.primary,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.primary.withOpacity(0.08),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList() {
    return Container(
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(tr('prediction_history'),
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _history!.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 16),
            itemBuilder: (ctx, i) {
              final h = _history![i] as Map<String, dynamic>;
              final pred = h['prediction']?.toString() ?? '—';
              final conf =
                  ((h['confidence'] as num?)?.toDouble() ?? 0) * 100;
              final model = h['model_type']?.toString() ?? '';
              final date = h['created_at']?.toString().split('T').first ?? '';
              return ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.analytics_outlined,
                      color: AppTheme.primary, size: 18),
                ),
                title: Row(
                  children: [
                    StatusBadge(label: pred),
                    const SizedBox(width: 8),
                    Text(
                      model.replaceAll('_', ' ').toUpperCase(),
                      style: const TextStyle(
                          fontSize: 10, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                subtitle: Text(
                  '$date · ${conf.toStringAsFixed(0)}% confidence',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/screens/analytics_screen.dart
git commit -m "feat: add analytics screen with NDVI chart and history list"
```

---

### Task 13: Smart Farming screen

**Files:**
- Create: `flutter/lib/screens/smart_farming_screen.dart`

- [ ] **Step 1: Create smart_farming_screen.dart**

```dart
// flutter/lib/screens/smart_farming_screen.dart
import 'package:flutter/material.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../l10n.dart';
import '../widgets/loading_card.dart';
import '../widgets/stat_card.dart';

class SmartFarmingScreen extends StatefulWidget {
  final Field? selectedField;
  const SmartFarmingScreen({super.key, this.selectedField});

  @override
  State<SmartFarmingScreen> createState() => _SmartFarmingScreenState();
}

class _SmartFarmingScreenState extends State<SmartFarmingScreen> {
  Map<String, dynamic>? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.selectedField != null) _load();
  }

  @override
  void didUpdateWidget(SmartFarmingScreen old) {
    super.didUpdateWidget(old);
    if (widget.selectedField?.id != old.selectedField?.id &&
        widget.selectedField != null) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() { _data = null; _error = null; });
    try {
      final d = await ApiService.getWeather(widget.selectedField!.id);
      setState(() => _data = d);
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedField == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: EmptyCard(message: tr('select_field'), icon: Icons.wb_sunny),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('smart_farming'),
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary)),
          Text(widget.selectedField!.name,
              style: const TextStyle(
                  fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 16),
          if (_error != null)
            ErrorCard(message: _error!, onRetry: _load)
          else if (_data == null)
            const LoadingCard()
          else
            _buildContent(_data!),
        ],
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> d) {
    final current = d['current'] as Map<String, dynamic>? ?? {};
    final forecast = d['forecast'] as List<dynamic>? ?? [];
    final alerts = d['alerts'] as List<dynamic>? ?? [];
    final planting = d['planting'] as Map<String, dynamic>? ?? {};
    final score = (planting['suitability_score'] as num?)?.toDouble() ?? 0;

    return Column(
      children: [
        // Current weather card
        Container(
          decoration: AppTheme.cardDecoration,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.wb_sunny, color: AppTheme.warning, size: 28),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('current_weather'),
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary)),
                      Text(
                        current['condition']?.toString() ?? '—',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    '${(current['temperature_c'] as num?)?.toStringAsFixed(0) ?? '—'}°C',
                    style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _WeatherStat(
                      icon: Icons.water_drop_outlined,
                      label: tr('humidity'),
                      value:
                          '${(current['humidity_pct'] as num?)?.toStringAsFixed(0) ?? '—'}%'),
                  _WeatherStat(
                      icon: Icons.air,
                      label: tr('wind'),
                      value:
                          '${(current['wind_speed_kmh'] as num?)?.toStringAsFixed(0) ?? '—'} km/h'),
                  _WeatherStat(
                      icon: Icons.grain,
                      label: tr('precipitation'),
                      value:
                          '${(current['precipitation_mm'] as num?)?.toStringAsFixed(1) ?? '—'} mm'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 7-day forecast
        if (forecast.isNotEmpty) ...[
          Container(
            decoration: AppTheme.cardDecoration,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('forecast'),
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 90,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: forecast.length,
                    itemBuilder: (ctx, i) {
                      final day = forecast[i] as Map<String, dynamic>;
                      final date =
                          day['date']?.toString().split('-').skip(1).join('/') ??
                              '—';
                      return Container(
                        width: 70,
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: i == 0
                              ? AppTheme.primary.withOpacity(0.08)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: i == 0
                                ? AppTheme.primary.withOpacity(0.3)
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(date,
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.textSecondary)),
                            const SizedBox(height: 4),
                            const Icon(Icons.wb_sunny,
                                color: AppTheme.warning, size: 20),
                            const SizedBox(height: 4),
                            Text(
                              '${(day['temp_max_c'] as num?)?.toStringAsFixed(0) ?? '—'}°',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Planting suitability
        Container(
          decoration: AppTheme.cardDecoration,
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: score / 100,
                      backgroundColor: Colors.grey.shade200,
                      color: _scoreColor(score),
                      strokeWidth: 8,
                    ),
                    Text(
                      '${score.toStringAsFixed(0)}%',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _scoreColor(score)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('planting_score'),
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary)),
                    const SizedBox(height: 6),
                    if (planting['ideal_planting_date'] != null)
                      Text(
                        '${tr('ideal_date')}: ${planting['ideal_planting_date']}',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    if (planting['water_requirement_mm'] != null)
                      Text(
                        '${tr('water_req')}: ${(planting['water_requirement_mm'] as num).toStringAsFixed(0)} mm',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Alerts
        Container(
          decoration: AppTheme.cardDecoration,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('alerts'),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary)),
              const SizedBox(height: 12),
              if (alerts.isEmpty)
                Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: AppTheme.success, size: 18),
                    const SizedBox(width: 8),
                    Text(tr('no_alerts'),
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 13)),
                  ],
                )
              else
                ...alerts.map((a) {
                  final alert = a as Map<String, dynamic>;
                  final severity =
                      alert['severity']?.toString() ?? 'medium';
                  final color = severity == 'high'
                      ? AppTheme.danger
                      : AppTheme.warning;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber, color: color, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            alert['message']?.toString() ?? '—',
                            style: TextStyle(
                                fontSize: 13, color: color),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Color _scoreColor(double s) {
    if (s >= 70) return AppTheme.success;
    if (s >= 40) return AppTheme.warning;
    return AppTheme.danger;
  }
}

class _WeatherStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _WeatherStat(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.accent, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary)),
          Text(label,
              style: const TextStyle(
                  fontSize: 10, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/lib/screens/smart_farming_screen.dart
git commit -m "feat: add smart farming screen with weather, forecast, planting score"
```

---

### Task 14: Build for web and run

- [ ] **Step 1: Build the web app**

```bash
cd /home/ali/Agrosense/agrosense/flutter
flutter build web --release 2>&1 | tail -8
```

Expected: `✓ Built build/web`

- [ ] **Step 2: Run in Chrome for testing**

```bash
flutter run -d chrome
```

Expected: Chrome opens with the Virdexa login screen. Log in with `areo5459@gmail.com` / `12345678`.

- [ ] **Step 3: Test on iPad over Wi-Fi**

```bash
# Serve the built web app on local network
cd build/web
python3 -m http.server 8090
```

Open on iPad: `http://<YOUR_LOCAL_IP>:8090` — the full app runs in Safari.

Get your local IP with:
```bash
hostname -I | awk '{print $1}'
```

- [ ] **Step 4: Final commit**

```bash
cd /home/ali/Agrosense/agrosense
git add flutter/
git commit -m "feat: complete Flutter Web app — all 5 screens implemented"
git push
```
