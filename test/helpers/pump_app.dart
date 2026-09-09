import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:want_lab/core/theme.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/presentation/state/settings_view_model.dart';
import 'package:want_lab/presentation/state/wants_view_model.dart';

import 'fake_want_repository.dart';

/// pumpApp が組み立てたものを、テスト側から触るための束。
class TestHarness {
  const TestHarness({
    required this.repository,
    required this.wants,
    required this.settings,
  });

  final FakeWantRepository repository;
  final WantsViewModel wants;
  final SettingsViewModel settings;
}

/// 本番と同じ Provider・テーマ・ロケールの下に [home] を立てる。
///
/// [seed] を渡すと、読み込み前にリポジトリへアイテムを流し込む。
/// [settle] を false にすると読み込み中（スピナー表示）の状態を観察できる。
Future<TestHarness> pumpApp(
  WidgetTester tester, {
  required Widget home,
  List<WantItem> seed = const [],
  FakeWantRepository? repository,
  Map<String, Object> preferences = const {},
  bool settle = true,
}) async {
  SharedPreferences.setMockInitialValues(preferences);

  final repo = repository ?? FakeWantRepository();
  repo.seed(seed);

  final wants = WantsViewModel(repository: repo);
  final settings = SettingsViewModel();
  await settings.load();
  if (settle) await wants.load();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<WantsViewModel>.value(value: wants),
        ChangeNotifierProvider<SettingsViewModel>.value(value: settings),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        locale: const Locale('ja'),
        supportedLocales: const [Locale('ja'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: home,
      ),
    ),
  );

  // 読み込み中はスピナーが回り続けるので pumpAndSettle は使えない。
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }

  return TestHarness(repository: repo, wants: wants, settings: settings);
}

/// 既定の 800x600 だと横に並んだフィルタチップなどが画面外に出てタップできない。
/// テスト終了時に元へ戻す。
Future<void> useLargeSurface(
  WidgetTester tester, {
  Size size = const Size(1200, 1800),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

/// 「戻れる」状態で画面を開くための土台。
///
/// 詳細画面や編集画面を home に直接置くと pop 先が無くなるので、
/// この画面から push して本番と同じスタックを作る。
class PageOpener extends StatelessWidget {
  const PageOpener({super.key, required this.builder});

  final WidgetBuilder builder;

  static const String label = '開く';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: builder),
            ),
            child: const Text(label),
          ),
        ),
      ),
    );
  }
}

/// [PageOpener] から画面を開く。
Future<void> openPage(WidgetTester tester) async {
  await tester.tap(find.text(PageOpener.label));
  await tester.pumpAndSettle();
}
