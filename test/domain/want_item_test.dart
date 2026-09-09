import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/cooling_period.dart';
import 'package:want_lab/domain/models/want_category.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/domain/models/want_status.dart';

import '../helpers/builders.dart';

void main() {
  group('冷却期間', () {
    final started = DateTime(2026, 9, 1);

    test('設定が無ければ冷却状態は存在しない', () {
      expect(buildItem().coolingStatus(), isNull);
    });

    test('開始時刻だけあって長さが無ければ冷却状態は存在しない', () {
      expect(buildItem(coolingStartedAt: started).coolingStatus(), isNull);
    });

    test('長さだけあって開始していなければ冷却状態は存在しない', () {
      expect(buildItem(coolingHours: 24).coolingStatus(), isNull);
    });

    test('長さが0以下なら冷却状態は存在しない', () {
      final item = buildItem(coolingHours: 0, coolingStartedAt: started);
      expect(item.coolingStatus(), isNull);
    });

    test('30日のうち13日経過なら あと17日 と出る', () {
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
      expect(status.startedAt, started);
      expect(status.endsAt, started.add(const Duration(days: 30)));
    });

    test('期間を過ぎたら残りは0で完了扱いになる', () {
      final item = buildItem(
        status: WantStatus.cooling,
        coolingHours: 24 * 7,
        coolingStartedAt: started,
      );
      final now = started.add(const Duration(days: 9));

      final status = item.coolingStatus(now)!;

      expect(status.remaining, Duration.zero);
      expect(status.isFinished, isTrue);
      expect(status.progress, 1.0);
      expect(status.remainingLabel, '冷却完了');
      expect(item.isCoolingFinished(now), isTrue);
    });

    test('開始直後は進捗0', () {
      final item = buildItem(
        status: WantStatus.cooling,
        coolingHours: 24 * 7,
        coolingStartedAt: started,
      );

      expect(item.coolingStatus(started)!.progress, 0.0);
    });

    test('24時間未満の残りは時間・分で表示する', () {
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
      expect(
        item.coolingStatus(started.add(const Duration(seconds: 86390)))!
            .remainingLabel,
        'まもなく完了',
      );
    });

    test('冷却中でないアイテムは、期間を過ぎていても判断待ちにはならない', () {
      final now = started.add(const Duration(days: 3));

      for (final status in WantStatus.values) {
        final item = buildItem(
          status: status,
          coolingHours: 24,
          coolingStartedAt: started,
        );
        expect(
          item.isCoolingFinished(now),
          status == WantStatus.cooling,
          reason: '$status のとき',
        );
      }
    });

    test('冷却設定が無ければ判断待ちにはならない', () {
      final item = buildItem(status: WantStatus.cooling);
      expect(item.isCoolingFinished(), isFalse);
    });
  });

  group('daysSinceCreated', () {
    test('登録からの経過日数を返す', () {
      final created = DateTime(2026, 9, 1);
      final item = buildItem(createdAt: created);

      expect(item.daysSinceCreated(created), 0);
      expect(item.daysSinceCreated(created.add(const Duration(days: 24))), 24);
      expect(
        item.daysSinceCreated(created.add(const Duration(hours: 23))),
        0,
        reason: '丸1日経つまでは0日',
      );
    });
  });

  group('節約額', () {
    test('諦めたものだけが節約額として立つ', () {
      for (final status in WantStatus.values) {
        final item = buildItem(price: 120000, status: status);
        expect(
          item.savedAmount,
          status == WantStatus.abandoned ? 120000 : 0,
          reason: '$status のとき',
        );
      }
    });
  });

  group('永続化', () {
    test('toMap と fromMap で往復しても値が変わらない', () {
      final original = buildItem(
        id: 'id-9',
        title: 'Steam Deck',
        price: 59800,
        url: 'https://example.com/steamdeck',
        imageUrl: 'https://example.com/steamdeck.png',
        category: WantCategory.game,
        desireLevel: 86,
        status: WantStatus.cooling,
        memo: '本当に遊ぶ時間はあるのか',
        coolingHours: CoolingPreset.thirtyDays.hours,
        coolingStartedAt: DateTime(2026, 9, 5, 12, 30),
        plannedPurchaseDate: DateTime(2026, 10),
        createdAt: DateTime(2026, 9, 1, 9),
        updatedAt: DateTime(2026, 9, 5, 12, 30),
      );

      final restored = WantItem.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.price, original.price);
      expect(restored.url, original.url);
      expect(restored.imageUrl, original.imageUrl);
      expect(restored.category, original.category);
      expect(restored.desireLevel, original.desireLevel);
      expect(restored.status, original.status);
      expect(restored.memo, original.memo);
      expect(restored.coolingHours, original.coolingHours);
      expect(restored.coolingStartedAt, original.coolingStartedAt);
      expect(restored.plannedPurchaseDate, original.plannedPurchaseDate);
      expect(restored.createdAt, original.createdAt);
      expect(restored.updatedAt, original.updatedAt);
      expect(restored.purchasedAt, isNull);
      expect(restored.abandonedAt, isNull);
    });

    test('購入日・断念日も往復する', () {
      final original = buildItem(
        status: WantStatus.bought,
        purchasedAt: DateTime(2026, 9, 20, 18),
        abandonedAt: DateTime(2026, 9, 21, 18),
      );

      final restored = WantItem.fromMap(original.toMap());

      expect(restored.purchasedAt, original.purchasedAt);
      expect(restored.abandonedAt, original.abandonedAt);
    });

    test('任意項目が空でも往復する', () {
      final restored = WantItem.fromMap(buildItem().toMap());

      expect(restored.url, isNull);
      expect(restored.memo, isNull);
      expect(restored.coolingHours, isNull);
      expect(restored.coolingStartedAt, isNull);
      expect(restored.plannedPurchaseDate, isNull);
    });

    test('未知のカテゴリ・ステータスは安全側の値に倒す', () {
      final map = buildItem().toMap()
        ..['category'] = 'spaceship'
        ..['status'] = 'unknown';

      final restored = WantItem.fromMap(map);

      expect(restored.category, WantCategory.other);
      expect(restored.status, WantStatus.want);
    });

    test('列名は DB のスキーマと同じスネークケース', () {
      expect(
        buildItem().toMap().keys,
        containsAll(<String>[
          'id',
          'title',
          'price',
          'url',
          'image_url',
          'category',
          'desire_level',
          'status',
          'memo',
          'cooling_hours',
          'cooling_started_at',
          'planned_purchase_date',
          'created_at',
          'updated_at',
          'purchased_at',
          'abandoned_at',
        ]),
      );
    });
  });

  group('copyWith', () {
    test('指定した項目だけが変わる', () {
      final item = buildItem();
      final changed = item.copyWith(title: '別のもの', price: 1);

      expect(changed.title, '別のもの');
      expect(changed.price, 1);
      expect(changed.id, item.id);
      expect(changed.desireLevel, item.desireLevel);
      expect(changed.createdAt, item.createdAt);
    });

    test('明示的に指定しない限り null 許容フィールドは維持される', () {
      final item = buildItem(
        url: 'https://example.com',
        memo: 'メモ',
        coolingHours: 24,
      );

      final changed = item.copyWith(title: '別のもの');

      expect(changed.url, 'https://example.com');
      expect(changed.memo, 'メモ');
      expect(changed.coolingHours, 24);
    });

    test('クロージャで null を返せば消せる', () {
      final item = buildItem(
        url: 'https://example.com',
        memo: 'メモ',
        coolingHours: 24,
        coolingStartedAt: DateTime(2026, 9, 1),
        plannedPurchaseDate: DateTime(2026, 10),
        purchasedAt: DateTime(2026, 9, 2),
        abandonedAt: DateTime(2026, 9, 3),
      );

      final cleared = item.copyWith(
        url: () => null,
        memo: () => null,
        coolingHours: () => null,
        coolingStartedAt: () => null,
        plannedPurchaseDate: () => null,
        purchasedAt: () => null,
        abandonedAt: () => null,
      );

      expect(cleared.url, isNull);
      expect(cleared.memo, isNull);
      expect(cleared.coolingHours, isNull);
      expect(cleared.coolingStartedAt, isNull);
      expect(cleared.plannedPurchaseDate, isNull);
      expect(cleared.purchasedAt, isNull);
      expect(cleared.abandonedAt, isNull);
    });

    test('createdAt は変えられない', () {
      final item = buildItem(createdAt: DateTime(2026, 9));
      expect(item.copyWith(title: 'x').createdAt, DateTime(2026, 9));
    });
  });
}
