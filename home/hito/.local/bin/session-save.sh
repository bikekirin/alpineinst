#!/bin/sh
# 全ワークスペース（1〜10）の配置とアプリを保存する
fail=0
for n in 1 2 3 4 5 6 7 8 9 10; do
    "$HOME/.local/bin/i3-resurrect" save -w "$n" 2>/dev/null || fail=1
done
if [ "$fail" -eq 0 ] && ls "$HOME"/.i3/i3-resurrect/workspace_*_layout.json >/dev/null 2>&1; then
    notify-send "i3セッションを保存しました" 2>/dev/null || true
else
    i3-nagbar -t error -m "i3セッションの保存に失敗しました" >/dev/null 2>&1 &
fi
