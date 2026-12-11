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

  static Future<void> register(String name, String email, String password) async {
    final res = await http.post(
      Uri.parse('$kApiBase/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password, 'role': 'farmer'}),
    );
    if (res.statusCode == 201) return;
    final detail = jsonDecode(res.body)['detail'];
    throw Exception(detail is String ? detail : 'Registration failed');
  }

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

  static Future<Map<String, dynamic>> updateMe({
    String? name,
    String? currentPassword,
    String? newPassword,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (currentPassword != null) body['current_password'] = currentPassword;
    if (newPassword != null) body['new_password'] = newPassword;
    final res = await http.put(
      Uri.parse('$kApiBase/auth/me'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    final detail = jsonDecode(res.body)['detail'];
    throw Exception(detail is String ? detail : 'Update failed');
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

  static Future<Map<String, dynamic>> analyzeSatellite(
    String fieldId,
    String startDate,
    String endDate, {
    double maxCloudPct = 20.0,
  }) async {
    final res = await http
        .post(
          Uri.parse('$kApiBase/imagery/analyze'),
          headers: _headers,
          body: jsonEncode({
            'field_id': fieldId,
            'start_date': startDate,
            'end_date': endDate,
            'max_cloud_pct': maxCloudPct,
          }),
        )
        .timeout(const Duration(seconds: 180));
    _checkAuth(res);
    if (res.statusCode != 200) {
      final detail = jsonDecode(res.body)['detail'] ?? 'Satellite analysis failed';
      throw Exception(detail);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }


  static Future<Uint8List> getBandImage(
    String fieldId,
    String bandType,
    String startDate,
    String endDate, {
    double maxCloudPct = 20.0,
  }) async {
    final uri = Uri.parse('$kApiBase/imagery/field/$fieldId/bands/$bandType')
        .replace(queryParameters: {
      'start_date': startDate,
      'end_date': endDate,
      'max_cloud_pct': maxCloudPct.toString(),
    });
    final res =
        await http.get(uri, headers: _headers).timeout(const Duration(seconds: 90));
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Imagery request failed');
    return res.bodyBytes;
  }

  // ── Email Alert ───────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> sendEmailAlert(String fieldId) async {
    final res = await http
        .post(
          Uri.parse('$kApiBase/ml/field/$fieldId/send-alert'),
          headers: _headers,
          body: jsonEncode({}),
        )
        .timeout(const Duration(seconds: 30));
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Failed to send alert');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Create Farm ───────────────────────────────────────────────────────────

  static Future<void> createFarm({
    required String name,
    String? district,
    String? province,
    double? areaHa,
    double? latitude,
    double? longitude,
  }) async {
    final res = await http.post(
      Uri.parse('$kApiBase/farms/'),
      headers: _headers,
      body: jsonEncode({
        'name': name,
        if (district != null && district.isNotEmpty) 'district': district,
        if (province != null && province.isNotEmpty) 'province': province,
        if (areaHa != null) 'area_ha': areaHa,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      }),
    );
    _checkAuth(res);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to create farm');
    }
  }

  // ── PDF Export ────────────────────────────────────────────────────────────

  static Future<Uint8List> exportPdf(String fieldId) async {
    final res = await http
        .get(
          Uri.parse('$kApiBase/ml/field/$fieldId/export-pdf'),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 120));
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('PDF export failed: ${res.statusCode}');
    return res.bodyBytes;
  }

  // ── Create Field ──────────────────────────────────────────────────────────

  static Future<void> createField({
    required String farmId,
    required String name,
    String? cropType,
    double? areaHa,
  }) async {
    final res = await http.post(
      Uri.parse('$kApiBase/fields/'),
      headers: _headers,
      body: jsonEncode({
        'farm_id': farmId,
        'name': name,
        if (cropType != null && cropType.isNotEmpty) 'crop_type': cropType,
        if (areaHa != null) 'area_ha': areaHa,
      }),
    );
    _checkAuth(res);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to create field');
    }
  }

  // ── Delete Field ──────────────────────────────────────────────────────────

  static Future<void> deleteField(String fieldId) async {
    final res = await http.delete(
      Uri.parse('$kApiBase/fields/$fieldId'),
      headers: _headers,
    );
    _checkAuth(res);
    if (res.statusCode != 204 && res.statusCode != 200) {
      throw Exception('Failed to delete field');
    }
  }

  // ── Delete Farm ───────────────────────────────────────────────────────────

  static Future<void> deleteFarm(String farmId) async {
    final res = await http.delete(
      Uri.parse('$kApiBase/farms/$farmId'),
      headers: _headers,
    );
    _checkAuth(res);
    if (res.statusCode != 204 && res.statusCode != 200) {
      throw Exception('Failed to delete farm');
    }
  }

  // ── Vegetation Index History ───────────────────────────────────────────────

  static Future<List<dynamic>> getIndexHistory(String fieldId) async {
    final res = await http.get(
      Uri.parse('$kApiBase/imagery/field/$fieldId/history?limit=20'),
      headers: _headers,
    );
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Failed to load index history');
    return jsonDecode(res.body) as List<dynamic>;
  }

  // ── Anomaly Detection ─────────────────────────────────────────────────────

  /// Returns anomaly data, or an empty map when not enough baseline data yet.
  static Future<Map<String, dynamic>> getAnomalyDetection(String fieldId) async {
    final res = await http.get(
      Uri.parse('$kApiBase/ml/field/$fieldId/anomaly'),
      headers: _headers,
    ).timeout(const Duration(seconds: 20));
    _checkAuth(res);
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 400) return {};   // not enough data yet — not an error
    throw Exception('Anomaly detection failed: ${res.statusCode}');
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
      Uri.parse('$kApiBase/weather/smart-farming/$fieldId'),
      headers: _headers,
    ).timeout(const Duration(seconds: 30));
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Failed to load weather');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> getCurrentWeather(String fieldId) async {
    final res = await http.get(
      Uri.parse('$kApiBase/weather/current/$fieldId'),
      headers: _headers,
    ).timeout(const Duration(seconds: 15));
    _checkAuth(res);
    if (res.statusCode != 200) throw Exception('Failed to load current weather');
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
