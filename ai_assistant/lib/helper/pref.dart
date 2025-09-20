import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:hive_flutter/adapters.dart';

class Pref {
  static late Box _box;

  static Future<void> initialize() async {

    await Hive.initFlutter();
    _box = await Hive.openBox('myData');
  }

  static bool get showOnboarding =>
      _box.get('showOnboarding', defaultValue: true);
  static set showOnboarding(bool v) => _box.put('showOnboarding', v);
  //for storing theme data
  static bool get isDarkMode => _box.get('isDarkMode') ?? false;
  static set isDarkMode(bool v) => _box.put('isDarkMode', v);

  static ThemeMode get defaultTheme {
    final data = _box.get('isDarkMode');
    log('data: $data');
    if (data == null) return ThemeMode.system;
    if (data == true) return ThemeMode.dark;
    return ThemeMode.light;
  }

  // Cached user info
  static String get userName => _box.get('userName', defaultValue: '');
  static set userName(String v) => _box.put('userName', v);
  static String get userEmail => _box.get('userEmail', defaultValue: '');
  static set userEmail(String v) => _box.put('userEmail', v);
  static String get avatarId => _box.get('avatarId', defaultValue: '');
  static set avatarId(String v) => _box.put('avatarId', v);

  // Demo: Lưu mật khẩu cho từng email
  static void setPasswordForEmail(String email, String password) {
    _box.put('password_$email', password);
  }
  
  static String? getPasswordForEmail(String email) {
    return _box.get('password_$email');
  }

  static void clearUser() {
    _box.delete('userName');
    _box.delete('userEmail');
    _box.delete('avatarId');
  }

  /// Xóa tất cả mật khẩu demo đã lưu
  static void clearAllPasswords() {
    final keys = _box.keys.where((key) => key.toString().startsWith('password_')).toList();
    for (final key in keys) {
      _box.delete(key);
    }
  }
}