/// 欲望度の変化を1点ずつ記録する。
///
/// 「欲しかったけど時間が経ったらどうでもよくなった」を可視化するための素材で、
/// これ自体がこのアプリの分析機能の一次データになる。
class DesireHistory {
  const DesireHistory({
    required this.id,
    required this.wantItemId,
    required this.desireLevel,
    required this.recordedAt,
  });

  final String id;
  final String wantItemId;
  final int desireLevel;
  final DateTime recordedAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'want_item_id': wantItemId,
        'desire_level': desireLevel,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
      };

  factory DesireHistory.fromMap(Map<String, Object?> map) => DesireHistory(
        id: map['id']! as String,
        wantItemId: map['want_item_id']! as String,
        desireLevel: map['desire_level']! as int,
        recordedAt:
            DateTime.fromMillisecondsSinceEpoch(map['recorded_at']! as int),
      );
}
