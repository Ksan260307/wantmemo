import 'package:want_lab/domain/models/desire_history.dart';
import 'package:want_lab/domain/models/want_category.dart';
import 'package:want_lab/domain/models/want_item.dart';
import 'package:want_lab/domain/models/want_status.dart';

/// テストの意図に関係ない項目を毎回書かなくて済むようにするための組み立て役。
WantItem buildItem({
  String id = 'id-1',
  String title = 'MacBook Air',
  int price = 168000,
  String? url,
  String? imageUrl,
  WantCategory category = WantCategory.gadget,
  int desireLevel = 91,
  WantStatus status = WantStatus.want,
  String? memo,
  int? coolingHours,
  DateTime? coolingStartedAt,
  DateTime? plannedPurchaseDate,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? purchasedAt,
  DateTime? abandonedAt,
}) {
  final created = createdAt ?? DateTime(2026, 9, 1);
  return WantItem(
    id: id,
    title: title,
    price: price,
    url: url,
    imageUrl: imageUrl,
    category: category,
    desireLevel: desireLevel,
    status: status,
    memo: memo,
    coolingHours: coolingHours,
    coolingStartedAt: coolingStartedAt,
    plannedPurchaseDate: plannedPurchaseDate,
    createdAt: created,
    updatedAt: updatedAt ?? created,
    purchasedAt: purchasedAt,
    abandonedAt: abandonedAt,
  );
}

/// 冷却中のアイテム。[elapsed] だけ経過した状態を「いま」を基準に作る。
WantItem buildCoolingItem({
  String id = 'cooling-1',
  String title = '冷却中のもの',
  int price = 120000,
  required Duration total,
  required Duration elapsed,
}) {
  return buildItem(
    id: id,
    title: title,
    price: price,
    status: WantStatus.cooling,
    coolingHours: total.inHours,
    coolingStartedAt: DateTime.now().subtract(elapsed),
  );
}

DesireHistory buildHistory({
  String id = 'h-1',
  String wantItemId = 'id-1',
  required int desireLevel,
  required DateTime recordedAt,
}) {
  return DesireHistory(
    id: id,
    wantItemId: wantItemId,
    desireLevel: desireLevel,
    recordedAt: recordedAt,
  );
}
