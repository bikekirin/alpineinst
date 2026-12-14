#!/bin/sh
# Firefox ESR 軽量設定 (2GB RAM / eMMC 向け)
# プロファイルを探して user.js を配置する。既存 user.js はバックアップする。
set -eu

FF_DIR="$HOME/.mozilla/firefox"
[ -d "$FF_DIR" ] || { echo "Firefoxプロファイルがありません。一度firefox-esrを起動してください。" >&2; exit 1; }

PROFILE=""
if [ -f "$FF_DIR/profiles.ini" ]; then
    PROFILE=$(awk -F= '/^Default=1/{found=1} found && /^Path=/{print $2; exit}' "$FF_DIR/profiles.ini")
    [ -n "$PROFILE" ] || PROFILE=$(awk -F= '/^Path=/{print $2; exit}' "$FF_DIR/profiles.ini")
fi
case "$PROFILE" in
    /*) ;;
    "") PROFILE=$(ls -d "$FF_DIR"/*.default* 2>/dev/null | head -n1) ;;
    *) PROFILE="$FF_DIR/$PROFILE" ;;
esac
[ -n "$PROFILE" ] && [ -d "$PROFILE" ] || { echo "プロファイルが見つかりません: $FF_DIR" >&2; exit 1; }

if [ -f "$PROFILE/user.js" ]; then
    cp "$PROFILE/user.js" "$PROFILE/user.js.bak.$(date +%Y%m%d%H%M%S)"
    echo "既存user.jsをバックアップしました"
fi

cat > "$PROFILE/user.js" << 'EOF'
// 軽量設定: 2GB RAM向け
// コンテンツプロセスを2つに制限（メモリ節約）
user_pref("browser.preferences.defaultPerformanceSettings.enabled", false);
user_pref("dom.ipc.processCount", 2);
// キャッシュ: メモリ64MB、ディスク50MB（eMMC書き込み抑制）
user_pref("browser.cache.memory.capacity", 65536);
user_pref("browser.cache.disk.capacity", 51200);
user_pref("browser.cache.disk.smart_size.enabled", false);
// セッション保存間隔を延ばしてディスク書き込みを減らす
user_pref("browser.sessionstore.interval", 60000);
user_pref("browser.sessionstore.max_tabs_undo", 3);
user_pref("browser.tabs.unloadOnLowMemory", true);
// アニメーション・スムーズスクロール無効
user_pref("toolkit.cosmeticAnimations.enabled", false);
user_pref("general.smoothScroll", false);
// 新規タブを空白に（Activity Stream無効）
user_pref("browser.newtabpage.enabled", false);
user_pref("browser.newtabpage.activity-stream.feeds.section.topstories", false);
user_pref("browser.newtabpage.activity-stream.showSponsored", false);
// Pocket・テレメトリ・事前読み込み無効
user_pref("extensions.pocket.enabled", false);
user_pref("toolkit.telemetry.enabled", false);
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("network.prefetch-next", false);
user_pref("network.dns.disablePrefetch", true);
user_pref("browser.speculative-connect.enabled", false);
// 自動再生ブロック
user_pref("media.autoplay.default", 5);
EOF
echo "配置しました: $PROFILE/user.js"
echo "Firefoxを再起動すると反映されます。"
