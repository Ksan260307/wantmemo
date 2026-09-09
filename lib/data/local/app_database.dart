import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// ローカル SQLite への接続を1つだけ持つ。
///
/// MVP はローカル完結。将来 Firestore に載せ替えるときは
/// Repository の実装だけを差し替えれば済むよう、DB の知識をここに閉じ込める。
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String tableWantItems = 'want_items';
  static const String tableDesireHistory = 'desire_history';
  static const int _version = 1;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'want_lab.db'),
      version: _version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableWantItems (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        price INTEGER NOT NULL,
        url TEXT,
        image_url TEXT,
        category TEXT NOT NULL,
        desire_level INTEGER NOT NULL,
        status TEXT NOT NULL,
        memo TEXT,
        cooling_hours INTEGER,
        cooling_started_at INTEGER,
        planned_purchase_date INTEGER,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        purchased_at INTEGER,
        abandoned_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableDesireHistory (
        id TEXT PRIMARY KEY,
        want_item_id TEXT NOT NULL,
        desire_level INTEGER NOT NULL,
        recorded_at INTEGER NOT NULL,
        FOREIGN KEY (want_item_id) REFERENCES $tableWantItems (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_want_items_status ON $tableWantItems (status)',
    );
    await db.execute(
      'CREATE INDEX idx_desire_history_item '
      'ON $tableDesireHistory (want_item_id, recorded_at)',
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
