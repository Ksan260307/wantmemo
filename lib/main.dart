import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'data/repositories/sqflite_want_repository.dart';
import 'presentation/state/settings_view_model.dart';
import 'presentation/state/wants_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 依存の組み立てはここだけ。以降の層は具体的な保存先を知らない。
  final repository = SqfliteWantRepository();
  final wants = WantsViewModel(repository: repository);
  final settings = SettingsViewModel();

  // 設定は登録フォームの初期値に効くので先に読む。
  await settings.load();
  // 一覧は読み込み中の状態を持っているので、待たずに描き始める。
  unawaited(wants.load());

  runApp(WantLabApp(wants: wants, settings: settings));
}
