import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/want_status.dart';

void main() {
  group('fromKey', () {
    test('保存した key から元に戻せる', () {
      for (final status in WantStatus.values) {
        expect(WantStatus.fromKey(status.key), status);
      }
    });

    test('未知の値は WANT に倒す', () {
      expect(WantStatus.fromKey('unknown'), WantStatus.want);
      expect(WantStatus.fromKey(''), WantStatus.want);
    });
  });

  group('表示', () {
    test('すべてのステータスにラベルと絵文字がある', () {
      for (final status in WantStatus.values) {
        expect(status.label, isNotEmpty, reason: '$status のラベル');
        expect(status.emoji, isNotEmpty, reason: '$status の絵文字');
      }
    });

    test('ラベルは重複しない', () {
      final labels = WantStatus.values.map((s) => s.label).toSet();
      expect(labels, hasLength(WantStatus.values.length));
    });

    test('設計書どおりのラベル', () {
      expect(WantStatus.want.label, '欲しい');
      expect(WantStatus.cooling.label, '冷却中');
      expect(WantStatus.buy.label, '購入予定');
      expect(WantStatus.bought.label, '購入済み');
      expect(WantStatus.abandoned.label, '諦めた');
    });
  });

  group('nextCandidates', () {
    test('自分自身へは遷移できない', () {
      for (final status in WantStatus.values) {
        expect(status.nextCandidates, isNot(contains(status)),
            reason: '$status から $status へ');
      }
    });

    test('候補は重複しない', () {
      for (final status in WantStatus.values) {
        final candidates = status.nextCandidates;
        expect(candidates.toSet(), hasLength(candidates.length));
      }
    });

    test('どのステータスからも行き止まりにならない', () {
      for (final status in WantStatus.values) {
        expect(status.nextCandidates, isNotEmpty, reason: '$status の次の手');
      }
    });

    test('設計書の主導線をたどれる', () {
      // WANT -> COOLING -> BUY -> BOUGHT
      expect(WantStatus.want.nextCandidates, contains(WantStatus.cooling));
      expect(WantStatus.cooling.nextCandidates, contains(WantStatus.buy));
      expect(WantStatus.buy.nextCandidates, contains(WantStatus.bought));
      // WANT -> ABANDONED
      expect(WantStatus.want.nextCandidates, contains(WantStatus.abandoned));
    });

    test('終端からは欲しいに戻せる', () {
      expect(WantStatus.bought.nextCandidates, contains(WantStatus.want));
      expect(WantStatus.abandoned.nextCandidates, contains(WantStatus.want));
    });

    test('購入済みから直接諦めることはできない', () {
      expect(
        WantStatus.bought.nextCandidates,
        isNot(contains(WantStatus.abandoned)),
        reason: '買ったものを「買わなかった」ことにはできない',
      );
    });

    test('冷却は WANT からしか始まらない', () {
      final canCool = WantStatus.values
          .where((s) => s.nextCandidates.contains(WantStatus.cooling));
      expect(canCool, [WantStatus.want]);
    });
  });
}
