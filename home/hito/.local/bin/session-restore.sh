#!/bin/sh
# 保存済みセッションがあれば復元し、無ければいつものアプリを開く
if ls "$HOME"/.i3/i3-resurrect/workspace_*_layout.json >/dev/null 2>&1; then
    for n in 1 2 3 4 5 6 7 8 9 10; do
        "$HOME/.local/bin/i3-resurrect" restore -w "$n" 2>/dev/null || true
    done
    i3-msg "workspace number 1" >/dev/null 2>&1 || true
else
    firefox-esr &
    xfce4-terminal &
fi
