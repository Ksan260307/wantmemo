import 'package:want_lab/data/repositories/want_repository.dart';
import 'package:want_lab/domain/models/desire_history.dart';
import 'package:want_lab/domain/models/want_item.dart';

/// テスト用のインメモリ実装。
/// 「欲望度が変わったときだけ履歴を1点足す」という
/// SQLite 実装と同じ約束をここでも守る。
class FakeWantRepository implements WantRepository {
  final Map<String, WantItem> items = {};
  final List<DesireHistory> history = [];
  int _sequence = 0;

  @override
  Future<List<WantItem>> fetchAll() async => items.values.toList();

  @override
  Future<WantItem?> findById(String id) async => items[id];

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
    final result = history.where((h) => h.wantItemId == wantItemId).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    return result;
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
