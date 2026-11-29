import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server used until the user sets another one on the login screen.
/// Override at build time: flutter run --dart-define=SERVER_URL=https://app.example.com
const defaultServerUrl = String.fromEnvironment('SERVER_URL', defaultValue: 'http://10.0.2.2:8000');

/// HTTP client for nexinx-api.
///
/// The API keeps the refresh token in an httpOnly cookie (`epaper_refresh`) scoped to
/// /api/v1/auth. A browser handles that cookie itself; here it is read from `Set-Cookie`
/// and sent back on the auth calls. With "Remember me" it is kept in the Keychain /
/// Keystore, otherwise only in memory. The short-lived access token is never stored.
class Api {
  Api._();
  static final Api instance = Api._();

  static const _cookieName = 'epaper_refresh';
  static const _authPaths = {'/auth/login', '/auth/register', '/auth/refresh', '/auth/logout'};

  final _secure = const FlutterSecureStorage();
  final Dio dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    headers: {'Accept': 'application/json'},
  ));

  String serverUrl = defaultServerUrl;
  bool remember = true;
  String? _access;
  String? _refresh;
  Future<Map<String, dynamic>?>? _refreshing;

  /// Called when the session can't be renewed (signed out elsewhere, expired, blocked).
  void Function()? onSessionExpired;

  String get baseUrl => '${serverUrl.replaceAll(RegExp(r'/+$'), '')}/api/v1';
  bool get hasStoredSession => _refresh != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    serverUrl = prefs.getString('server_url') ?? defaultServerUrl;
    remember = prefs.getBool('remember') ?? true;
    try {
      _refresh = await _secure.read(key: _cookieName);
    } catch (_) {
      _refresh = null; // keystore unavailable or reset: sign in again
    }
    dio.options.baseUrl = baseUrl;
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (o, handler) {
        if (_access != null) o.headers['Authorization'] = 'Bearer $_access';
        if (_refresh != null && o.path.startsWith('/auth/')) o.headers['Cookie'] = '$_cookieName=$_refresh';
        handler.next(o);
      },
      onResponse: (r, handler) async {
        await _captureCookie(r.headers);
        handler.next(r);
      },
      onError: (e, handler) async {
        if (e.response != null) await _captureCookie(e.response!.headers);
        final o = e.requestOptions;
        final retryable = e.response?.statusCode == 401 && !_authPaths.contains(o.path) && o.extra['retried'] != true;
        if (retryable) {
          Map<String, dynamic>? session;
          try {
            session = await refreshSession();
          } on DioException {
            return handler.next(e); // offline: keep the session, report the original error
          }
          if (session != null) {
            o.extra['retried'] = true;
            try {
              return handler.resolve(await dio.fetch(o));
            } on DioException catch (e2) {
              return handler.next(e2);
            }
          }
          onSessionExpired?.call();
        }
        handler.next(e);
      },
    ));
  }

  Future<void> setServer(String url) async {
    var u = url.trim();
    if (u.isEmpty) return;
    if (!u.startsWith('http://') && !u.startsWith('https://')) u = 'https://$u';
    serverUrl = u.replaceAll(RegExp(r'/+$'), '');
    dio.options.baseUrl = baseUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', serverUrl);
    await clearSession(); // a session belongs to one server
  }

  Future<void> setRemember(bool value) async {
    remember = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember', value);
  }

  void setAccessToken(String? token) => _access = token;

  /// New access token from the refresh cookie. Returns the token response, or null without a session.
  /// Concurrent callers share one request.
  Future<Map<String, dynamic>?> refreshSession() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<Map<String, dynamic>?> _doRefresh() async {
    if (_refresh == null) return null;
    final r = await dio.post<Map<String, dynamic>>('/auth/refresh');
    final data = r.data;
    // The API answers 200 {"authenticated": false} when the session is gone.
    if (data == null || data['access_token'] == null) {
      await _storeRefresh(null);
      _access = null;
      return null;
    }
    _access = data['access_token'] as String;
    return data;
  }

  Future<void> clearSession() async {
    _access = null;
    await _storeRefresh(null);
  }

  Future<void> _captureCookie(Headers headers) async {
    for (final line in headers['set-cookie'] ?? const <String>[]) {
      final pair = line.split(';').first;
      final eq = pair.indexOf('=');
      if (eq < 0 || pair.substring(0, eq).trim() != _cookieName) continue;
      final value = pair.substring(eq + 1).trim().replaceAll('"', '');
      final expired = line.toLowerCase().contains('max-age=0') || line.contains('1970');
      await _storeRefresh(value.isEmpty || expired ? null : value);
    }
  }

  Future<void> _storeRefresh(String? value) async {
    _refresh = value;
    try {
      if (value != null && remember) {
        await _secure.write(key: _cookieName, value: value);
      } else {
        await _secure.delete(key: _cookieName);
      }
    } catch (_) {
      // storage unavailable: the session lasts until the app closes
    }
  }
}

/// A readable message for any error coming out of the API client.
String errorMessage(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['detail'] != null) {
      final detail = data['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty && detail.first is Map) {
        final first = detail.first as Map;
        final msg = '${first['msg'] ?? 'Invalid value'}'.replaceFirst('Value error, ', '');
        final loc = (first['loc'] as List?)?.where((p) => p != 'body').join('.') ?? '';
        return loc.isEmpty ? msg : '$loc: $msg';
      }
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'The server is taking too long to answer. Try again.';
      case DioExceptionType.connectionError:
        return 'Cannot reach the server. Check your connection and the server address.';
      default:
        break;
    }
    if (error.response?.statusCode == 429) return 'Too many attempts. Please wait and try again.';
    if (error.response?.statusCode == 403) return 'You do not have permission to do this.';
  }
  return 'Something went wrong. Please try again.';
}
