#!/bin/sh

# エラーが起ったら止める
set -e

# スクリプトがあるディレクトリに移動
cd "$(dirname "$0")"

echo "==> Applying configurations to the system..."

# 設定ファイルを所定の位置にコピー（またはシンボリックリンク）
cp -r etc/* /etc/

echo "==> Configurations applied successfully!"


