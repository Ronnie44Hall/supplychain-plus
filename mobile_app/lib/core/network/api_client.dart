import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  ApiClient()
      : _dio = Dio(
          BaseOptions(
            baseUrl: const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://10.0.2.2:4000/api/v1',
            ),
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 20),
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_token != null && _token!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          handler.next(options);
        },
      ),
    );
  }

  static const _tokenKey = 'session_access_token';
  static const _userNameKey = 'session_user_name';
  static const _roleKey = 'session_role';
  static const _organizationKey = 'session_organization';

  final Dio _dio;
  String? _token;

  Future<void> restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    _token = preferences.getString(_tokenKey);
  }

  Future<void> saveSession({
    required String accessToken,
    required String userName,
    required String role,
    required String organization,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    _token = accessToken;
    await preferences.setString(_tokenKey, accessToken);
    await preferences.setString(_userNameKey, userName);
    await preferences.setString(_roleKey, role);
    await preferences.setString(_organizationKey, organization);
  }

  Future<Map<String, String>?> getSavedSession() async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString(_tokenKey);
    final userName = preferences.getString(_userNameKey);
    final role = preferences.getString(_roleKey);
    final organization = preferences.getString(_organizationKey);

    if (token == null || userName == null || role == null || organization == null) {
      return null;
    }

    _token = token;
    return {
      'accessToken': token,
      'userName': userName,
      'role': role,
      'organization': organization,
    };
  }

  Future<void> clearSession() async {
    final preferences = await SharedPreferences.getInstance();
    _token = null;
    await preferences.remove(_tokenKey);
    await preferences.remove(_userNameKey);
    await preferences.remove(_roleKey);
    await preferences.remove(_organizationKey);
  }

  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) =>
      _dio.get(path, queryParameters: queryParameters);

  Future<Response<dynamic>> post(String path, {dynamic data}) => _dio.post(path, data: data);

  Future<Response<dynamic>> patch(String path, {dynamic data}) => _dio.patch(path, data: data);
}
