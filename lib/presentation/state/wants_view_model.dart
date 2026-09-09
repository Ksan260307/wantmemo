import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../data/repositories/want_repository.dart';
import '../../domain/models/desire_history.dart';
import '../../domain/models/want_category.dart';
import '../../domain/models/want_item.dart';
import '../../domain/models/want_status.dart';

enum WantSort {
  desireDesc('欲望度が高い順'),
  desireAsc('欲望度が低い順'),
  priceDesc('高い順'),
  priceAsc('安い順'),
  newest('登録が新しい順'),
  oldest('登録が古い順');

  const WantSort(this.label);

  final String label;
}

/// 一覧・詳細・編集が共有する状態。
///
/// ステータス遷移に伴う打刻（冷却開始日・購入日・断念日）はここに集約する。
/// Repository は永続化だけを担当し、いつ何を刻むかはこの層の責務。
class WantsViewModel extends ChangeNotifier {
  WantsViewModel({required WantRepository repository, Uuid? uuid})
      : _repository = repository,
        _uuid = uuid ?? const Uuid();

  final WantRepository _repository;
  final Uuid _uuid;

  List<WantItem> _items = const [];
  bool _isLoading = true;
  Object? _error;
  WantSort _sort = WantSort.desireDesc;

  List<WantItem> get items => _items;
  bool get isLoading => _isLoading;
  Object? get error => _error;
  WantSort get sort => _sort;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _items = await _repository.fetchAll();
      _error = null;
    } catch (e) {
      _error = e;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSort(WantSort sort) {
    if (_sort == sort) return;
    _sort = sort;
    notifyListeners();
  }

  /// ステータスで絞り込み、現在の並び順を適用した一覧。
  /// [status] が null なら全件。
  List<WantItem> visibleItems(WantStatus? status) {
    final filtered = status == null
        ? [..._items]
        : _items.where((i) => i.status == status).toList();
    filtered.sort(_comparator);
    return filtered;
  }

  int countOf(WantStatus status) =>
      _items.where((i) => i.status == status).length;

  /// 冷却が明けて判断待ちになっているもの。
  List<WantItem> coolingFinished([DateTime? now]) =>
      _items.where((i) => i.isCoolingFinished(now)).toList();

  WantItem? byId(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<List<DesireHistory>> historyOf(String id) =>
      _repository.fetchDesireHistory(id);

  Future<WantItem> create({
    required String title,
    required int price,
    required WantCategory category,
    required int desireLevel,
    String? url,
    String? memo,
    int? coolingHours,
    DateTime? plannedPurchaseDate,
  }) async {
    final now = DateTime.now();
    final item = WantItem(
      id: _uuid.v4(),
      title: title,
      price: price,
      category: category,
      desireLevel: desireLevel,
      status: WantStatus.want,
      createdAt: now,
      updatedAt: now,
      url: _blankToNull(url),
      memo: _blankToNull(memo),
      coolingHours: coolingHours,
      plannedPurchaseDate: plannedPurchaseDate,
    );
    await _repository.create(item);
    await load();
    return item;
  }

  /// 編集画面からの保存。ステータスはここでは動かさない。
  Future<void> edit(
    WantItem original, {
    required String title,
    required int price,
    required WantCategory category,
    required int desireLevel,
    String? url,
    String? memo,
    int? coolingHours,
    DateTime? plannedPurchaseDate,
  }) async {
    final updated = original.copyWith(
      title: title,
      price: price,
      category: category,
      desireLevel: desireLevel,
      updatedAt: DateTime.now(),
      url: () => _blankToNull(url),
      memo: () => _blankToNull(memo),
      coolingHours: () => coolingHours,
      plannedPurchaseDate: () => plannedPurchaseDate,
    );
    await _repository.update(updated);
    await load();
  }

  /// 欲望度だけを更新する。差分があれば履歴が1点増える。
  Future<void> updateDesireLevel(WantItem item, int level) async {
    if (item.desireLevel == level) return;
    final updated = item.copyWith(
      desireLevel: level.clamp(0, 100),
      updatedAt: DateTime.now(),
    );
    await _repository.update(updated);
    await load();
  }

  /// ステータス遷移。冷却へ入るときだけ [coolingHours] を受け取る。
  Future<void> changeStatus(
    WantItem item,
    WantStatus next, {
    int? coolingHours,
  }) async {
    if (item.status == next) return;
    final now = DateTime.now();

    var updated = item.copyWith(status: next, updatedAt: now);

    switch (next) {
      case WantStatus.cooling:
        updated = updated.copyWith(
          coolingHours: () => coolingHours ?? item.coolingHours ?? 24 * 7,
          coolingStartedAt: () => now,
          purchasedAt: () => null,
          abandonedAt: () => null,
        );
      case WantStatus.want:
        // 冷却を取りやめて元に戻す。期間の設定自体は次回のために残す。
        updated = updated.copyWith(
          coolingStartedAt: () => null,
          purchasedAt: () => null,
          abandonedAt: () => null,
        );
      case WantStatus.buy:
        updated = updated.copyWith(
          purchasedAt: () => null,
          abandonedAt: () => null,
        );
      case WantStatus.bought:
        updated = updated.copyWith(
          purchasedAt: () => now,
          abandonedAt: () => null,
        );
      case WantStatus.abandoned:
        updated = updated.copyWith(
          abandonedAt: () => now,
          purchasedAt: () => null,
        );
    }

    await _repository.update(updated);
    await load();
  }

  Future<void> remove(String id) async {
    await _repository.delete(id);
    await load();
  }

  /// 設定画面からの全削除。
  Future<void> wipe() async {
    await _repository.deleteAll();
    await load();
  }

  int Function(WantItem, WantItem) get _comparator => switch (_sort) {
        WantSort.desireDesc => (a, b) =>
            b.desireLevel.compareTo(a.desireLevel),
        WantSort.desireAsc => (a, b) => a.desireLevel.compareTo(b.desireLevel),
        WantSort.priceDesc => (a, b) => b.price.compareTo(a.price),
        WantSort.priceAsc => (a, b) => a.price.compareTo(b.price),
        WantSort.newest => (a, b) => b.createdAt.compareTo(a.createdAt),
        WantSort.oldest => (a, b) => a.createdAt.compareTo(b.createdAt),
      };

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
