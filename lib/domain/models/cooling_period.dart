/// 冷却期間のプリセット。値は時間単位で保持する（24時間を表現するため）。
enum CoolingPreset {
  oneDay(24, '24時間'),
  threeDays(24 * 3, '3日'),
  sevenDays(24 * 7, '7日'),
  fourteenDays(24 * 14, '14日'),
  thirtyDays(24 * 30, '30日'),
  ninetyDays(24 * 90, '90日');

  const CoolingPreset(this.hours, this.label);

  final int hours;
  final String label;

  static CoolingPreset? fromHours(int hours) {
    for (final p in CoolingPreset.values) {
      if (p.hours == hours) return p;
    }
    return null;
  }
}

/// 冷却期間の残りを表す値オブジェクト。
class CoolingStatus {
  const CoolingStatus({
    required this.startedAt,
    required this.endsAt,
    required this.remaining,
    required this.progress,
  });

  final DateTime startedAt;
  final DateTime endsAt;

  /// 残り時間。終了済みなら [Duration.zero]。
  final Duration remaining;

  /// 0.0（開始直後）〜 1.0（終了）。
  final double progress;

  bool get isFinished => remaining == Duration.zero;

  /// 「あと 17日」「あと 5時間」「あと 12分」のような表示用文字列。
  String get remainingLabel {
    if (isFinished) return '冷却完了';
    final d = remaining.inDays;
    if (d >= 1) return 'あと $d日';
    final h = remaining.inHours;
    if (h >= 1) return 'あと $h時間';
    final m = remaining.inMinutes;
    if (m >= 1) return 'あと $m分';
    return 'まもなく完了';
  }
}
