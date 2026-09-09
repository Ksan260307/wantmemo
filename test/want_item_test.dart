import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/cooling_period.dart';
import 'package:want_lab/domain/models/want_category.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/domain/models/want_status.dart';

WantItem buildItem({
  int price = 120000,
  WantStatus status = WantStatus.want,
  int? coolingHours,
  DateTime? coolingStartedAt,
  DateTime? createdAt,
}) {
  final now = createdAt ?? DateTime(2026, 9, 1);
  return WantItem(
    id: 'id-1',
    title: 'MacBook Air',
    price: price,
    category: WantCategory.gadget,
    desireLevel: 91,
    status: status,
    createdAt: now,
    updatedAt: now,
    coolingHours: coolingHours,
    coolingStartedAt: coolingStartedAt,
  );
}

void main() {
  group('冷却期間', () {
    test('設定が無ければ冷却状態は存在しない', () {
      expect(buildItem().coolingStatus(), isNull);
    });

    test('30日のうち13日経過なら あと17日 と出る', () {
      final started = DateTime(2026, 9, 1);
      final item = buildItem(
        status: WantStatus.cooling,
        coolingHours: 24 * 30,
        coolingStartedAt: started,
      );

      final status = item.coolingStatus(started.add(const Duration(days: 13)))!;

      expect(status.remaining.inDays, 17);
      expect(status.remainingLabel, 'あと17日');
      expect(status.isFinished, isFalse);
      expect(status.progress, closeTo(13 / 30, 0.001));
    });

    test('期間を過ぎたら残りは0で完了扱いになる', () {
      final started = DateTime(2026, 9, 1);
      final item = buildItem(
        status: WantStatus.cooling,
        coolingHours: 24 * 7,
        coolingStartedAt: started,
      );

      final status = item.coolingStatus(started.add(const Duration(days: 9)))!;

      expect(status.remaining, Duration.zero);
      expect(status.isFinished, isTrue);
      expect(status.progress, 1.0);
      expect(item.isCoolingFinished(started.add(const Duration(days: 9))),
          isTrue);
    });

    test('24時間未満の残りは時間・分で表示する', () {
      final started = DateTime(2026, 9, 1);
      final item = buildItem(
        status: WantStatus.cooling,
        coolingHours: 24,
        coolingStartedAt: started,
      );

      expect(
        item.coolingStatus(started.add(const Duration(hours: 20)))!
            .remainingLabel,
        'あと4時間',
      );
      expect(
        item.coolingStatus(started.add(const Duration(minutes: 1430)))!
            .remainingLabel,
        'あと10分',
      );
    });

    test('冷却中でないアイテムは、期間を過ぎていても判断待ちにはならない', () {
      final started = DateTime(2026, 9, 1);
      final item = buildItem(
        status: WantStatus.buy,
        coolingHours: 24,
        coolingStartedAt: started,
      );

      expect(item.isCoolingFinished(started.add(const Duration(days: 3))),
          isFalse);
    });
  });

  group('節約額', () {
    test('諦めたものだけが節約額として立つ', () {
      expect(buildItem(status: WantStatus.abandoned).savedAmount, 120000);
      expect(buildItem(status: WantStatus.bought).savedAmount, 0);
      expect(buildItem(status: WantStatus.want).savedAmount, 0);
    });
  });

  group('永続化', () {
    test('toMap と fromMap で往復しても値が変わらない', () {
      final original = WantItem(
        id: 'id-9',
        title: 'Steam Deck',
        price: 59800,
        url: 'https://example.com/steamdeck',
        category: WantCategory.game,
        desireLevel: 86,
        status: WantStatus.cooling,
        memo: '本当に遊ぶ時間はあるのか',
        coolingHours: CoolingPreset.thirtyDays.hours,
        coolingStartedAt: DateTime(2026, 9, 5, 12, 30),
        plannedPurchaseDate: DateTime(2026, 10, 1),
        createdAt: DateTime(2026, 9, 1, 9),
        updatedAt: DateTime(2026, 9, 5, 12, 30),
      );

      final restored = WantItem.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.price, original.price);
      expect(restored.url, original.url);
      expect(restored.category, original.category);
      expect(restored.desireLevel, original.desireLevel);
      expect(restored.status, original.status);
      expect(restored.memo, original.memo);
      expect(restored.coolingHours, original.coolingHours);
      expect(restored.coolingStartedAt, original.coolingStartedAt);
      expect(restored.plannedPurchaseDate, original.plannedPurchaseDate);
      expect(restored.createdAt, original.createdAt);
      expect(restored.purchasedAt, isNull);
    });

    test('未知のカテゴリ・ステータスは安全側の値に倒す', () {
      final map = buildItem().toMap()
        ..['category'] = 'spaceship'
        ..['status'] = 'unknown';

      final restored = WantItem.fromMap(map);

      expect(restored.category, WantCategory.other);
      expect(restored.status, WantStatus.want);
    });
  });

  group('copyWith', () {
    test('明示的に指定しない限り null 許容フィールドは維持される', () {
      final item = buildItem(coolingHours: 24);
      expect(item.copyWith(title: '別のもの').coolingHours, 24);
    });

    test('クロージャで null を返せば消せる', () {
      final item = buildItem(coolingHours: 24);
      expect(item.copyWith(coolingHours: () => null).coolingHours, isNull);
    });
  });
}
