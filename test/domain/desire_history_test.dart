import 'package:flutter_test/flutter_test.dart';
import 'package:want_lab/domain/models/desire_history.dart';

void main() {
  test('toMap と fromMap で往復しても値が変わらない', () {
    final original = DesireHistory(
      id: 'h-1',
      wantItemId: 'id-1',
      desireLevel: 73,
      recordedAt: DateTime(2026, 9, 12, 21, 5),
    );

    final restored = DesireHistory.fromMap(original.toMap());

    expect(restored.id, original.id);
    expect(restored.wantItemId, original.wantItemId);
    expect(restored.desireLevel, original.desireLevel);
    expect(restored.recordedAt, original.recordedAt);
  });

  test('列名は DB のスキーマと同じスネークケース', () {
    final map = DesireHistory(
      id: 'h-1',
      wantItemId: 'id-1',
      desireLevel: 50,
      recordedAt: DateTime(2026, 9),
    ).toMap();

    expect(
      map.keys,
      containsAll(<String>['id', 'want_item_id', 'desire_level', 'recorded_at']),
    );
  });

  test('日時はミリ秒として保存される', () {
    final at = DateTime(2026, 9, 12, 21, 5);
    final map = DesireHistory(
      id: 'h-1',
      wantItemId: 'id-1',
      desireLevel: 50,
      recordedAt: at,
    ).toMap();

    expect(map['recorded_at'], at.millisecondsSinceEpoch);
  });
}
