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
# 1. 内蔵eMMC起動不具合の解消 (32bit UEFI ブートローダー・GRUB設定の配置)
# ------------------------------------------------------------------------------
echo "==> [1/10] 内蔵eMMC起動不具合の解消（BOOTIA32.EFI と GRUB 設定の配置）..."

if [ -d "/boot/efi" ]; then
    mkdir -p /boot/efi/EFI/BOOT
    mkdir -p /boot/efi/boot/grub

    # 32bit UEFI 用ブートローダー (BOOTIA32.EFI) の配置
    if [ -f "boot/efi/EFI/BOOT/BOOTIA32.EFI" ]; then
        cp -f boot/efi/EFI/BOOT/BOOTIA32.EFI /boot/efi/EFI/BOOT/BOOTIA32.EFI
        echo "   -> /boot/efi/EFI/BOOT/BOOTIA32.EFI を配置しました"
    fi

    # ESP 内の grub.cfg の配置
    if [ -f "boot/efi/EFI/BOOT/grub.cfg" ]; then
        cp -f boot/efi/EFI/BOOT/grub.cfg /boot/efi/EFI/BOOT/grub.cfg
        echo "   -> /boot/efi/EFI/BOOT/grub.cfg を配置しました"
    fi
    if [ -f "boot/efi/boot/grub/grub.cfg" ]; then
        cp -f boot/efi/boot/grub/grub.cfg /boot/efi/boot/grub/grub.cfg
        echo "   -> /boot/efi/boot/grub/grub.cfg を配置しました"
    fi

    # 現在のルートパーティション UUID を検出し、grub.cfg 内の UUID を整合
    ROOT_DEV=$(df / | tail -n 1 | awk '{print $1}')
    CURRENT_UUID=""
    if command -v blkid >/dev/null 2>&1; then
        CURRENT_UUID=$(blkid -s UUID -o value "$ROOT_DEV" 2>/dev/null || true)
    fi
    if [ -z "$CURRENT_UUID" ]; then
        for link in /dev/disk/by-uuid/*; do
            if [ -e "$link" ] && [ "$(readlink -f "$link")" = "$ROOT_DEV" ]; then
                CURRENT_UUID=$(basename "$link")
                break
            fi
        done
    fi

    if [ -n "$CURRENT_UUID" ]; then
        [ -f "/boot/efi/EFI/BOOT/grub.cfg" ] && sed -i "s/--set=root [0-9a-fA-F-]*/--set=root $CURRENT_UUID/" /boot/efi/EFI/BOOT/grub.cfg 2>/dev/null || true
        [ -f "/boot/efi/boot/grub/grub.cfg" ] && sed -i "s/--set=root [0-9a-fA-F-]*/--set=root $CURRENT_UUID/" /boot/efi/boot/grub/grub.cfg 2>/dev/null || true
    fi
else
    echo "   警告: /boot/efi が見つかりません。EFI パーティションがマウントされているか確認してください。"
fi

# /boot/grub/grub.cfg の配置（既存のカーネル起動設定がある場合は上書きせず保護）
mkdir -p /boot/grub
if [ -f "boot/grub/grub.cfg" ]; then
    if [ -f "/boot/grub/grub.cfg" ] && grep -q "menuentry" "/boot/grub/grub.cfg" 2>/dev/null; then
        echo "   -> /boot/grub/grub.cfg には既にカーネル起動設定 (menuentry) が存在するため上書きをスキップしました"
    else
        if command -v update-grub >/dev/null 2>&1; then
            echo "   -> update-grub を実行してカーネル起動設定を生成します..."
            update-grub || true
        fi
        if [ ! -f "/boot/grub/grub.cfg" ] || ! grep -q "menuentry" "/boot/grub/grub.cfg" 2>/dev/null; then
            [ -f "/boot/grub/grub.cfg" ] && cp -f /boot/grub/grub.cfg /boot/grub/grub.cfg.bak
            cp -f boot/grub/grub.cfg /boot/grub/grub.cfg
            echo "   -> /boot/grub/grub.cfg を配置しました"
        fi
    fi
fi

# ------------------------------------------------------------------------------
# 2. リポジトリの変更と更新
# ------------------------------------------------------------------------------
echo "==> [2/10] リポジトリの設定と更新..."
mkdir -p /etc/apk
if [ -f "etc/apk/repositories" ]; then
    cp etc/apk/repositories /etc/apk/repositories
