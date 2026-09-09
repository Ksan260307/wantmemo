#!/usr/bin/env bash
# プラットフォーム（android/ios など）のディレクトリを生成する。
#
# これらは生成物なのでリポジトリに含めていない。`flutter create` は
# 既存の lib/ や pubspec.yaml を書き換えることがあるので、追跡している
# ファイルは生成後に git から戻す。
#
#   ./tool/bootstrap_platforms.sh [プラットフォーム]
#
# 例: ./tool/bootstrap_platforms.sh android,ios
set -euo pipefail

PLATFORMS="${1:-android,ios}"

flutter create --platforms="$PLATFORMS" --project-name want_lab --org com.wantlab .

# flutter create が上書きした追跡ファイルを元に戻す。
git checkout -- .

# 雛形のウィジェットテストは要らない（存在しない MyApp を参照している）。
rm -f test/widget_test.dart

echo "プラットフォーム ($PLATFORMS) を用意しました。"
