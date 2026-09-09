import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:want_lab/app.dart';
import 'package:want_lab/core/theme.dart';
import 'package:want_lab/presentation/shell/app_shell.dart';
import 'package:want_lab/presentation/state/settings_view_model.dart';
import 'package:want_lab/presentation/state/wants_view_model.dart';

import 'helpers/builders.dart';
import 'helpers/fake_want_repository.dart';

Future<WantLabApp> buildApp() async {
  SharedPreferences.setMockInitialValues({});
  final repository = FakeWantRepository();
  final wants = WantsViewModel(repository: repository);
  final settings = SettingsViewModel();
  await settings.load();
  await wants.load();
  return WantLabApp(wants: wants, settings: settings);
}

void main() {
  testWidgets('アプリの入り口はシェル', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('暗色テーマが適用される', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.brightness, Brightness.dark);
    expect(app.theme!.scaffoldBackgroundColor, AppTheme.background);
    expect(app.debugShowCheckedModeBanner, isFalse);
  });

  testWidgets('日本語ロケールで、日付ダイアログなどが日本語になる', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.locale, const Locale('ja'));
    expect(app.supportedLocales, contains(const Locale('ja')));
    expect(
      app.localizationsDelegates,
      contains(GlobalMaterialLocalizations.delegate),
    );
  });

  testWidgets('登録済みのデータが一覧に出る', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    SharedPreferences.setMockInitialValues({});
    final repository = FakeWantRepository()
      ..seed([buildItem(title: 'MacBook Air')]);
    final wants = WantsViewModel(repository: repository);
    final settings = SettingsViewModel();
    await settings.load();
    await wants.load();

    await tester.pumpWidget(WantLabApp(wants: wants, settings: settings));
    await tester.pumpAndSettle();

    expect(find.text('MacBook Air'), findsOneWidget);
  });
}
