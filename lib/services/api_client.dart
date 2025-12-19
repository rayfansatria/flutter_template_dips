import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/user_model.dart';
import '../models/attendance_model.dart';
import '../utils/constants.dart';

class ApiClient {
  final ApiConfig apiConfig;
  String? _token;

  ApiClient({required this.apiConfig});

  /// Set auth token for subsequent requests
  void setToken(String token) {
    _token = token;
  }

  /// Get stored token from SharedPreferences
  Future<String?> getStoredToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.keyUserToken);
  }

  /// Get headers with optional auth token
  Map<String, String> _headers({bool includeAuth = true}) {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (includeAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }

    return headers;
  }

  /// Login user and return token + user data
  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final url = Uri.parse('${apiConfig.baseUrl}/auth/login');
      final response = await http.post(
        url,
        headers: _headers(includeAuth: false),
        body: json.encode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = json.decode(response.body);
        if (data['token'] != null) {
          _token = data['token'];
          // Save token to prefs
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(AppConstants.keyUserToken, _token!);
        }
        return data;
      }
      return null;
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

  /// Clock in with location and photo
  Future<Map<String, dynamic>?> clockIn({
    required double latitude,
    required double longitude,
    String? photoBase64,
  }) async {
    try {
      final url = Uri.parse('${apiConfig.baseUrl}${apiConfig.checkInPath}');
      final response = await http.post(
        url,
        headers: _headers(),
        body: json.encode({
          'datetime': DateTime.now().toIso8601String(),
          'latitude': latitude,
          'longitude': longitude,
          'photo': photoBase64,
        }),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('Clock in error: $e');
      return null;
    }
  }

  /// Clock out with location and photo
  Future<Map<String, dynamic>?> clockOut({
    required double latitude,
    required double longitude,
    String? photoBase64,
  }) async {
    try {
      final url = Uri.parse('${apiConfig.baseUrl}${apiConfig.checkOutPath}');
      final response = await http.post(
        url,
        headers: _headers(),
        body: json.encode({
          'datetime': DateTime.now().toIso8601String(),
          'latitude': latitude,
          'longitude': longitude,
          'photo': photoBase64,
        }),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('Clock out error: $e');
      return null;
    }
  }

  /// Get attendance history with optional date filters
  Future<List<AttendanceModel>?> getAttendanceHistory({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var url = '${apiConfig.baseUrl}/attendance/history';
      final params = <String, String>{};

      if (startDate != null) {
        params['start_date'] = startDate.toIso8601String();
      }
      if (endDate != null) {
        params['end_date'] = endDate.toIso8601String();
      }

      if (params.isNotEmpty) {
        url += '?${Uri(queryParameters: params).query}';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: _headers(),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = json.decode(response.body);
        if (data['data'] is List) {
          return (data['data'] as List)
              .map((item) => AttendanceModel.fromJson(item))
              .toList();
        }
      }
      return null;
    } catch (e) {
      print('Get history error: $e');
      return null;
    }
  }

  /// Get user profile
  Future<UserModel?> getUserProfile() async {
    try {
      final url = Uri.parse('${apiConfig.baseUrl}/user/profile');
      final response = await http.get(url, headers: _headers());

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = json.decode(response.body);
        return UserModel.fromJson(data['user'] ?? data);
      }
      return null;
    } catch (e) {
      print('Get profile error: $e');
      return null;
    }
  }

  /// Logout user
  Future<bool> logout() async {
    try {
      final url = Uri.parse('${apiConfig.baseUrl}/auth/logout');
      final response = await http.post(url, headers: _headers());

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _token = null;
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(AppConstants.keyUserToken);
        return true;
      }
      return false;
    } catch (e) {
      print('Logout error: $e');
      return false;
    }
  }
}
