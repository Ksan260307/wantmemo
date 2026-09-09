import 'package:flutter/material.dart';

/// 欲しいものが辿るライフサイクル。
///
///   WANT -> COOLING -> BUY -> BOUGHT
///   WANT -> ABANDONED
///
/// 設計思想上、ABANDONED は「失敗」ではなく「節約できた」成功体験として扱う。
enum WantStatus {
  want,
  cooling,
  buy,
  bought,
  abandoned;

  static WantStatus fromKey(String key) => WantStatus.values.firstWhere(
        (s) => s.name == key,
        orElse: () => WantStatus.want,
      );

  String get key => name;

  String get label => switch (this) {
        WantStatus.want => '欲しい',
        WantStatus.cooling => '冷却中',
        WantStatus.buy => '購入予定',
        WantStatus.bought => '購入済み',
        WantStatus.abandoned => '諦めた',
      };

  String get emoji => switch (this) {
        WantStatus.want => '🔥',
        WantStatus.cooling => '❄',
        WantStatus.buy => '🛒',
        WantStatus.bought => '🎁',
        WantStatus.abandoned => '💰',
      };

  Color get color => switch (this) {
        WantStatus.want => const Color(0xFFFF6B4A),
        WantStatus.cooling => const Color(0xFF4AC8FF),
        WantStatus.buy => const Color(0xFFFFC24A),
        WantStatus.bought => const Color(0xFF7CE38B),
        WantStatus.abandoned => const Color(0xFF9AA3B2),
      };

  /// この状態から手動で遷移できる先。
  List<WantStatus> get nextCandidates => switch (this) {
        WantStatus.want => const [
            WantStatus.cooling,
            WantStatus.buy,
            WantStatus.abandoned,
          ],
        WantStatus.cooling => const [
            WantStatus.buy,
            WantStatus.want,
            WantStatus.abandoned,
          ],
        WantStatus.buy => const [
            WantStatus.bought,
            WantStatus.want,
            WantStatus.abandoned,
          ],
        WantStatus.bought => const [WantStatus.want],
        WantStatus.abandoned => const [WantStatus.want],
      };
}
