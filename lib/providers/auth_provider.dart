// AI-assisted: Google Antigravity (Gemini), see AI Log #2
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/transit_backend_service.dart';

/// Manages user authentication lifecycle, profile updates, and favorite routes.
class AuthProvider extends ChangeNotifier {
  final TransitBackendService _backend;

  AppUser? _currentUser;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  AuthProvider({required this._backend});

  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  bool get isFirebaseConnected => _backend.isFirebaseConnected;

  List<String> get favoriteRouteIds =>
      _currentUser?.favoriteRoutes ?? const [];

  bool isFavoriteRoute(String routeId) =>
      favoriteRouteIds.contains(routeId);

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> checkAuthSession() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      _currentUser = await _backend.restoreSession();
      _isInitialized = true;
      return _currentUser != null;
    } catch (e) {
      _errorMessage = _cleanError(e);
      _isInitialized = true;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      _currentUser = await _backend.signIn(email: email, password: password);
      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      _currentUser = await _backend.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateFullName(String newName) async {
    final user = _currentUser;
    if (user == null) return false;

    _setLoading(true);
    _errorMessage = null;
    try {
      _currentUser = await _backend.updateUserName(
        userId: user.userId,
        fullName: newName,
      );
      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> toggleFavoriteRoute(String routeId) async {
    final user = _currentUser;
    if (user == null) return false;

    _errorMessage = null;
    try {
      _currentUser = await _backend.toggleFavoriteRoute(
        userId: user.userId,
        routeId: routeId,
        currentFavorites: user.favoriteRoutes,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      await _backend.signOut();
      _currentUser = null;
    } catch (e) {
      _errorMessage = _cleanError(e);
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  String _cleanError(Object e) {
    final text = e.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }
}
