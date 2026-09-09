import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/cooling_period.dart';

/// Phase 1〜2 で必要な最小限の設定のみを保持する。
/// 月間予算・通貨などは Phase 3 でここに追加する。
class SettingsStore {
  static const _keyDefaultCoolingHours = 'default_cooling_hours';

  Future<int> loadDefaultCoolingHours() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyDefaultCoolingHours) ??
        CoolingPreset.sevenDays.hours;
  }

  Future<void> saveDefaultCoolingHours(int hours) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDefaultCoolingHours, hours);
  }
}
