import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static ApiService get instance => _instance;

  String? _token;
  Map<String, dynamic>? _currentUser;
  SharedPreferences? _prefs;

  String? get token => _token;
  Map<String, dynamic>? get currentUser => _currentUser;
  String? get userId => _currentUser?['id']?.toString();
  String? get userRole => _currentUser?['role']?.toString();
  bool get isAuthenticated => _token != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _token = _prefs?.getString('jwt_token');
    final userData = _prefs?.getString('current_user');
    if (userData != null) {
      _currentUser = jsonDecode(userData) as Map<String, dynamic>;
    }
  }

  void saveAuth(String token, Map<String, dynamic> user) {
    _token = token;
    _currentUser = user;
    _prefs?.setString('jwt_token', token);
    _prefs?.setString('current_user', jsonEncode(user));
  }

  void clearAuth() {
    _token = null;
    _currentUser = null;
    _prefs?.remove('jwt_token');
    _prefs?.remove('current_user');
  }

  Future<dynamic> get(String path, {Map<String, String>? queryParams}) async {
    try {
      final uri = Uri.parse('$API_BASE_URL$path').replace(queryParameters: queryParams);
      final response = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse('$API_BASE_URL$path');
      final response = await http
          .post(uri, headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse('$API_BASE_URL$path');
      final response = await http
          .put(uri, headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  Future<dynamic> patch(String path, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse('$API_BASE_URL$path');
      final response = await http
          .patch(uri, headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final uri = Uri.parse('$API_BASE_URL$path');
      final response = await http.delete(uri, headers: _headers).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }
    String errMsg = 'Request failed with status ${response.statusCode}';
    try {
      if (response.body.isNotEmpty) {
        final errBody = jsonDecode(response.body);
        if (errBody is Map && errBody.containsKey('error')) {
          errMsg = errBody['error'].toString();
        }
      }
    } catch (_) {}
    throw ApiException(errMsg);
  }

  // Convenience methods for screens
  Future<String?> getUserRole([String? userId]) async {
    return _currentUser?['role']?.toString();
  }

  Future<bool> isProfileComplete(String role) async {
    try {
      final res = await get('/auth/profile-complete');
      return res is Map && res['complete'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchHospitals() async {
    try {
      final res = await get('/hospitals');
      if (res is List) {
        return res.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}
