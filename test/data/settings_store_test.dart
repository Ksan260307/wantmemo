import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:want_lab/data/local/settings_store.dart';
import 'package:want_lab/domain/models/cooling_period.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SettingsStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = SettingsStore();
  });

  test('未設定なら7日が既定値', () async {
    expect(await store.loadDefaultCoolingHours(), CoolingPreset.sevenDays.hours);
  });

  test('保存した値を読み出せる', () async {
    await store.saveDefaultCoolingHours(CoolingPreset.thirtyDays.hours);

    expect(await store.loadDefaultCoolingHours(), 24 * 30);
  });

  test('新しいインスタンスでも読み出せる', () async {
    await store.saveDefaultCoolingHours(24);

    expect(await SettingsStore().loadDefaultCoolingHours(), 24);
  });

  test('上書き保存できる', () async {
    await store.saveDefaultCoolingHours(24);
    await store.saveDefaultCoolingHours(24 * 90);

    expect(await store.loadDefaultCoolingHours(), 24 * 90);
  });

  test('プリセットに無いカスタム日数も保存できる', () async {
    await store.saveDefaultCoolingHours(24 * 5);

    expect(await store.loadDefaultCoolingHours(), 24 * 5);
  });

  test('既存の設定値がある状態から読み出せる', () async {
    SharedPreferences.setMockInitialValues({'default_cooling_hours': 24 * 14});

    expect(await SettingsStore().loadDefaultCoolingHours(), 24 * 14);
  });
}
