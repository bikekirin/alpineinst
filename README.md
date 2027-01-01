# x205ta2g32g Alpine Linux icewmの設定方法

![ASUS X205TA IceWM + Conky デスクトップ](docs/screenshot.png)

## 再インストール後の起動修復手順

ASUS X205TAにAlpine Linuxを内蔵eMMCへ再インストールした後、USBを抜くとBIOSへ戻る、または`grub>`で停止する場合は、[ASUS X205TA Alpine linux syufuku.md](ASUS%20X205TA%20Alpine%20linux%20syufuku.md)を参照してください。32bit UEFI用の`BOOTIA32.EFI`とGRUB設定をESPへ配置して、内蔵eMMCから起動できるようにする手順をまとめています。

## 内蔵eccから起動しない不具合解消
boot/efi/EFI/BOOT/BOOTIA32.EFI
boot/efi/EFI/BOOT/grub.cfg
boot/efi/boot/grub/grub.cfg
boot/grub/grub.cfg

---

## 環境の復元・クローン方法（別環境・再インストール時）
新しい環境や Alpine Linux を再インストールした後に本環境を復元する場合は、まず `git` をインストールしてリポジトリを取得します。

1. **git のインストール**
   ```sh
   doas apk add git
   ```

2. **リポジトリのクローンとディレクトリ移動**
   - HTTPS を利用する場合:
     ```sh
     git clone https://github.com/bikekirin/alpineinst.git
     cd alpineinst
     ```
   - SSH 鍵を設定済みの場合:
     ```sh
     git clone git@github.com:bikekirin/alpineinst.git
     cd alpineinst
     ```

クローン完了後、続けて下記の「一括セットアップ」を実行するか、「手動での設定手順」に従って設定を行ってください。

---

## 一括セットアップ（setup.sh）
本リポジトリの設定やパッケージインストール、各種アプリケーションのユーザー設定（`~/.config`）を一括で自動適用するスクリプトを用意しています。

### 実行方法
ターミナルで以下のコマンドを実行します：
```sh
chmod +x setup.sh
./setup.sh
```

スクリプト完了後は、システムの再起動（または再ログイン）を行ってください。
`home/hito/.config` の設定も自動適用されるため、Mozc は初期状態で入力メソッドに登録されています（キーボード設定の確認・変更を行いたい場合は `fcitx5-configtool` を実行してください）。

---

## 手動での設定手順

### 注意：フォルダが無ければ先に作る
設定ファイルを配置するディレクトリが存在しない場合は、事前に `mkdir -p` などで作成してください。
（例: `doas mkdir -p /etc/X11/xorg.conf.d`）

---

## 内蔵eMMCから起動しない不具合解消
ASUS X205TA（32bit UEFI環境）で内蔵eMMCからAlpine Linuxを起動できるようにするため、32bit UEFI用ブートローダー（`BOOTIA32.EFI`）およびGRUB設定を配置します。

```sh
doas mkdir -p /boot/efi/EFI/BOOT /boot/efi/boot/grub
doas cp boot/efi/EFI/BOOT/BOOTIA32.EFI /boot/efi/EFI/BOOT/
doas cp boot/efi/EFI/BOOT/grub.cfg /boot/efi/EFI/BOOT/
doas cp boot/efi/boot/grub/grub.cfg /boot/efi/boot/grub/
```
※ `/boot/grub/grub.cfg` に既にカーネル起動設定（menuentry等）が存在する場合は、上書きしないようご注意ください。

---

## リポジトリの変更
1. 設定ファイル `/etc/apk/repositories`
`community` リポジトリのコメントアウトを外し、testing版パッケージ（fcitx5-mozc等）を利用する場合は `@testing` タグ付きリポジトリを追加します。
```text
http://dl-cdn.alpinelinux.org/alpine/v3.24/main
http://dl-cdn.alpinelinux.org/alpine/v3.24/community
@testing http://dl-cdn.alpinelinux.org/alpine/edge/testing
```
2. インデックス更新
```sh
doas apk update
```

---

## タッチパッド設定方法
1. パッケージのインストール
```sh
doas apk add xf86-input-libinput libinput eudev xinput
doas setup-devd udev
```
2. 設定ファイル `/etc/X11/xorg.conf.d/90-touchpad.conf`
タップでクリック（Tapping）やナチュラルスクロールを有効化します。
```conf
Section "InputClass"
    Identifier "touchpad"
    MatchIsTouchpad "on"
    Driver "libinput"
    Option "Tapping" "on"
    Option "NaturalScrolling" "true"
EndSection
```

---

## zram設定方法
1. インストール
```sh
doas apk add zram-init
```
2. 設定ファイル `/etc/conf.d/zram-init`
RAM 2GB環境に合わせて、サイズや圧縮アルゴリズムを指定します（例: 2GB swap）。
```sh
num_devices=1
type0="swap"
size0="2048"
algo0="lz4"
```
3. サービスの有効化と起動
```sh
doas rc-update add zram-init boot
doas rc-service zram-init start
```

---

## 自動ログイン
1. agettyをインストール
```sh
doas apk add agetty
```
2. 設定ファイル `/etc/inittab`
`tty1` の行を agetty の自動ログイン設定に書き換えます（`<username>` は自身のユーザー名に置換）。
```text
# 既存の tty1 行をコメントアウト
# tty1::respawn:/sbin/getty 38400 tty1
tty1::respawn:/sbin/agetty --autologin <username> --noclear 38400 tty1 linux
```

---

## 自動でstartx
1. 設定ファイル `~/.profile`
ログイン時に tty1 であれば自動的に startx を起動する設定を追記します。
```sh
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec startx
fi
```

