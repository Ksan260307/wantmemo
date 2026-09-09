import 'package:want_lab/data/repositories/want_repository.dart';
import 'package:want_lab/domain/models/desire_history.dart';
import 'package:want_lab/domain/models/want_item.dart';

/// テスト用のインメモリ実装。
///
/// 「欲望度が変わったときだけ履歴を1点足す」「アイテムを消したら履歴も消える」
/// という SQLite 実装と同じ約束をここでも守る。
/// この約束自体は [SqfliteWantRepository] のテストで別途検証している。
class FakeWantRepository implements WantRepository {
  final Map<String, WantItem> items = {};
  final List<DesireHistory> history = [];

  /// 読み込み失敗の再現用。true のあいだ [fetchAll] が投げる。
  bool failOnFetch = false;

  /// 呼び出し回数。無駄な再読み込みをしていないかの確認に使う。
  int fetchCount = 0;

  int _sequence = 0;

  @override
  Future<List<WantItem>> fetchAll() async {
    fetchCount++;
    if (failOnFetch) throw StateError('読み込みに失敗しました');
    return items.values.toList();
  }

  @override
  Future<WantItem?> findById(String id) async => items[id];

  /// テストの前提を流し込む。登録と同じく履歴の1点目も作る。
  void seed(Iterable<WantItem> seedItems) {
    for (final item in seedItems) {
      items[item.id] = item;
      _appendHistory(item.id, item.desireLevel, item.createdAt);
    }
  }

  @override
  Future<void> create(WantItem item) async {
    items[item.id] = item;
    _appendHistory(item.id, item.desireLevel, item.createdAt);
  }

  @override
  Future<void> update(WantItem item) async {
    final previous = items[item.id];
    items[item.id] = item;
    if (previous?.desireLevel != item.desireLevel) {
      _appendHistory(item.id, item.desireLevel, item.updatedAt);
    }
  }

  @override
  Future<void> delete(String id) async {
    items.remove(id);
    history.removeWhere((h) => h.wantItemId == id);
  }

  @override
  Future<List<DesireHistory>> fetchDesireHistory(String wantItemId) async {
    return history.where((h) => h.wantItemId == wantItemId).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  }

  @override
  Future<void> deleteAll() async {
    items.clear();
    history.clear();
  }

  void _appendHistory(String itemId, int level, DateTime recordedAt) {
    history.add(
      DesireHistory(
        id: 'h${_sequence++}',
        wantItemId: itemId,
        desireLevel: level,
        recordedAt: recordedAt,
      ),
    );
  }
}
