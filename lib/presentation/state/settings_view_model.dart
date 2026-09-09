import 'package:flutter/foundation.dart';

import '../../data/local/settings_store.dart';
import '../../domain/models/cooling_period.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({SettingsStore? store})
      : _store = store ?? SettingsStore();

  final SettingsStore _store;

  int _defaultCoolingHours = CoolingPreset.sevenDays.hours;

  /// 新規登録時に初期選択される冷却期間。
  int get defaultCoolingHours => _defaultCoolingHours;

  Future<void> load() async {
    _defaultCoolingHours = await _store.loadDefaultCoolingHours();
    notifyListeners();
  }

  Future<void> setDefaultCoolingHours(int hours) async {
    _defaultCoolingHours = hours;
    notifyListeners();
    await _store.saveDefaultCoolingHours(hours);
  }
}
