import '../../domain/models/desire_history.dart';
import '../../domain/models/want_item.dart';

/// 「欲しいもの」の永続化の窓口。
///
/// Presentation / ViewModel はこのインターフェースだけを見る。
/// 実装が SQLite でも Firestore でも上位層は変わらない。
abstract class WantRepository {
  Future<List<WantItem>> fetchAll();

  Future<WantItem?> findById(String id);

  /// 新規登録。欲望度の初期値を履歴の1点目として同時に記録する。
  Future<void> create(WantItem item);

  /// 更新。欲望度が変化していれば履歴に1点追加する。
  Future<void> update(WantItem item);

  Future<void> delete(String id);

  /// 指定アイテムの欲望度履歴を古い順で返す。
  Future<List<DesireHistory>> fetchDesireHistory(String wantItemId);

  Future<void> deleteAll();
}
