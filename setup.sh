#!/bin/sh
# ==============================================================================
# ASUS EeeBook X205TA (Alpine Linux + IceWM) 自動セットアップスクリプト
# README.md の手順に基づいて環境構築・各種設定を行います。
# ==============================================================================

set -e

# スクリプトのディレクトリへ移動
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# 実行ユーザーと対象一般ユーザーの判定
if [ "$(id -u)" -ne 0 ]; then
    echo "==> root 権限が必要です。doas / sudo で昇格を試みます..."
    if command -v doas >/dev/null 2>&1; then
        exec doas "$0" "$@"
    elif command -v sudo >/dev/null 2>&1; then
        exec sudo "$0" "$@"
    else
        echo "エラー: root 権限で実行するか、doas/sudo をインストールしてください。" >&2
        exit 1
    fi
fi

# 設定を反映する一般ユーザーの特定
TARGET_USER="${DOAS_USER:-${SUDO_USER:-$USER}}"
if [ "$TARGET_USER" = "root" ]; then
    # root で直接実行された場合のデフォルトユーザー
    TARGET_USER="hito"
fi

TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
if [ -z "$TARGET_HOME" ] || [ ! -d "$TARGET_HOME" ]; then
    TARGET_HOME="/home/$TARGET_USER"
fi

echo "=========================================================="
echo " Alpine Linux + IceWM セットアップを開始します"
echo " 対象ユーザー: $TARGET_USER ($TARGET_HOME)"
echo "=========================================================="

# ------------------------------------------------------------------------------
# 1. リポジトリの変更と更新
# ------------------------------------------------------------------------------
echo "==> [1/7] リポジトリの設定と更新..."
mkdir -p /etc/apk
if [ -f "etc/apk/repositories" ]; then
    cp etc/apk/repositories /etc/apk/repositories
else
    cat << 'EOF' > /etc/apk/repositories
http://dl-cdn.alpinelinux.org/alpine/v3.20/main
http://dl-cdn.alpinelinux.org/alpine/v3.20/community
@testing http://dl-cdn.alpinelinux.org/alpine/edge/testing
EOF
fi
apk update

# ------------------------------------------------------------------------------
# 2. タッチパッドの設定
# ------------------------------------------------------------------------------
echo "==> [2/7] タッチパッド関連パッケージのインストールと設定..."
apk add xf86-input-libinput libinput eudev xinput
setup-devd udev

mkdir -p /etc/X11/xorg.conf.d
if [ -f "etc/x11/xorg.conf.d/90-touchpad.conf" ]; then
    cp etc/x11/xorg.conf.d/90-touchpad.conf /etc/X11/xorg.conf.d/90-touchpad.conf
elif [ -f "etc/X11/xorg.conf.d/90-touchpad.conf" ]; then
    cp etc/X11/xorg.conf.d/90-touchpad.conf /etc/X11/xorg.conf.d/90-touchpad.conf
else
    cat << 'EOF' > /etc/X11/xorg.conf.d/90-touchpad.conf
Section "InputClass"
    Identifier "touchpad"
    MatchIsTouchpad "on"
    Driver "libinput"
    Option "Tapping" "on"
    Option "NaturalScrolling" "true"
EndSection
EOF
fi

# ------------------------------------------------------------------------------
# 3. zram の設定
# ------------------------------------------------------------------------------
echo "==> [3/7] zram のインストールと設定..."
apk add zram-init

mkdir -p /etc/conf.d
if [ -f "etc/conf.d/zram-init" ]; then
    cp etc/conf.d/zram-init /etc/conf.d/zram-init
else
    cat << 'EOF' > /etc/conf.d/zram-init
num_devices=1
type0="swap"
size0="2048"
algo0="lz4"
EOF
fi

rc-update add zram-init boot
rc-service zram-init start || true

# ------------------------------------------------------------------------------
# 4. 自動ログインの設定 (agetty)
# ------------------------------------------------------------------------------
echo "==> [4/7] agetty のインストールと自動ログイン設定..."
apk add agetty

if [ -f "etc/inittab" ]; then
    cp etc/inittab /etc/inittab
else
    sed -i "s|^tty1::.*|tty1::respawn:/sbin/agetty --autologin $TARGET_USER --noclear 38400 tty1 linux|" /etc/inittab
fi

# ------------------------------------------------------------------------------
# 5. 日本語環境の設定
# ------------------------------------------------------------------------------
echo "==> [5/7] 日本語ロケール・フォント・fcitx5-mozc のインストール..."
apk add musl-locales musl-locales-lang font-noto-cjk
apk add fcitx5 fcitx5-gtk fcitx5-qt fcitx5-mozc@testing

# ------------------------------------------------------------------------------
# 6. 自動 startx & IceWM スタートアップ設定
# ------------------------------------------------------------------------------
echo "==> [6/7] ユーザー環境変数 (~/.profile) と IceWM スタートアップの設定..."
mkdir -p "$TARGET_HOME/.icewm"

PROFILE_FILE="$TARGET_HOME/.profile"
touch "$PROFILE_FILE"

# fcitx 関連の環境変数を追記
if ! grep -q "GTK_IM_MODULE=fcitx" "$PROFILE_FILE"; then
    cat << 'EOF' >> "$PROFILE_FILE"

# 日本語入力環境変数
export LANG=ja_JP.UTF-8
export XMODIFIERS=@im=fcitx
export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
EOF
fi

# 自動 startx の記述を追記
if ! grep -q "exec startx" "$PROFILE_FILE"; then
    cat << 'EOF' >> "$PROFILE_FILE"

# tty1 ログイン時に自動で X を起動
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec startx
fi
EOF
fi

# ~/.icewm/startup の作成
STARTUP_FILE="$TARGET_HOME/.icewm/startup"
cat << 'EOF' > "$STARTUP_FILE"
#!/bin/sh
# IceWM スタートアップスクリプト
fcitx5 -d &
EOF
chmod +x "$STARTUP_FILE"

# 権限を一般ユーザーに設定
chown -R "$TARGET_USER":"$TARGET_USER" "$TARGET_HOME/.icewm" "$PROFILE_FILE" 2>/dev/null || true

# ------------------------------------------------------------------------------
# 7. Python のインストール
# ------------------------------------------------------------------------------
echo "==> [7/7] Python3 関連パッケージのインストール..."
apk add python3 py3-pip py3-virtualenv

# ------------------------------------------------------------------------------
# 完了
# ------------------------------------------------------------------------------
echo "=========================================================="
echo " すべてのセットアップが正常に完了しました！"
echo ""
echo " 【次のステップ】"
echo " 1. システムを再起動するか、ログインし直してください。"
echo " 2. X11 (IceWM) 起動後、ターミナルで以下を実行して Mozc を有効化してください:"
echo "      fcitx5-configtool"
echo "=========================================================="
