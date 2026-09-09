import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/cooling_period.dart';
import 'package:want_lab/domain/models/want_category.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/domain/models/want_status.dart';
import 'package:want_lab/presentation/state/wants_view_model.dart';

import 'fake_want_repository.dart';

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
  }) {
    return vm.create(
      title: title,
      price: price,
      category: category,
      desireLevel: desireLevel,
    );
  }

  group('登録', () {
    test('登録すると WANT 状態で入り、欲望度の1点目が記録される', () async {
      final created = await addItem();

      final stored = vm.byId(created.id)!;
      expect(stored.status, WantStatus.want);
      expect(vm.items, hasLength(1));

      final history = await vm.historyOf(created.id);
      expect(history, hasLength(1));
      expect(history.single.desireLevel, 91);
    });

    test('空文字の URL やメモは null として保存する', () async {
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

    test('同じ値なら履歴は増えない', () async {
      final created = await addItem();

      await vm.updateDesireLevel(vm.byId(created.id)!, 91);

      expect(await vm.historyOf(created.id), hasLength(1));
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

    test('ステータスを変えても欲望度の履歴は増えない', () async {
      final created = await addItem();

      await vm.changeStatus(vm.byId(created.id)!, WantStatus.buy);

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
      expect(vm.countOf(WantStatus.want), 1);
    });

    test('並び替えが効く', () async {
      await addItem(title: '安い', price: 1000, desireLevel: 30);
      await addItem(title: '高い', price: 900000, desireLevel: 10);

      vm.setSort(WantSort.priceDesc);
      expect(vm.visibleItems(null).first.title, '高い');

      vm.setSort(WantSort.desireDesc);
      expect(vm.visibleItems(null).first.title, '安い');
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
  });

  group('削除', () {
    test('削除すると履歴も一緒に消える', () async {
      final created = await addItem();

      await vm.remove(created.id);

      expect(vm.items, isEmpty);
      expect(await vm.historyOf(created.id), isEmpty);
    });

    test('全削除で空になる', () async {
      await addItem(title: 'A');
      await addItem(title: 'B');

      await vm.wipe();

      expect(vm.items, isEmpty);
    });
  });
}
