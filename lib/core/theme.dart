import 'package:flutter/material.dart';

/// WANT LAB の見た目。
/// 「研究室」を思わせる暗色 + 欲望の熱を表すオレンジをアクセントに置く。
///
/// ThemeData には Flutter のバージョン間で型が変わった項目
/// （CardTheme / DialogTheme など）を積まず、カードの見た目は
/// [AppPanel] 側に持たせている。
class AppTheme {
  static const Color background = Color(0xFF0E1116);
  static const Color surface = Color(0xFF171C24);
  static const Color surfaceHigh = Color(0xFF1F2632);
  static const Color border = Color(0xFF262E3A);
  static const Color accent = Color(0xFFFF6B4A);
  static const Color cool = Color(0xFF4AC8FF);
  static const Color textPrimary = Color(0xFFF2F5FA);
  static const Color textSecondary = Color(0xFF9AA3B2);

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: cool,
        surface: surface,
        onSurface: textPrimary,
      ),
      scaffoldBackgroundColor: background,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
        labelStyle: const TextStyle(color: textSecondary),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        space: 1,
        thickness: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  /// 欲望度に応じた色。低いほど冷たく、高いほど熱い。
  static Color desireColor(int level) {
    if (level >= 80) return accent;
    if (level >= 60) return const Color(0xFFFFA24A);
    if (level >= 40) return const Color(0xFFFFC24A);
    if (level >= 20) return const Color(0xFF8FD3E8);
    return cool;
  }
}

/// アプリ内で共通して使う面。Card の代わり。
class AppPanel extends StatelessWidget {
  const AppPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
