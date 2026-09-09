import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/cooling_period.dart';

CoolingStatus status({
  required Duration remaining,
  double progress = 0.5,
}) {
  final started = DateTime(2026, 9);
  return CoolingStatus(
    startedAt: started,
    endsAt: started.add(const Duration(days: 30)),
    remaining: remaining,
    progress: progress,
  );
}

void main() {
  group('CoolingPreset', () {
    test('設計書のプリセットが揃っている', () {
      expect(
        CoolingPreset.values.map((p) => p.label),
        ['24時間', '3日', '7日', '14日', '30日', '90日'],
      );
    });

    test('時間数はすべて24時間単位で表現されている', () {
      expect(CoolingPreset.oneDay.hours, 24);
      expect(CoolingPreset.threeDays.hours, 24 * 3);
      expect(CoolingPreset.sevenDays.hours, 24 * 7);
      expect(CoolingPreset.fourteenDays.hours, 24 * 14);
      expect(CoolingPreset.thirtyDays.hours, 24 * 30);
      expect(CoolingPreset.ninetyDays.hours, 24 * 90);
    });

    test('fromHours は一致するプリセットを返す', () {
      expect(CoolingPreset.fromHours(24 * 7), CoolingPreset.sevenDays);
      expect(CoolingPreset.fromHours(24), CoolingPreset.oneDay);
    });

    test('fromHours はプリセットに無い長さなら null を返す', () {
      expect(CoolingPreset.fromHours(24 * 5), isNull,
          reason: 'カスタム日数だと判定できること');
      expect(CoolingPreset.fromHours(0), isNull);
      expect(CoolingPreset.fromHours(-1), isNull);
    });
  });

  group('CoolingStatus', () {
    test('残り0なら完了', () {
      final s = status(remaining: Duration.zero);
      expect(s.isFinished, isTrue);
      expect(s.remainingLabel, '冷却完了');
    });

    test('1日以上あれば日で表す', () {
      expect(status(remaining: const Duration(days: 17)).remainingLabel,
          'あと17日');
      expect(
        status(remaining: const Duration(hours: 25)).remainingLabel,
        'あと1日',
      );
    });

    test('1日未満は時間で表す', () {
      expect(
        status(remaining: const Duration(hours: 23, minutes: 59))
            .remainingLabel,
        'あと23時間',
      );
      expect(status(remaining: const Duration(hours: 1)).remainingLabel,
          'あと1時間');
    });

    test('1時間未満は分で表す', () {
      expect(status(remaining: const Duration(minutes: 59)).remainingLabel,
          'あと59分');
      expect(status(remaining: const Duration(minutes: 1)).remainingLabel,
          'あと1分');
    });

    test('1分未満はまもなく完了', () {
      expect(status(remaining: const Duration(seconds: 59)).remainingLabel,
          'まもなく完了');
      expect(status(remaining: const Duration(seconds: 1)).remainingLabel,
          'まもなく完了');
    });
  });
}