else
    cat << 'EOF' > /etc/apk/repositories
http://dl-cdn.alpinelinux.org/alpine/v3.24/main
http://dl-cdn.alpinelinux.org/alpine/v3.24/community
@testing http://dl-cdn.alpinelinux.org/alpine/edge/testing
EOF
fi
apk update

# ------------------------------------------------------------------------------
# 3. タッチパッドの設定
# ------------------------------------------------------------------------------
echo "==> [3/10] タッチパッド関連パッケージのインストールと設定..."
apk add xf86-input-libinput libinput eudev xinput
setup-devd udev

mkdir -p /etc/X11/xorg.conf.d
if [ -f "etc/x11/xorg.conf.d/90-touchpad.conf" ]; then
    cp etc/x11/xorg.conf.d/90-touchpad.conf /etc/X11/xorg.conf.d/90-touchpad.conf
elif [ -f "etc/X11/xorg.conf.d/90-touchpad.conf" ]; then
    cp etc/x11/xorg.conf.d/90-touchpad.conf /etc/X11/xorg.conf.d/90-touchpad.conf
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
# 4. zram の設定
# ------------------------------------------------------------------------------
echo "==> [4/10] zram のインストールと設定..."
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
# 5. 自動ログインの設定 (agetty)
# ------------------------------------------------------------------------------
echo "==> [5/10] agetty のインストールと自動ログイン設定..."
apk add agetty

if [ -f "etc/inittab" ]; then
    cp etc/inittab /etc/inittab
else
    sed -i "s|^tty1::.*|tty1::respawn:/sbin/agetty --autologin $TARGET_USER --noclear 38400 tty1 linux|" /etc/inittab
fi

# ------------------------------------------------------------------------------
# 6. 日本語環境の設定
# ------------------------------------------------------------------------------
echo "==> [6/10] 日本語ロケール・フォント・fcitx5-mozc のインストール..."
apk add musl-locales musl-locales-lang font-noto-cjk
apk add fcitx5 fcitx5-gtk fcitx5-qt fcitx5-mozc@testing

# ------------------------------------------------------------------------------
# 7. 自動 startx & IceWM スタートアップ設定
# ------------------------------------------------------------------------------
echo "==> [7/10] ユーザー環境変数 (~/.profile) と IceWM スタートアップの設定..."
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

# tty1 ログイン時に自動で X（IceWM）を起動
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec startx
fi
EOF
fi

# ~/.xinitrc の配置（IceWM版。startx が読む）
if [ -f "home/hito/.xinitrc" ]; then
    cp -f home/hito/.xinitrc "$TARGET_HOME/.xinitrc"
    chmod +x "$TARGET_HOME/.xinitrc"
    chown "$TARGET_USER":"$TARGET_USER" "$TARGET_HOME/.xinitrc" 2>/dev/null || true
fi

# ~/.icewm/startup の作成
STARTUP_FILE="$TARGET_HOME/.icewm/startup"
cat << 'EOF' > "$STARTUP_FILE"
#!/bin/sh
# IceWM スタートアップスクリプト
fcitx5 -d &
EOF
chmod +x "$STARTUP_FILE"

# ~/.icewm/preferences の配置（Logout メニューの Shutdown / Reboot）
if [ -f "home/hito/.icewm/preferences" ]; then
    cp -f home/hito/.icewm/preferences "$TARGET_HOME/.icewm/preferences"
fi

# ~/.icewm/keys の配置（ショートカットキー）
if [ -f "home/hito/.icewm/keys" ]; then
    cp -f home/hito/.icewm/keys "$TARGET_HOME/.icewm/keys"
fi

# 電源off / 再起動用スクリプトと doas 設定
# （IceWM からはパスワード入力できないため、この2つだけ nopass にする。
#   /etc/doas.d/*.conf が /etc/doas.conf より優先されるので doas.d に置く）
mkdir -p /usr/local/bin /etc/doas.d
printf '#!/bin/sh\nexec /sbin/poweroff\n' > /usr/local/bin/poweroff-now
printf '#!/bin/sh\nexec /sbin/reboot\n' > /usr/local/bin/reboot-now
chmod +x /usr/local/bin/poweroff-now /usr/local/bin/reboot-now
printf 'permit nopass %s cmd /usr/local/bin/poweroff-now\npermit nopass %s cmd /usr/local/bin/reboot-now\n' "$TARGET_USER" "$TARGET_USER" > /etc/doas.d/30-power.conf
chmod 600 /etc/doas.d/30-power.conf

