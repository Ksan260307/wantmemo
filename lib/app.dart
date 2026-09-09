import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'presentation/shell/app_shell.dart';
import 'presentation/state/settings_view_model.dart';
import 'presentation/state/wants_view_model.dart';

class WantLabApp extends StatelessWidget {
  const WantLabApp({
    super.key,
    required this.wants,
    required this.settings,
  });

  final WantsViewModel wants;
  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<WantsViewModel>.value(value: wants),
        ChangeNotifierProvider<SettingsViewModel>.value(value: settings),
      ],
      child: MaterialApp(
        title: 'WANT LAB',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        locale: const Locale('ja'),
        supportedLocales: const [Locale('ja'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const AppShell(),
      ),
    );
  }
}
