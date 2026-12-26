import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the app is dark or light. Kept on the phone.
class AppearanceService extends ValueNotifier<ThemeMode> {
  AppearanceService._() : super(ThemeMode.dark);

  static final instance = AppearanceService._();

  static const _key = 'appearance';

  /// Dark comes first and is the default, as in the design.
  static const labels = {
    ThemeMode.dark: 'Dark',
    ThemeMode.light: 'Light',
    ThemeMode.system: 'Same as phone',
  };

  Future<void> restore() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      value = ThemeMode.values.asNameMap()[saved] ?? ThemeMode.dark;
    } catch (e) {
      debugPrint('Reading the appearance failed: $e');
    }
  }

  Future<void> choose(ThemeMode mode) async {
    value = mode;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, mode.name);
    } catch (e) {
      debugPrint('Saving the appearance failed: $e');
    }
  }
}
