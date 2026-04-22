import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService extends ChangeNotifier {
  String? _token;
  String? _role;
  String? _username;
  String? _tenantName;
  int? _userId;
  int? _tenantId;
  bool _isLoggedIn = false;

  String? get token => _token;
  String? get role => _role;
  String? get username => _username;
  String? get tenantName => _tenantName;
  int? get userId => _userId;
  int? get tenantId => _tenantId;
  bool get isLoggedIn => _isLoggedIn;

  AuthService() {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    _role = prefs.getString('role');
    _username = prefs.getString('username');
    _userId = prefs.getInt('user_id');
    _tenantName = prefs.getString('tenant_name');
    _tenantId = prefs.getInt('tenant_id');
    _isLoggedIn = _token != null;
    notifyListeners();
  }

  Future<void> login(String token, String role, String username, int userId, {String? tenantName, int? tenantId}) async {
    _token = token;
    _role = role;
    _username = username;
    _userId = userId;
    _tenantName = tenantName;
    _tenantId = tenantId;
    _isLoggedIn = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('role', role);
    await prefs.setString('username', username);
    await prefs.setInt('user_id', userId);
    if (tenantName != null) await prefs.setString('tenant_name', tenantName);
    if (tenantId != null) await prefs.setInt('tenant_id', tenantId);
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _role = null;
    _username = null;
    _tenantName = null;
    _tenantId = null;
    _userId = null;
    _isLoggedIn = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('role');
    await prefs.remove('username');
    await prefs.remove('user_id');
    await prefs.remove('tenant_name');
    await prefs.remove('tenant_id');
    notifyListeners();
  }
}
