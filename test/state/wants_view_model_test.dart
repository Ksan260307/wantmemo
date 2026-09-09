import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/cooling_period.dart';
import 'package:want_lab/domain/models/want_category.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/domain/models/want_status.dart';
import 'package:want_lab/presentation/state/wants_view_model.dart';

import '../helpers/fake_want_repository.dart';

void main() {
  late FakeWantRepository repository;
  late WantsViewModel vm;

  setUp(() async {
    repository = FakeWantRepository();
    vm = WantsViewModel(repository: repository);
    await vm.load();
  });

  Future<WantItem> addItem({
    String title = 'MacBook Air',
    int price = 168000,
    int desireLevel = 91,
    WantCategory category = WantCategory.gadget,
    int? coolingHours,
  }) {
    return vm.create(
      title: title,
      price: price,
      category: category,
      desireLevel: desireLevel,
      coolingHours: coolingHours,
    );
  }

  group('読み込み', () {
    test('初期状態は読み込み中', () {
      final fresh = WantsViewModel(repository: FakeWantRepository());
      expect(fresh.isLoading, isTrue);
      expect(fresh.items, isEmpty);
    });

    test('読み込みが終われば isLoading が下りる', () async {
      expect(vm.isLoading, isFalse);
      expect(vm.error, isNull);
    });

    test('失敗したらエラーを保持し、読み込み中のままにはしない', () async {
      repository.failOnFetch = true;

      await vm.load();

      expect(vm.isLoading, isFalse);
      expect(vm.error, isA<StateError>());
    });

    test('再試行して成功すればエラーは消える', () async {
      repository.failOnFetch = true;
      await vm.load();

      repository.failOnFetch = false;
      await vm.load();

      expect(vm.error, isNull);
    });

    test('読み込みのたびに通知される', () async {
      var notifications = 0;
      vm.addListener(() => notifications++);

      await vm.load();

      expect(notifications, greaterThanOrEqualTo(2),
          reason: '開始と完了の2回は通知されること');
    });
  });

  group('登録', () {
    test('登録すると WANT 状態で入り、欲望度の1点目が記録される', () async {
      final created = await addItem();

      final stored = vm.byId(created.id)!;
      expect(stored.status, WantStatus.want);
      expect(stored.title, 'MacBook Air');
      expect(stored.price, 168000);
      expect(vm.items, hasLength(1));

      final history = await vm.historyOf(created.id);
      expect(history, hasLength(1));
      expect(history.single.desireLevel, 91);
    });

    test('登録時に冷却は始まっていない', () async {
      final created = await addItem(coolingHours: 24 * 7);

      final stored = vm.byId(created.id)!;
      expect(stored.coolingHours, 24 * 7, reason: '長さの設定だけは持つ');
      expect(stored.coolingStartedAt, isNull);
      expect(stored.coolingStatus(), isNull);
    });

    test('空文字や空白だけの URL・メモは null として保存する', () async {
      final created = await vm.create(
        title: 'ヘッドホン',
        price: 39800,
        category: WantCategory.gadget,
        desireLevel: 72,
        url: '   ',
        memo: '',
      );

      final stored = vm.byId(created.id)!;
      expect(stored.url, isNull);
      expect(stored.memo, isNull);
    });

    test('URL とメモは前後の空白を落として保存する', () async {
      final created = await vm.create(
        title: 'ヘッドホン',
        price: 39800,
        category: WantCategory.gadget,
        desireLevel: 72,
        url: '  https://example.com  ',
        memo: '  欲しい  ',
      );

      final stored = vm.byId(created.id)!;
      expect(stored.url, 'https://example.com');
      expect(stored.memo, '欲しい');
    });

    test('登録ごとに異なる id が振られる', () async {
      final a = await addItem(title: 'A');
      final b = await addItem(title: 'B');

      expect(a.id, isNot(b.id));
      expect(vm.items, hasLength(2));
    });
  });

  group('編集', () {
    test('内容を書き換えられる', () async {
      final created = await addItem();

      await vm.edit(
        vm.byId(created.id)!,
        title: '変更後',
        price: 1000,
        category: WantCategory.book,
        desireLevel: 91,
        url: 'https://example.com',
        memo: 'メモ',
        coolingHours: 24,
        plannedPurchaseDate: DateTime(2026, 10),
      );

      final stored = vm.byId(created.id)!;
      expect(stored.title, '変更後');
      expect(stored.price, 1000);
      expect(stored.category, WantCategory.book);
      expect(stored.url, 'https://example.com');
      expect(stored.memo, 'メモ');
      expect(stored.coolingHours, 24);
      expect(stored.plannedPurchaseDate, DateTime(2026, 10));
    });

    test('編集ではステータスも登録日も動かない', () async {
      final created = await addItem();
      await vm.changeStatus(vm.byId(created.id)!, WantStatus.buy);
      final before = vm.byId(created.id)!;

      await vm.edit(
        before,
        title: '変更後',
        price: 1000,
        category: WantCategory.book,
        desireLevel: before.desireLevel,
      );

      final stored = vm.byId(created.id)!;
      expect(stored.status, WantStatus.buy);
      expect(stored.createdAt, before.createdAt);
    });

    test('編集で欲望度を変えれば履歴が増える', () async {
      final created = await addItem(desireLevel: 91);

      await vm.edit(
        vm.byId(created.id)!,
        title: 'MacBook Air',
        price: 168000,
        category: WantCategory.gadget,
        desireLevel: 40,
      );

      expect(await vm.historyOf(created.id), hasLength(2));
    });

    test('編集で任意項目を消せる', () async {
      final created = await vm.create(
        title: 'A',
        price: 1,
        category: WantCategory.other,
        desireLevel: 10,
        url: 'https://example.com',
        memo: 'メモ',
        coolingHours: 24,
      );

      await vm.edit(
        vm.byId(created.id)!,
        title: 'A',
        price: 1,
        category: WantCategory.other,
        desireLevel: 10,
      );

      final stored = vm.byId(created.id)!;
      expect(stored.url, isNull);
      expect(stored.memo, isNull);
      expect(stored.coolingHours, isNull);
    });
  });

  group('欲望度', () {
    test('変えるたびに履歴が積まれる', () async {
      final created = await addItem();

      await vm.updateDesireLevel(vm.byId(created.id)!, 73);
      await vm.updateDesireLevel(vm.byId(created.id)!, 42);

      expect(vm.byId(created.id)!.desireLevel, 42);
      final history = await vm.historyOf(created.id);
      expect(history.map((h) => h.desireLevel), [91, 73, 42]);
    });

    test('同じ値なら履歴は増えず、保存もしない', () async {
      final created = await addItem();
      final fetchesBefore = repository.fetchCount;

      await vm.updateDesireLevel(vm.byId(created.id)!, 91);

      expect(await vm.historyOf(created.id), hasLength(1));
      expect(repository.fetchCount, fetchesBefore, reason: '再読み込みも走らないこと');
    });

    test('範囲外の値は0〜100に丸める', () async {
      final created = await addItem();

      await vm.updateDesireLevel(vm.byId(created.id)!, 150);
      expect(vm.byId(created.id)!.desireLevel, 100);

      await vm.updateDesireLevel(vm.byId(created.id)!, -20);
      expect(vm.byId(created.id)!.desireLevel, 0);
    });

    test('履歴の記録時刻は更新日時と一致する', () async {
      final created = await addItem();

      await vm.updateDesireLevel(vm.byId(created.id)!, 10);

      final history = await vm.historyOf(created.id);
      expect(history.last.recordedAt, vm.byId(created.id)!.updatedAt);
    });
  });

  group('ステータス遷移', () {
    test('冷却を始めると開始時刻と長さが刻まれる', () async {
      final created = await addItem();

      await vm.changeStatus(
        vm.byId(created.id)!,
        WantStatus.cooling,
        coolingHours: CoolingPreset.thirtyDays.hours,
      );

      final stored = vm.byId(created.id)!;
      expect(stored.status, WantStatus.cooling);
      expect(stored.coolingHours, 24 * 30);
      expect(stored.coolingStartedAt, isNotNull);
      expect(stored.coolingStatus()!.isFinished, isFalse);
    });

    test('長さを渡さなければ登録時の設定を使う', () async {
      final created = await addItem(coolingHours: 24 * 14);

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.cooling);

      expect(vm.byId(created.id)!.coolingHours, 24 * 14);
    });

    test('設定も指定も無ければ7日で冷却する', () async {
      final created = await addItem();

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.cooling);

      expect(vm.byId(created.id)!.coolingHours, 24 * 7);
    });

    test('欲しいに戻すと冷却の開始は取り消され、期間の設定だけ残る', () async {
      final created = await addItem();
      await vm.changeStatus(
        vm.byId(created.id)!,
        WantStatus.cooling,
        coolingHours: CoolingPreset.sevenDays.hours,
      );

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.want);

      final stored = vm.byId(created.id)!;
      expect(stored.status, WantStatus.want);
      expect(stored.coolingStartedAt, isNull);
      expect(stored.coolingHours, 24 * 7, reason: '次に冷却するときの既定値として残す');
    });

    test('購入すると購入日が入る', () async {
      final created = await addItem();

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.bought);

      final stored = vm.byId(created.id)!;
      expect(stored.purchasedAt, isNotNull);
      expect(stored.abandonedAt, isNull);
    });

    test('購入済みから欲しいに戻すと購入日は消える', () async {
      final created = await addItem();
      await vm.changeStatus(vm.byId(created.id)!, WantStatus.bought);

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.want);

      expect(vm.byId(created.id)!.purchasedAt, isNull);
    });

    test('諦めると断念日が入り、節約額が立つ', () async {
      final created = await addItem(price: 84800);

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.abandoned);

      final stored = vm.byId(created.id)!;
      expect(stored.abandonedAt, isNotNull);
      expect(stored.savedAmount, 84800);
    });

    test('諦めたものを欲しいに戻すと断念日は消える', () async {
      final created = await addItem();
      await vm.changeStatus(vm.byId(created.id)!, WantStatus.abandoned);

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.want);

      final stored = vm.byId(created.id)!;
      expect(stored.abandonedAt, isNull);
      expect(stored.savedAmount, 0);
    });

    test('購入予定に進めても購入日は入らない', () async {
      final created = await addItem();

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.buy);

      expect(vm.byId(created.id)!.purchasedAt, isNull);
    });

    test('冷却中から購入予定に進んでも冷却の記録は残る', () async {
      final created = await addItem();
      await vm.changeStatus(vm.byId(created.id)!, WantStatus.cooling,
          coolingHours: 24);

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.buy);

      final stored = vm.byId(created.id)!;
      expect(stored.status, WantStatus.buy);
      expect(stored.coolingStartedAt, isNotNull, reason: 'いつ待ち始めたかは分析に使う');
    });

    test('同じステータスへの遷移は何もしない', () async {
      final created = await addItem();
      final before = vm.byId(created.id)!;

      await vm.changeStatus(before, WantStatus.want);

      expect(vm.byId(created.id)!.updatedAt, before.updatedAt);
    });

    test('ステータスを変えても欲望度の履歴は増えない', () async {
      final created = await addItem();

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.buy);
      await vm.changeStatus(vm.byId(created.id)!, WantStatus.bought);

      expect(await vm.historyOf(created.id), hasLength(1));
    });
  });

  group('一覧', () {
    test('ステータスで絞り込める', () async {
      final a = await addItem(title: 'A');
      await addItem(title: 'B');
      await vm.changeStatus(vm.byId(a.id)!, WantStatus.bought);

      expect(vm.visibleItems(null), hasLength(2));
      expect(vm.visibleItems(WantStatus.bought).single.title, 'A');
      expect(vm.visibleItems(WantStatus.want).single.title, 'B');
      expect(vm.visibleItems(WantStatus.cooling), isEmpty);
    });

    test('件数を数えられる', () async {
      final a = await addItem(title: 'A');
      await addItem(title: 'B');
      await vm.changeStatus(vm.byId(a.id)!, WantStatus.abandoned);

      expect(vm.countOf(WantStatus.want), 1);
      expect(vm.countOf(WantStatus.abandoned), 1);
      expect(vm.countOf(WantStatus.bought), 0);
    });

    test('既定は欲望度の高い順', () async {
      await addItem(title: '低い', desireLevel: 10);
      await addItem(title: '高い', desireLevel: 90);

      expect(vm.sort, WantSort.desireDesc);
      expect(vm.visibleItems(null).first.title, '高い');
    });

    test('並び替えの全パターンが効く', () async {
      await addItem(title: '安くて欲しい', price: 1000, desireLevel: 90);
      await addItem(title: '高くて興味薄', price: 900000, desireLevel: 10);

      vm.setSort(WantSort.priceDesc);
      expect(vm.visibleItems(null).first.title, '高くて興味薄');

      vm.setSort(WantSort.priceAsc);
      expect(vm.visibleItems(null).first.title, '安くて欲しい');

      vm.setSort(WantSort.desireDesc);
      expect(vm.visibleItems(null).first.title, '安くて欲しい');

      vm.setSort(WantSort.desireAsc);
      expect(vm.visibleItems(null).first.title, '高くて興味薄');

      vm.setSort(WantSort.newest);
      expect(vm.visibleItems(null).first.title, '高くて興味薄');

      vm.setSort(WantSort.oldest);
      expect(vm.visibleItems(null).first.title, '安くて欲しい');
    });

    test('並び替えを変えると通知される', () async {
      var notifications = 0;
      vm.addListener(() => notifications++);

      vm.setSort(WantSort.priceAsc);
      expect(notifications, 1);

      vm.setSort(WantSort.priceAsc);
      expect(notifications, 1, reason: '同じ並び順なら通知しない');
    });

    test('並び替えても元のリストは壊れない', () async {
      await addItem(title: 'A', desireLevel: 10);
      await addItem(title: 'B', desireLevel: 90);

      vm.setSort(WantSort.desireAsc);
      final sorted = vm.visibleItems(null);
      sorted.removeAt(0);

      expect(vm.items, hasLength(2), reason: '返したリストを触られても影響しないこと');
    });

    test('冷却が明けたものだけを拾える', () async {
      final a = await addItem(title: '明けた');
      final b = await addItem(title: '冷却中');
      await vm.changeStatus(vm.byId(a.id)!, WantStatus.cooling,
          coolingHours: 24);
      await vm.changeStatus(vm.byId(b.id)!, WantStatus.cooling,
          coolingHours: 24 * 30);

      final finished = vm.coolingFinished(
        DateTime.now().add(const Duration(days: 2)),
      );

      expect(finished.map((i) => i.title), ['明けた']);
    });

    test('冷却していないものは明けたことにならない', () async {
      await addItem();

      expect(
        vm.coolingFinished(DateTime.now().add(const Duration(days: 365))),
        isEmpty,
      );
    });
  });

  group('byId', () {
    test('無い id なら null', () {
      expect(vm.byId('いない'), isNull);
    });
  });

  group('削除', () {
    test('削除すると履歴も一緒に消える', () async {
      final created = await addItem();

      await vm.remove(created.id);

      expect(vm.items, isEmpty);
      expect(await vm.historyOf(created.id), isEmpty);
    });

    test('他のアイテムは残る', () async {
      final a = await addItem(title: 'A');
      await addItem(title: 'B');

      await vm.remove(a.id);

      expect(vm.items.single.title, 'B');
    });

    test('全削除で空になる', () async {
      await addItem(title: 'A');
      await addItem(title: 'B');

      await vm.wipe();

      expect(vm.items, isEmpty);
      expect(repository.history, isEmpty);
    });
  });
}
