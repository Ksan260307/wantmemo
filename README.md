# WANT LAB

> 欲しいを、研究する。
> 買う前も、買った後も。あなたの物欲を記録する。

物欲を「記録し、眺め、待ち、判断する」ためのアプリ。Flutter 製。

このリポジトリは設計書の **Phase 1〜2（コア体験）** までを実装したものです。

---

## いま動くもの

| | 機能 |
|---|---|
| Phase 1 | 欲しいものの登録 / 一覧 / 詳細 / 編集 / 削除 |
| Phase 2 | 欲望度（0〜100）、欲望度の変化履歴とグラフ、冷却期間、購入済み・断念の管理 |

- **ステータス**: `WANT → COOLING → BUY → BOUGHT` / `WANT → ABANDONED`
- **欲望度**: 詳細画面のスライダーを動かすたびに履歴が1点積まれ、折れ線で推移が見える
- **冷却期間**: 24時間 / 3・7・14・30・90日 / カスタム。残り日数と進捗を表示し、明けたものは一覧の先頭で知らせる
- **諦める**: 断念時に節約額を提示し、「買わなかった」を成功として扱う
- **絞り込み・並び替え**: ステータス別タブ、欲望度 / 価格 / 登録日での並び替え

未実装（設計書の Phase 3 以降）: 月間予算、ダッシュボード、ランキング、通知、物欲占い、実績、購入後レビュー、物欲分析、Gemini による AI 購入相談、Firebase 同期。

---

## セットアップ

Flutter 3.24 以降が必要です。プラットフォーム（android/ios など）のディレクトリはこのリポジトリに含めていないので、最初に一度だけ生成してください。

```bash
flutter create --platforms=android,ios --project-name want_lab .
```

`flutter create` は既存の `lib/` や `pubspec.yaml` を上書きすることがあります。上書きされた場合は戻してください。

```bash
git checkout -- lib pubspec.yaml README.md
```

あとは通常どおり。

```bash
flutter pub get
flutter run
```

テスト:

```bash
flutter test
```

> 注意: この実装は Flutter SDK の無い環境で書かれているため、コンパイル確認は行われていません。最初の `flutter run` でエラーが出た場合は報告してください。

---

## 構成

設計書のとおり、過剰な設計は避けつつ Repository 層だけは切っています。

```
Presentation  lib/presentation/**      画面とウィジェット
ViewModel     lib/presentation/state   ChangeNotifier + provider
Domain        lib/domain/models        WantItem / DesireHistory / 冷却期間
Repository    lib/data/repositories    WantRepository（抽象）
Local         lib/data/local           sqflite / shared_preferences
```

- 画面と ViewModel は `WantRepository` インターフェースしか知りません。MVP はローカルの SQLite 実装（`SqfliteWantRepository`）で動いていますが、Firestore 実装に差し替えても上位層は変わりません。
- 「いつ何を刻むか」（冷却開始日・購入日・断念日）は `WantsViewModel` に集約しています。Repository は保存だけを担当します。
- 欲望度の履歴は「値が変わったときだけ1点追加する」という約束で、Repository の実装側が守ります。テスト用の `FakeWantRepository` も同じ約束を守ります。

### データモデル

```
WantItem
├─ id, title, price, url, imageUrl, category
├─ desireLevel (0-100), status, memo
├─ coolingHours, coolingStartedAt      冷却期間の長さと開始時刻
├─ plannedPurchaseDate
└─ createdAt, updatedAt, purchasedAt, abandonedAt

DesireHistory
├─ id, wantItemId
└─ desireLevel, recordedAt
```

金額は円単位の `int`、日時は保存時に UTC ミリ秒。`want_items` を消すと `desire_history` も外部キーで一緒に消えます。

### 画面

ボトムナビゲーションは設計書の 5 タブのうち、Phase 1〜2 で意味を持つ 3 つだけを出しています。Home（ダッシュボード）と Analytics は Phase 3 でここに差し込みます。

```
🔥 WANTS   ＋ 追加   ⚙ 設定
```

---

## 設計上の約束

このアプリは「ユーザーに買わせるアプリ」ではありません。

```
欲しい → 記録する → 眺める → 悩む → 待つ → 買う / 諦める → 振り返る
```

機能を足すときは、この体験のどこを助けるのかを先に決めてください。購入を促す方向の機能は入れません。
