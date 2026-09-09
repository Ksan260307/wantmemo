import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/core/format.dart';

void main() {
  group('formatYen', () {
    test('3桁ごとに区切って円記号を付ける', () {
      expect(formatYen(168000), '¥168,000');
      expect(formatYen(1000), '¥1,000');
      expect(formatYen(999), '¥999');
      expect(formatYen(0), '¥0');
    });

    test('7桁以上でも崩れない', () {
      expect(formatYen(1234567), '¥1,234,567');
    });

    test('負の値は符号が付く', () {
      expect(formatYen(-500), '¥-500');
    });
  });

  group('日付', () {
    final moment = DateTime(2026, 9, 5, 7, 3);

    test('formatDate は yyyy/MM/dd', () {
      expect(formatDate(moment), '2026/09/05');
    });

    test('formatShortDate は MM/dd', () {
      expect(formatShortDate(moment), '09/05');
    });

    test('formatDateTime は分まで、24時間表記', () {
      expect(formatDateTime(moment), '2026/09/05 07:03');
      expect(formatDateTime(DateTime(2026, 12, 31, 23, 59)),
          '2026/12/31 23:59');
    });
  });

  group('formatCoolingHours', () {
    test('24の倍数は日で表す', () {
      expect(formatCoolingHours(24), '1日');
      expect(formatCoolingHours(24 * 7), '7日');
      expect(formatCoolingHours(24 * 90), '90日');
    });

    test('割り切れないものは時間で表す', () {
      expect(formatCoolingHours(1), '1時間');
      expect(formatCoolingHours(36), '36時間');
    });

    test('0時間は0日として扱う', () {
      expect(formatCoolingHours(0), '0日');
    });
  });
}
