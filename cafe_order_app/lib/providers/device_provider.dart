import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeviceProvider with ChangeNotifier {
  String _role = ''; // 'order', 'kitchen', 'admin'
  String _tableCode = '';
  bool _isConfigured = false;

  String get role => _role;
  String get tableCode => _tableCode;
  bool get isConfigured => _isConfigured;

  Future<void> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    _role = prefs.getString('role') ?? '';
    _tableCode = prefs.getString('tableCode') ?? '';
    _isConfigured = _role.isNotEmpty;
    notifyListeners();
  }

  Future<void> setConfig(String role, String tableCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('role', role);
    await prefs.setString('tableCode', tableCode);
    _role = role;
    _tableCode = tableCode;
    _isConfigured = true;
    notifyListeners();
  }

    /// Đổi bàn phục vụ, giữ nguyên vai trò.
  Future<void> setTable(String tableCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tableCode', tableCode);
    _tableCode = tableCode;
    notifyListeners();
  }

  bool checkExitPassword(String password) => password == '123456';

  /// Xoá vai trò đã lưu -> app quay về màn hình chọn vai trò.
  Future<void> resetConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('role');
    await prefs.remove('tableCode');
    _role = '';
    _tableCode = '';
    _isConfigured = false;
    notifyListeners();
  }
}
