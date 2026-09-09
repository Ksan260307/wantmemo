import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/desire_history.dart';
import '../../domain/models/want_item.dart';
import '../local/app_database.dart';
import 'want_repository.dart';

class SqfliteWantRepository implements WantRepository {
  SqfliteWantRepository({AppDatabase? database, Uuid? uuid})
      : _database = database ?? AppDatabase.instance,
        _uuid = uuid ?? const Uuid();

  final AppDatabase _database;
  final Uuid _uuid;

  Future<Database> get _db => _database.database;

  @override
  Future<List<WantItem>> fetchAll() async {
    final db = await _db;
    final rows = await db.query(
      AppDatabase.tableWantItems,
      orderBy: 'desire_level DESC, created_at DESC',
    );
    return rows.map(WantItem.fromMap).toList();
  }

  @override
  Future<WantItem?> findById(String id) async {
    final db = await _db;
    final rows = await db.query(
      AppDatabase.tableWantItems,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return WantItem.fromMap(rows.first);
  }

  @override
  Future<void> create(WantItem item) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        AppDatabase.tableWantItems,
        item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _insertHistory(txn, item.id, item.desireLevel, item.createdAt);
    });
  }

  @override
  Future<void> update(WantItem item) async {
    final db = await _db;
    await db.transaction((txn) async {
      final before = await txn.query(
        AppDatabase.tableWantItems,
        columns: ['desire_level'],
        where: 'id = ?',
        whereArgs: [item.id],
        limit: 1,
      );

      await txn.update(
        AppDatabase.tableWantItems,
        item.toMap(),
        where: 'id = ?',
        whereArgs: [item.id],
      );

      final previousLevel =
          before.isEmpty ? null : before.first['desire_level'] as int?;
      if (previousLevel != item.desireLevel) {
        await _insertHistory(txn, item.id, item.desireLevel, item.updatedAt);
      }
    });
  }

  @override
  Future<void> delete(String id) async {
    final db = await _db;
    // desire_history は ON DELETE CASCADE で一緒に消える。
    await db.delete(
      AppDatabase.tableWantItems,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<DesireHistory>> fetchDesireHistory(String wantItemId) async {
    final db = await _db;
    final rows = await db.query(
      AppDatabase.tableDesireHistory,
      where: 'want_item_id = ?',
      whereArgs: [wantItemId],
      orderBy: 'recorded_at ASC',
    );
    return rows.map(DesireHistory.fromMap).toList();
  }

  @override
  Future<void> deleteAll() async {
    final db = await _db;
    await db.delete(AppDatabase.tableWantItems);
  }

  Future<void> _insertHistory(
    DatabaseExecutor txn,
    String wantItemId,
    int level,
    DateTime recordedAt,
  ) {
    final history = DesireHistory(
      id: _uuid.v4(),
      wantItemId: wantItemId,
      desireLevel: level,
      recordedAt: recordedAt,
    );
    return txn.insert(AppDatabase.tableDesireHistory, history.toMap());
  }
}
