import 'package:flutter/material.dart';

/// MVP では自由入力ではなく固定カテゴリ。分析時の集計軸を安定させるため。
enum WantCategory {
  gadget,
  game,
  book,
  fashion,
  hobby,
  furniture,
  food,
  other;

  static WantCategory fromKey(String key) => WantCategory.values.firstWhere(
        (c) => c.name == key,
        orElse: () => WantCategory.other,
      );

  String get key => name;

  String get label => switch (this) {
        WantCategory.gadget => 'ガジェット',
        WantCategory.game => 'ゲーム',
        WantCategory.book => '書籍',
        WantCategory.fashion => '服',
        WantCategory.hobby => '趣味',
        WantCategory.furniture => '家具',
        WantCategory.food => '食べもの',
        WantCategory.other => 'その他',
      };

  IconData get icon => switch (this) {
        WantCategory.gadget => Icons.memory_outlined,
        WantCategory.game => Icons.sports_esports_outlined,
        WantCategory.book => Icons.menu_book_outlined,
        WantCategory.fashion => Icons.checkroom_outlined,
        WantCategory.hobby => Icons.palette_outlined,
        WantCategory.furniture => Icons.chair_outlined,
        WantCategory.food => Icons.restaurant_outlined,
        WantCategory.other => Icons.category_outlined,
      };
}