---

## 日本語設定
1. パッケージのインストール（日本語フォントも含む）
```sh
doas apk add musl-locales musl-locales-lang font-noto-cjk
doas apk add fcitx5 fcitx5-gtk fcitx5-qt fcitx5-mozc@testing
```
2. 環境変数の設定 (`~/.profile` に追記)
```sh
export LANG=ja_JP.UTF-8
export XMODIFIERS=@im=fcitx
export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
```
3. Mozcを有効化
後述の「ユーザー設定ファイル（`~/.config`）の設定」で `home/hito/.config/fcitx5/profile` を配置した場合は自動で Mozc が有効化されます。手動で設定ツールから追加・確認したい場合は以下を実行します：
```sh
fcitx5-configtool
```

---

## スタートアップ設定
1. 設定ファイル `~/.icewm/startup`
IceWM 起動時に fcitx5 をバックグラウンドで自動起動させます。
```sh
#!/bin/sh
fcitx5 -d &
```
2. 実行権限を付ける
```sh
chmod +x ~/.icewm/startup
```

---

## IceWM / Conky の導入・起動設定
IceWM と、デスクトップ右側に表示する Conky を利用します。

1. パッケージのインストール
```sh
doas apk add network-manager-applet
# IceWM・ターミナル・設定ファイルのあるアプリ・土台
# （setup.sh の [10/10] でも同じものをインストールします）
doas apk add icewm xfce4-terminal thunar geany netsurf neovim xinit xorg-server dbus firefox-esr
# Conky（天気取得の curl と絵文字・DejaVu フォント）
doas apk add conky curl font-noto-emoji font-dejavu
# ショートカットキー用（Mod+d の dmenu、Mod+Shift+x の xdotool、スクリーンショットの scrot）
doas apk add dmenu xdotool scrot
```
2. IceWM 用起動スクリプト `~/.xinitrc` の配置
```sh
cp home/hito/.xinitrc ~/.xinitrc
chmod +x ~/.xinitrc
```
`~/.xinitrc` が fcitx5 と Conky を起動してから IceWM を起動します。
3. `~/.profile` での自動起動設定（任意）
tty1 ログイン時に自動で X（IceWM）を起動します：
```sh
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec startx
fi
```

### Conky の表示内容
設定は `home/hito/.config/conky/`（`conky.conf` と `mycalendar.py`）で、`~/.config` 配置時に一緒にコピーされます。時計は表示しません。
- 一番上に伊丹市の天気（マーク・右寄せの天気／気温／風）
- 英語カレンダー（日曜始まり、今日は緑）
- システム情報（CPU・温度・メモリ・ファイルシステム・バッテリー・Wi-Fi・プロセス）

### IceWM の Shutdown / Reboot
タスクバー左のメニュー Logout → Shutdown / Reboot で電源off・再起動できます。
`~/.icewm/preferences`（リポジトリの `home/hito/.icewm/preferences`）が
`doas /usr/local/bin/poweroff-now` / `doas /usr/local/bin/reboot-now` を呼び、
setup.sh がその2スクリプトと `/etc/doas.d/30-power.conf`（この2つだけ
パスワード無し、600）を配置します。`/etc/doas.d/*.conf` は
`/etc/doas.conf` より優先されるため、doas.d に置く必要があります。

### IceWM のショートカットキー
設定は `home/hito/.icewm/keys` で、setup.sh が `~/.icewm/keys` に配置します。Mod は Windows キーです。

| キー | 動作 |
| --- | --- |
| Mod+d | dmenu（アプリ起動メニュー） |
| Mod+b | firefox-esr |
| Mod+Enter | xfce4-terminal |
| Mod+Shift+x | アクティブなウィンドウを閉じる（xdotool） |
| Pause（PrintScreen） | スクリーンショットを `~/Pictures/` に保存（scrot）。X205TA の PrintScreen キーは Pause として認識される |
| Ctrl+Alt+p | タッチパッドリセット |

---

## Pythonインストール
1. Python3 と pip のインストール
```sh
doas apk add python3 py3-pip
```
必要に応じて仮想環境用パッケージも追加します：
```sh
doas apk add py3-virtualenv
```

---

## ユーザー設定ファイル（~/.config）の設定
本リポジトリに含まれる各種アプリケーション設定（conky、fcitx5、Geany、Thunar 等）をユーザーのホームディレクトリに配置します。

```sh
# ディレクトリを作成して設定ファイルを配置
mkdir -p ~/.config
cp -r home/hito/.config/* ~/.config/
```

### 反映される主な設定
- **Conky (`~/.config/conky/`)**: 伊丹市の天気・英語カレンダー・システム情報の表示設定（`conky.conf`, `mycalendar.py`）
- **fcitx5 (`~/.config/fcitx5/`)**: 日本語入力（Mozc）の有効化設定（`profile`）、キーバインド設定（`config`）
- **Neovim (`~/.config/nvim/`)**: 挿入モード時の `jj` で Esc（ノーマルモード復帰）キーマッピング（`init.lua`）
- **Geany (`~/.config/geany/`)**: フォントやインデント等のエディタ設定（`geany.conf`）、Markdown プレビューコマンド定義（`filedefs/`）
- **Thunar / Xfce (`~/.config/Thunar/`, `~/.config/xfce4/`)**: 右クリック「ここで端末を開く」アクション、ショートカットキー、ウィンドウ表示設定、ターミナル設定
- **MIME設定 (`~/.config/mimeapps.list`)**: テキスト・Markdown ファイルを Geany で開く関連付け設定
- **NetSurf (`~/.config/netsurf/`)**: ブックマーク初期設定（`Hotlist`）
