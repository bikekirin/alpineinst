# x205ta2g32g alpielinux icewmの設定方法

## 注意：フォルダが無ければ先に作る

## リポジトリの変更
1. 設定ファイル /etc/apk/repositories

## タッチパッド設定方法
```sh
apk add xf86-input-libinput libinput eudev xinput
setup-devd udev
```
設定ファイル /etc/X11/xorg.conf.d/90-touchpad.conf

## zram設定方法
1. インストール
```sh
doas apk add zram-init
```
2. 設定ファイル /etc/conf.d/zram-init
3. サービスの有効化と起動
```sh
doas rc-update add zram-init boot
doas rc-service zram-init start
```

## 自動ログイン
1. agettyをインストール
```sh
doas apk add agetty
```
2. 設定ファイル /etc/inittab

## 自動でstartx
1. 設定ファイル ~/.profile

## 日本語設定
1. インストール
```sh
doas apk add musl-locales musl-locales-lang
doas apk add fcitx5 fcitx5-gtk fcitx5-qt fcitx5-mozc@testing
```
2. 

3. Mozcを有効化
startx後、ターミナルで:
```sh
fcitx5-configtool
```

## スタートアップ設定
1. 設定ファイル ~/.profile
2. 
実行権限を付ける
```sh
chmod +x ~/.icewm/startup
```


## pythonインストール



