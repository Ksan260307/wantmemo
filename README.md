# WANT LAB

> 欲しいを、研究する。
> 買う前も、買った後も。あなたの物欲を記録する。

物欲を「記録し、眺め、待ち、判断する」ためのアプリ。Flutter 製。

このリポジトリは設計書の **Phase 1〜2（コア体験）** までを実装したものです。

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)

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

Flutter 3.24 以降が必要です。プラットフォーム（android/ios など）のディレクトリは生成物なのでリポジトリに含めていません。最初に一度だけ生成してください。

```bash
bash tool/bootstrap_platforms.sh android,ios
```

このスクリプトは `flutter create` を実行したあと、上書きされた追跡ファイルを git から戻します。生成された `android/` `ios/` は `.gitignore` に入っています。アイコン・パッケージ名・署名などネイティブ側を触りたくなったら、`.gitignore` から外して commit してください。

あとは通常どおり。

```bash
flutter pub get && flutter run
```

---

## テスト

```bash
flutter test
```

カバレッジ付きで、しきい値（80%）も見る場合:

```bash
flutter test --coverage && dart run tool/check_coverage.dart 80
```

### 何をどこで担保しているか

| 層 | 場所 | 内容 |
|---|---|---|
| ドメイン | `test/domain/` | 冷却期間の残り時間と表示、節約額、永続化の往復、ステータス遷移の許可、未知の値の扱い |
| データ | `test/data/` | 本物の SQLite（ffi のインメモリ）に対する CRUD、スキーマ、外部キーの CASCADE、並び順、設定の保存 |
| ViewModel | `test/state/` | 打刻（冷却開始日・購入日・断念日）、履歴が積まれる条件、絞り込みと並び替え、読み込み失敗と再試行 |
| ウィジェット | `test/presentation/widgets/` | 欲望度バー、冷却バッジ、ステータスチップ、カード、推移グラフ |
| 画面 | `test/presentation/` | 一覧・詳細・登録編集・設定・ボトムナビの操作と遷移 |
| 起動 | `test/app_test.dart` | Provider・テーマ・ロケールの組み立て |

`test/helpers/` に、インメモリの `FakeWantRepository`、テストデータの組み立て役、本番と同じ Provider・テーマ・ロケールで画面を立てる `pumpApp` を置いています。

補足:

- データ層のテストは `sqflite_common_ffi` を使うので、OS 側に SQLite の本体が要ります。無い環境（Windows など）では自動でスキップされ、他のテストは普通に走ります。CI の Linux では必ず実行されます。
- 実機を要する統合テスト（`integration_test`）は入れていません。

---

## CI / CD

`.github/workflows/ci.yml`。push（main）・PR・タグ・手動で動きます。

| ジョブ | すること |
|---|---|
| `verify` | `dart format` の確認 → `flutter analyze` → `flutter test --coverage` → カバレッジのしきい値チェック → lcov を artifact に残す |
| `build-android` | プラットフォームを生成して debug APK をビルドし、artifact に残す |
| `release` | `v*` タグのときだけ。release APK をビルドして GitHub Release を作る |

- Flutter のバージョンはワークフロー冒頭の `FLUTTER_VERSION` で固定しています。上げるときは意識して上げてください。
- カバレッジのしきい値は `COVERAGE_THRESHOLD`（既定 80）。
- 署名鍵は置いていないので、`release` が作る APK は動作確認用です。ストア配布のときは署名設定と secrets を足してください。
- 依存とアクションの更新は `.github/dependabot.yml` で月次。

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
- 欲望度の履歴は「値が変わったときだけ1点追加する」という約束で、Repository の実装側が守ります。テスト用の `FakeWantRepository` も同じ約束を守り、その約束自体は `SqfliteWantRepository` のテストで確かめています。
- 外部リンクを開く口は `lib/core/link_launcher.dart` に寄せてあります。画面から url_launcher を直接叩かないのは、テストでプラットフォームチャネルに触れないためです。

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
