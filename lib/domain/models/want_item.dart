import 'cooling_period.dart';
import 'want_category.dart';
import 'want_status.dart';

/// 「欲しいもの」1件。
///
/// 価格は円単位の整数で保持する（小数の丸め誤差を持ち込まないため）。
/// 日時は保存時に UTC ミリ秒、アプリ内ではローカル時刻として扱う。
class WantItem {
  const WantItem({
    required this.id,
    required this.title,
    required this.price,
    required this.category,
    required this.desireLevel,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.url,
    this.imageUrl,
    this.memo,
    this.coolingHours,
    this.coolingStartedAt,
    this.plannedPurchaseDate,
    this.purchasedAt,
    this.abandonedAt,
  });

  final String id;
  final String title;
  final int price;
  final String? url;
  final String? imageUrl;
  final WantCategory category;

  /// 0〜100。
  final int desireLevel;
  final WantStatus status;
  final String? memo;

  /// 冷却期間の長さ（時間）。未設定なら null。
  final int? coolingHours;

  /// 冷却を開始した時刻。COOLING に入った瞬間に打刻する。
  final DateTime? coolingStartedAt;

  final DateTime? plannedPurchaseDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? purchasedAt;
  final DateTime? abandonedAt;

  /// 登録からの経過日数。
  int daysSinceCreated([DateTime? now]) =>
      (now ?? DateTime.now()).difference(createdAt).inDays;

  /// 冷却期間の状態。冷却設定が無い場合は null。
  CoolingStatus? coolingStatus([DateTime? now]) {
    final startedAt = coolingStartedAt;
    final hours = coolingHours;
    if (startedAt == null || hours == null || hours <= 0) return null;

    final current = now ?? DateTime.now();
    final total = Duration(hours: hours);
    final endsAt = startedAt.add(total);
    final left = endsAt.difference(current);
    final remaining = left.isNegative ? Duration.zero : left;
    final elapsed = total - remaining;
    final progress =
        total.inSeconds == 0 ? 1.0 : elapsed.inSeconds / total.inSeconds;

    return CoolingStatus(
      startedAt: startedAt,
      endsAt: endsAt,
      remaining: remaining,
      progress: progress.clamp(0.0, 1.0),
    );
  }

  /// 冷却期間が明けた（＝判断してよい）状態か。
  bool isCoolingFinished([DateTime? now]) =>
      status == WantStatus.cooling && (coolingStatus(now)?.isFinished ?? false);

  /// 「買わなかった」ことで浮いた金額。諦めた商品のみ計上する。
  int get savedAmount => status == WantStatus.abandoned ? price : 0;

  WantItem copyWith({
    String? title,
    int? price,
    WantCategory? category,
    int? desireLevel,
    WantStatus? status,
    DateTime? updatedAt,
    String? Function()? url,
    String? Function()? imageUrl,
    String? Function()? memo,
    int? Function()? coolingHours,
    DateTime? Function()? coolingStartedAt,
    DateTime? Function()? plannedPurchaseDate,
    DateTime? Function()? purchasedAt,
    DateTime? Function()? abandonedAt,
  }) {
    return WantItem(
      id: id,
      title: title ?? this.title,
      price: price ?? this.price,
      category: category ?? this.category,
      desireLevel: desireLevel ?? this.desireLevel,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      url: url == null ? this.url : url(),
      imageUrl: imageUrl == null ? this.imageUrl : imageUrl(),
      memo: memo == null ? this.memo : memo(),
      coolingHours: coolingHours == null ? this.coolingHours : coolingHours(),
      coolingStartedAt:
          coolingStartedAt == null ? this.coolingStartedAt : coolingStartedAt(),
      plannedPurchaseDate: plannedPurchaseDate == null
          ? this.plannedPurchaseDate
          : plannedPurchaseDate(),
      purchasedAt: purchasedAt == null ? this.purchasedAt : purchasedAt(),
      abandonedAt: abandonedAt == null ? this.abandonedAt : abandonedAt(),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'price': price,
        'url': url,
        'image_url': imageUrl,
        'category': category.key,
        'desire_level': desireLevel,
        'status': status.key,
        'memo': memo,
        'cooling_hours': coolingHours,
        'cooling_started_at': _ms(coolingStartedAt),
        'planned_purchase_date': _ms(plannedPurchaseDate),
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'purchased_at': _ms(purchasedAt),
        'abandoned_at': _ms(abandonedAt),
      };

  factory WantItem.fromMap(Map<String, Object?> map) => WantItem(
        id: map['id']! as String,
        title: map['title']! as String,
        price: map['price']! as int,
        url: map['url'] as String?,
        imageUrl: map['image_url'] as String?,
        category: WantCategory.fromKey(map['category'] as String? ?? 'other'),
        desireLevel: map['desire_level']! as int,
        status: WantStatus.fromKey(map['status'] as String? ?? 'want'),
        memo: map['memo'] as String?,
        coolingHours: map['cooling_hours'] as int?,
        coolingStartedAt: _date(map['cooling_started_at']),
        plannedPurchaseDate: _date(map['planned_purchase_date']),
        createdAt: _date(map['created_at'])!,
        updatedAt: _date(map['updated_at'])!,
        purchasedAt: _date(map['purchased_at']),
        abandonedAt: _date(map['abandoned_at']),
      );

  static int? _ms(DateTime? value) => value?.millisecondsSinceEpoch;

  static DateTime? _date(Object? value) => value == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(value as int);
}
