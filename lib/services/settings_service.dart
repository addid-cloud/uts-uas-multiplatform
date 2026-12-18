import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan pengguna (key-value) memakai Shared Preferences.
class SettingsService {
  static const _kDark = 'dark_mode';
  static const _kNewest = 'sort_newest';
  static const _kAutoLocation = 'auto_attach_location';

  static Future<bool> isDark() async =>
      (await SharedPreferences.getInstance()).getBool(_kDark) ?? false;

  static Future<void> setDark(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_kDark, v);

  static Future<bool> isNewestFirst() async =>
      (await SharedPreferences.getInstance()).getBool(_kNewest) ?? true;

  static Future<void> setNewestFirst(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_kNewest, v);

  static Future<bool> isAutoAttachLocation() async =>
      (await SharedPreferences.getInstance()).getBool(_kAutoLocation) ?? false;

  static Future<void> setAutoAttachLocation(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_kAutoLocation, v);
}