# 権限を一般ユーザーに設定
chown -R "$TARGET_USER":"$TARGET_USER" "$TARGET_HOME/.icewm" "$PROFILE_FILE" 2>/dev/null || true

# ------------------------------------------------------------------------------
# 8. ユーザー設定ファイル (~/.config) の配置
# ------------------------------------------------------------------------------
echo "==> [8/10] ユーザー設定ファイル (~/.config) の配置..."
if [ -d "home/hito/.config" ]; then
    mkdir -p "$TARGET_HOME/.config"
    cp -r home/hito/.config/* "$TARGET_HOME/.config/"
    chown -R "$TARGET_USER":"$TARGET_USER" "$TARGET_HOME/.config"
    echo "   -> $TARGET_HOME/.config に設定ファイル（conky, fcitx5, Neovim, Geany, Thunar 等）を配置しました"
fi
# .zshrc の配置（プロンプトにディレクトリとgitブランチを表示）
if [ -f "home/hito/.zshrc" ]; then
    cp -f home/hito/.zshrc "$TARGET_HOME/.zshrc"
    chown "$TARGET_USER":"$TARGET_USER" "$TARGET_HOME/.zshrc" 2>/dev/null || true
fi
# Firefox ESR 軽量設定スクリプトの配置
if [ -f "home/hito/.local/bin/firefox-esr-light.sh" ]; then
    mkdir -p "$TARGET_HOME/.local/bin"
    cp -f home/hito/.local/bin/firefox-esr-light.sh "$TARGET_HOME/.local/bin/"
    chmod +x "$TARGET_HOME/.local/bin/firefox-esr-light.sh"
    chown -R "$TARGET_USER":"$TARGET_USER" "$TARGET_HOME/.local"
fi

# ------------------------------------------------------------------------------
# 9. Python のインストール
# ------------------------------------------------------------------------------
echo "==> [9/10] Python3 関連パッケージのインストール..."
apk add python3 py3-pip py3-virtualenv

# ------------------------------------------------------------------------------
# 10. IceWM / アプリケーション / Conky のインストール
# ------------------------------------------------------------------------------
echo "==> [10/10] IceWM / アプリケーション / Conky のインストール..."
apk add network-manager-applet zsh earlyoom earlyoom-openrc brightnessctl brightnessctl-udev fstrim conky curl dmenu xdotool scrot font-noto-emoji font-dejavu
apk add icewm xfce4-terminal thunar geany netsurf neovim xinit xorg-server dbus firefox-esr

# 軽量化設定（earlyoom / sysctl / noatime / tmpfsログ / fstrim）
rc-update add earlyoom default 2>/dev/null || true
if [ -f "etc/sysctl.d/99-x205ta.conf" ]; then
    mkdir -p /etc/sysctl.d
    cp -f etc/sysctl.d/99-x205ta.conf /etc/sysctl.d/
    sysctl -p /etc/sysctl.d/99-x205ta.conf 2>/dev/null || true
fi
sed -i 's/\(ext4\s\+\)defaults/\1defaults,noatime/' /etc/fstab 2>/dev/null || true
grep -q '^tmpfs /var/log' /etc/fstab || echo 'tmpfs /var/log tmpfs defaults,noatime,mode=0755,size=32M 0 0' >> /etc/fstab
mkdir -p /etc/periodic/weekly
printf '#!/bin/sh\nfstrim -a\n' > /etc/periodic/weekly/fstrim
chmod +x /etc/periodic/weekly/fstrim

# ------------------------------------------------------------------------------
# 完了
# ------------------------------------------------------------------------------
echo "=========================================================="
echo " すべてのセットアップが正常に完了しました！"
echo ""
echo " 【次のステップ】"
echo " 1. システムを再起動するか、ログインし直してください。"
echo " 2. X11 (IceWM) 起動後、日本語入力 (fcitx5-mozc) や Geany、Thunar などの"
echo "    設定が自動で反映されていることを確認してください。"
echo "    （入力設定を変更したい場合はターミナルで fcitx5-configtool を実行）"
echo "=========================================================="
