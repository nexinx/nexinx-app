import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api.dart';
import 'models.dart';

enum AuthStatus { loading, signedIn, signedOut }

/// Who is signed in. The UI rebuilds from this (see AuthGate in app.dart).
class AuthController extends ChangeNotifier {
  AuthController._() {
    Api.instance.onSessionExpired = () {
      if (status == AuthStatus.signedIn) {
        sessionMessage = 'Your session has expired. Please sign in again.';
        _signedOut();
      }
    };
  }
  static final AuthController instance = AuthController._();

  AuthStatus status = AuthStatus.loading;
  User? user;

  /// Shown once on the login screen (e.g. after the session expired).
  String? sessionMessage;

  /// Restores a remembered session on app start.
  Future<void> restore() async {
    if (!Api.instance.hasStoredSession) return _signedOut();
    try {
      final data = await Api.instance.refreshSession();
      data == null ? _signedOut() : _apply(data);
    } on DioException {
      // Offline at start: keep the stored session so the next attempt can use it.
      sessionMessage = 'Cannot reach the server. Check your connection and try again.';
      status = AuthStatus.signedOut;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password, {required bool remember}) async {
    await Api.instance.setRemember(remember);
    final r = await Api.instance.dio.post<Json>('/auth/login', data: {'email': email.trim(), 'password': password});
    _apply(r.data!);
  }

  /// Returns the "waiting for approval" message, or null when the account could sign in right away.
  Future<String?> register({required String fullName, required String email, required String password}) async {
    final r = await Api.instance.dio.post<Json>('/auth/register',
        data: {'full_name': fullName.trim(), 'email': email.trim(), 'password': password});
    final data = r.data!;
    if (data['pending_approval'] == true) return '${data['detail']}';
    _apply(data);
    return null;
  }

  Future<void> logout() async {
    try {
      await Api.instance.dio.post('/auth/logout');
    } catch (_) {
      // the local session is cleared regardless
    }
    await Api.instance.clearSession();
    _signedOut();
  }

  /// After a password change the API signs out every session.
  Future<void> endSession(String message) async {
    sessionMessage = message;
    await Api.instance.clearSession();
    _signedOut();
  }

  void updateUser(User u) {
    user = u;
    notifyListeners();
  }

  void _apply(Json data) {
    Api.instance.setAccessToken(data['access_token'] as String);
    user = User.fromJson(data['user'] as Json);
    status = AuthStatus.signedIn;
    notifyListeners();
  }

  void _signedOut() {
    Api.instance.setAccessToken(null);
    user = null;
    status = AuthStatus.signedOut;
    notifyListeners();
  }
}
