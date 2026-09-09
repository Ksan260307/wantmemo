import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:want_lab/data/local/settings_store.dart';
import 'package:want_lab/domain/models/cooling_period.dart';
import 'package:want_lab/presentation/state/settings_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('読み込む前でも7日という既定値を返す', () {
    expect(
      SettingsViewModel().defaultCoolingHours,
      CoolingPreset.sevenDays.hours,
    );
  });

  test('保存済みの値を読み込める', () async {
    SharedPreferences.setMockInitialValues({'default_cooling_hours': 24 * 30});

    final vm = SettingsViewModel();
    await vm.load();

    expect(vm.defaultCoolingHours, 24 * 30);
  });

  test('変更するとすぐ反映され、通知される', () async {
    final vm = SettingsViewModel();
    await vm.load();
    var notifications = 0;
    vm.addListener(() => notifications++);

    await vm.setDefaultCoolingHours(24);

    expect(vm.defaultCoolingHours, 24);
    expect(notifications, 1);
  });

  test('変更した値は永続化される', () async {
    final vm = SettingsViewModel();
    await vm.load();

    await vm.setDefaultCoolingHours(CoolingPreset.ninetyDays.hours);

    expect(await SettingsStore().loadDefaultCoolingHours(), 24 * 90);
  });

  test('作り直しても値が残っている', () async {
    final vm = SettingsViewModel();
    await vm.setDefaultCoolingHours(24 * 3);

    final restored = SettingsViewModel();
    await restored.load();

    expect(restored.defaultCoolingHours, 24 * 3);
  });

  test('注入したストアを使う', () async {
    final store = SettingsStore();
    await store.saveDefaultCoolingHours(24 * 14);

    final vm = SettingsViewModel(store: store);
    await vm.load();

    expect(vm.defaultCoolingHours, 24 * 14);
  });
}
