import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:want_lab/data/local/app_database.dart';
import 'package:want_lab/data/repositories/sqflite_want_repository.dart';
import 'package:want_lab/domain/models/want_category.dart';
import 'package:want_lab/domain/models/want_status.dart';

import '../helpers/builders.dart';

/// 本物の SQLite（ffi のインメモリ）に対して Repository を動かす。
/// スキーマ・外部キー・トランザクションまで含めてここで担保する。
Future<void> main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  // Windows などネイティブの sqlite3 が無い環境では丸ごとスキップする。
  // （CI の Linux では必ず動く）
  String? skipReason;
  try {
    final probe = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await probe.close();
  } catch (error) {
    skipReason = 'sqlite3 のネイティブライブラリが見つかりません: $error';
  }

  group('SqfliteWantRepository', () {
    late AppDatabase database;
    late SqfliteWantRepository repository;

    setUp(() {
      database = AppDatabase(
        factory: databaseFactoryFfi,
        filePath: inMemoryDatabasePath,
      );
      repository = SqfliteWantRepository(database: database);
    });

    tearDown(() => database.close());

    group('スキーマ', () {
      test('必要なテーブルとインデックスができている', () async {
        final db = await database.database;

        final tables = await db.query(
          'sqlite_master',
          columns: ['name'],
          where: 'type = ?',
          whereArgs: ['table'],
        );
        final names = tables.map((row) => row['name']).toSet();
        expect(names, contains(AppDatabase.tableWantItems));
        expect(names, contains(AppDatabase.tableDesireHistory));

        final indexes = await db.query(
          'sqlite_master',
          columns: ['name'],
          where: 'type = ?',
          whereArgs: ['index'],
        );
        final indexNames = indexes.map((row) => row['name']).toSet();
        expect(indexNames, contains('idx_want_items_status'));
        expect(indexNames, contains('idx_desire_history_item'));
      });

      test('外部キー制約が有効になっている', () async {
        final db = await database.database;

        await expectLater(
          db.insert(AppDatabase.tableDesireHistory, {
            'id': 'orphan',
            'want_item_id': 'いないアイテム',
            'desire_level': 50,
            'recorded_at': DateTime(2026, 9).millisecondsSinceEpoch,
          }),
          throwsA(isA<DatabaseException>()),
        );
      });

      test('スキーマのバージョンが記録されている', () async {
        final db = await database.database;
        expect(await db.getVersion(), AppDatabase.version);
      });
    });

    group('create', () {
      test('登録すると読み出せて、欲望度の1点目が残る', () async {
        await repository.create(buildItem(desireLevel: 91));

        final items = await repository.fetchAll();
        expect(items, hasLength(1));
        expect(items.single.title, 'MacBook Air');

        final history = await repository.fetchDesireHistory('id-1');
        expect(history, hasLength(1));
        expect(history.single.desireLevel, 91);
        expect(history.single.recordedAt, DateTime(2026, 9, 1));
      });

      test('すべての項目が失われずに往復する', () async {
        final original = buildItem(
          id: 'full',
          title: 'Steam Deck',
          price: 59800,
          url: 'https://example.com/steamdeck',
          imageUrl: 'https://example.com/steamdeck.png',
          category: WantCategory.game,
          desireLevel: 86,
          status: WantStatus.cooling,
          memo: '本当に遊ぶ時間はあるのか',
          coolingHours: 24 * 30,
          coolingStartedAt: DateTime(2026, 9, 5, 12, 30),
          plannedPurchaseDate: DateTime(2026, 10),
          createdAt: DateTime(2026, 9, 1, 9),
          updatedAt: DateTime(2026, 9, 5, 12, 30),
          purchasedAt: DateTime(2026, 9, 20),
          abandonedAt: DateTime(2026, 9, 21),
        );

        await repository.create(original);
        final restored = (await repository.findById('full'))!;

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
        expect(restored.purchasedAt, original.purchasedAt);
        expect(restored.abandonedAt, original.abandonedAt);
      });

      test('任意項目が空でも登録できる', () async {
        await repository.create(buildItem(id: 'minimal'));

        final restored = (await repository.findById('minimal'))!;
        expect(restored.url, isNull);
        expect(restored.memo, isNull);
        expect(restored.coolingHours, isNull);
      });

      test('同じ id で登録し直すと置き換わる', () async {
        await repository.create(buildItem(title: '古い'));
        await repository.create(buildItem(title: '新しい'));

        final items = await repository.fetchAll();
        expect(items, hasLength(1));
        expect(items.single.title, '新しい');
      });
    });

    group('findById', () {
      test('無い id なら null', () async {
        expect(await repository.findById('いない'), isNull);
      });
    });

    group('update', () {
      test('欲望度が変われば履歴が1点増える', () async {
        final item = buildItem(desireLevel: 91);
        await repository.create(item);

        await repository.update(
          item.copyWith(desireLevel: 73, updatedAt: DateTime(2026, 9, 12)),
        );

        final history = await repository.fetchDesireHistory('id-1');
        expect(history.map((h) => h.desireLevel), [91, 73]);
        expect(history.last.recordedAt, DateTime(2026, 9, 12));
      });

      test('欲望度が同じなら履歴は増えない', () async {
        final item = buildItem(desireLevel: 91);
        await repository.create(item);

        await repository.update(
          item.copyWith(title: '名前だけ変更', updatedAt: DateTime(2026, 9, 12)),
        );

        expect(await repository.fetchDesireHistory('id-1'), hasLength(1));
        expect((await repository.findById('id-1'))!.title, '名前だけ変更');
      });

      test('履歴は記録順に返る', () async {
        final item = buildItem(desireLevel: 91);
        await repository.create(item);

        await repository.update(
          item.copyWith(desireLevel: 87, updatedAt: DateTime(2026, 9, 5)),
        );
        await repository.update(
          item.copyWith(desireLevel: 42, updatedAt: DateTime(2026, 9, 20)),
        );
        await repository.update(
          item.copyWith(desireLevel: 73, updatedAt: DateTime(2026, 9, 12)),
        );

        final history = await repository.fetchDesireHistory('id-1');
        expect(history.map((h) => h.desireLevel), [91, 87, 73, 42],
            reason: '記録時刻の昇順であること');
      });

      test('null を書き戻せる', () async {
        final item = buildItem(url: 'https://example.com', coolingHours: 24);
        await repository.create(item);

        await repository.update(
          item.copyWith(url: () => null, coolingHours: () => null),
        );

        final restored = (await repository.findById('id-1'))!;
        expect(restored.url, isNull);
        expect(restored.coolingHours, isNull);
      });
    });

    group('fetchAll', () {
      test('欲望度の高い順、同点なら新しい順に返る', () async {
        await repository.create(buildItem(
          id: 'a',
          title: '低い',
          desireLevel: 30,
          createdAt: DateTime(2026, 9, 1),
        ));
        await repository.create(buildItem(
          id: 'b',
          title: '高い',
          desireLevel: 90,
          createdAt: DateTime(2026, 9, 2),
        ));
        await repository.create(buildItem(
          id: 'c',
          title: '高くて新しい',
          desireLevel: 90,
          createdAt: DateTime(2026, 9, 3),
        ));

        final items = await repository.fetchAll();
        expect(items.map((i) => i.title), ['高くて新しい', '高い', '低い']);
      });

      test('空なら空リスト', () async {
        expect(await repository.fetchAll(), isEmpty);
      });
    });

    group('delete', () {
      test('アイテムを消すと履歴も一緒に消える', () async {
        final item = buildItem();
        await repository.create(item);
        await repository.update(item.copyWith(desireLevel: 50));
        expect(await repository.fetchDesireHistory('id-1'), hasLength(2));

        await repository.delete('id-1');

        expect(await repository.fetchAll(), isEmpty);
        expect(await repository.fetchDesireHistory('id-1'), isEmpty);
      });

      test('他のアイテムの履歴は残る', () async {
        await repository.create(buildItem(id: 'a'));
        await repository.create(buildItem(id: 'b'));

        await repository.delete('a');

        expect(await repository.fetchDesireHistory('b'), hasLength(1));
      });

      test('無い id を消しても壊れない', () async {
        await repository.create(buildItem());
        await repository.delete('いない');
        expect(await repository.fetchAll(), hasLength(1));
      });
    });

    group('deleteAll', () {
      test('アイテムも履歴も空になる', () async {
        await repository.create(buildItem(id: 'a'));
        await repository.create(buildItem(id: 'b'));

        await repository.deleteAll();

        expect(await repository.fetchAll(), isEmpty);
        expect(await repository.fetchDesireHistory('a'), isEmpty);
        expect(await repository.fetchDesireHistory('b'), isEmpty);
      });
    });

    group('履歴の id', () {
      test('同じアイテムでも履歴ごとに異なる id が振られる', () async {
        final item = buildItem();
        await repository.create(item);
        await repository.update(item.copyWith(desireLevel: 50));
        await repository.update(item.copyWith(desireLevel: 20));

        final history = await repository.fetchDesireHistory('id-1');
        expect(history.map((h) => h.id).toSet(), hasLength(3));
      });
    });
  }, skip: skipReason);
}
