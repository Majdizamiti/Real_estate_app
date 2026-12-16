import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final DatabaseService _dbService = DatabaseService();

  UserModel? _user;
  UserRole _selectedRegisterRole = UserRole.client;
  UserRole _selectedLoginRole = UserRole.client;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get user => _user;
  UserRole get selectedRegisterRole => _selectedRegisterRole;
  UserRole get selectedLoginRole => _selectedLoginRole;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  void setSelectedRegisterRole(UserRole role) {
    _selectedRegisterRole = role;
    notifyListeners();
  }

  void setSelectedLoginRole(UserRole role) {
    _selectedLoginRole = role;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.signInWithEmail(
        email: email,
        password: password,
        selectedRole: role,
      );
      if (_user != null) {
        NotificationService().startListeningToNotifications(_user!.uid);
        NotificationService().saveTokenForUser(_user!.uid);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.signUpWithEmail(
        email: email,
        password: password,
        username: username,
        role: role,
      );
      if (_user != null) {
        NotificationService().startListeningToNotifications(_user!.uid);
        NotificationService().saveTokenForUser(_user!.uid);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithGoogle({required UserRole role}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      UserModel? res = await _authService.signInWithGoogle(role: role);
      if (res != null) {
        _user = res;
        NotificationService().startListeningToNotifications(_user!.uid);
        NotificationService().saveTokenForUser(_user!.uid);
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> savePreferences({
    required double minBudget,
    required double maxBudget,
    required String preferredLocation,
  }) async {
    if (_user == null) return;
    _user = _user!.copyWith(
      minBudget: minBudget,
      maxBudget: maxBudget,
      preferredLocation: preferredLocation,
    );
    await _dbService.updateUserPreferences(
      uid: _user!.uid,
      minBudget: minBudget,
      maxBudget: maxBudget,
      preferredLocation: preferredLocation,
    );
    notifyListeners();
  }

  bool _dataSaverEnabled = false;
  bool _reduceImageQuality = true;
  bool _pushNotifications = true;
  bool _emailNotifications = false;
  bool _activityAlerts = true;

  bool get dataSaverEnabled => _dataSaverEnabled;
  bool get reduceImageQuality => _reduceImageQuality;
  bool get pushNotifications => _pushNotifications;
  bool get emailNotifications => _emailNotifications;
  bool get activityAlerts => _activityAlerts;

  void setDataSaverEnabled(bool value) {
    _dataSaverEnabled = value;
    notifyListeners();
  }

  void setReduceImageQuality(bool value) {
    _reduceImageQuality = value;
    notifyListeners();
  }

  void setPushNotifications(bool value) {
    _pushNotifications = value;
    notifyListeners();
  }

  void setEmailNotifications(bool value) {
    _emailNotifications = value;
    notifyListeners();
  }

  void setActivityAlerts(bool value) {
    _activityAlerts = value;
    notifyListeners();
  }

  Future<bool> updateUsername(String newUsername) async {
    final trimmed = newUsername.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Username cannot be empty.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_user != null) {
        _user = _user!.copyWith(username: trimmed);
        await _authService.updateDisplayName(trimmed);
        await _dbService.updateUsername(uid: _user!.uid, username: trimmed);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.sendPasswordResetEmail(email);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    NotificationService().stopListeningToNotifications();
    await _authService.signOut();
    _user = null;
    notifyListeners();
  }

  Future<void> signOut() => logout();
}
