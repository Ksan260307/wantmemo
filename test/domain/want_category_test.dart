import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/want_category.dart';

void main() {
  test('保存した key から元に戻せる', () {
    for (final category in WantCategory.values) {
      expect(WantCategory.fromKey(category.key), category);
    }
  });

  test('未知の値は その他 に倒す', () {
    expect(WantCategory.fromKey('spaceship'), WantCategory.other);
    expect(WantCategory.fromKey(''), WantCategory.other);
  });

  test('すべてのカテゴリにラベルとアイコンがある', () {
    for (final category in WantCategory.values) {
      expect(category.label, isNotEmpty, reason: '$category のラベル');
      expect(category.icon, isNotNull, reason: '$category のアイコン');
    }
  });

  test('ラベルとアイコンは重複しない', () {
    expect(
      WantCategory.values.map((c) => c.label).toSet(),
      hasLength(WantCategory.values.length),
    );
    expect(
      WantCategory.values.map((c) => c.icon).toSet(),
      hasLength(WantCategory.values.length),
    );
  });

  test('設計書に出てくるカテゴリが揃っている', () {
    final labels = WantCategory.values.map((c) => c.label);
    expect(labels, containsAll(<String>['ガジェット', 'ゲーム', '書籍', '服', 'その他']));
  });
}
