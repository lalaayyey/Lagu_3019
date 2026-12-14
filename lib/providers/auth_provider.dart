import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api) {
    final initial = _api.currentUser;
    if (initial != null) {
      _user = initial;
      _status = AuthStatus.authenticated;
    }
    _subscription = _api.authStateChanges().listen(_onAuthStateChanged);
  }

  final AuthApi _api;
  StreamSubscription<AppUser?>? _subscription;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  bool _isBusy = false;
  String? _errorMessage;
  bool _disposed = false;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  void _onAuthStateChanged(AppUser? user) {
    _user = user;
    _status = user == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    _notifySafely();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _notifySafely();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    _notifySafely();

    try {
      final signedInUser = await _api.signIn(email: email, password: password);
      _user = signedInUser;
      _status = AuthStatus.authenticated;
      return true;
    } on AuthApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isBusy = false;
      _notifySafely();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    _notifySafely();

    try {
      final registeredUser = await _api.register(
        email: email,
        password: password,
        displayName: displayName,
      );
      _user = registeredUser;
      _status = AuthStatus.authenticated;
      return true;
    } on AuthApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isBusy = false;
      _notifySafely();
    }
  }

  Future<void> signOut() async {
    _isBusy = true;
    _errorMessage = null;
    _notifySafely();

    try {
      await _api.signOut();
      _user = null;
      _status = AuthStatus.unauthenticated;
    } on AuthApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isBusy = false;
      _notifySafely();
    }
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
