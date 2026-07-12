import 'package:flutter/material.dart';
import 'api_service.dart';
import '../database/hive_helper.dart';

class AuthService extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final HiveHelper _hiveHelper = HiveHelper();

  bool _isLoading = false;
  String? _errorMessage;
  String? _userName;
  String? _userEmail;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get userName => _userName;
  String? get userEmail => _userEmail;
  bool get isAuthenticated => _hiveHelper.isLoggedIn;

  AuthService() {
    _loadCachedUser();
  }

  void _loadCachedUser() {
    if (isAuthenticated) {
      _userName = _hiveHelper.getUserName();
      _userEmail = _hiveHelper.getUserEmail();
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<bool> register(String name, String email, String password) async {
    _setLoading(true);
    _setError(null);
    try {
      await _apiService.register(name, email, password);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      _setLoading(false);
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _setError(null);
    try {
      final response = await _apiService.login(email, password);
      final user = response['user'];
      _userName = user['name'] as String;
      _userEmail = user['email'] as String;
      
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString().replaceAll('Exception: ', ''));
      _setLoading(false);
      return false;
    }
  }

  Future<void> logout() async {
    _hiveHelper.clearUserSession();
    _userName = null;
    _userEmail = null;
    _setError(null);
    notifyListeners();
  }
}
