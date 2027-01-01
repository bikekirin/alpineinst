# ASUS X205TAにAlpine Linuxを再インストールした後の起動修復手順

## 対象

ASUS X205TAで、Alpine Linuxを内蔵eMMCへ再インストールした後、USBを抜くとBIOSへ戻る、または`grub>`で停止する場合の手順です。

## X205TAで必ず覚えておくこと

X205TAは、CPUが64bitでも、内蔵UEFIが**32bit（IA32）**です。

したがって、64bit版Alpine Linuxをインストールしても、UEFIの最初のブートローダーは32bit版でなければなりません。

内蔵eMMCのEFIシステムパーティション（ESP）に、最終的に次のファイルを置きます。

```text
EFI/BOOT/BOOTIA32.EFI
```

また、AlpineのGRUB設定を読ませるため、ESPに次の設定ファイルも置きます。

```text
EFI/BOOT/grub.cfg
boot/grub/grub.cfg
```

この手順では、Secure Bootを無効にして使用します。

---

# 全体の流れ

1. Alpineを内蔵eMMCへインストールする
2. USBを挿したまま起動する
3. USBのGRUBから内蔵Alpineを一度起動する
4. `blkid`でESPとAlpineルートを確認する
5. ESPを`/boot/efi`へマウントする
6. 32bit EFIローダーを`BOOTIA32.EFI`としてコピーする
7. ESPにGRUB設定ファイルを置く
8. Secure Bootが無効であることを確認する
9. USBを抜いて起動テストする

---

# 1. USBのGRUBから内蔵Alpineを起動する

USBを挿した状態で電源を入れ、USBから起動します。

`grub>`プロンプトになった場合は、まずディスクを確認します。

```text
ls
```

次のような表示が例です。

```text
(hd0) (hd0,gpt1) (hd0,gpt2) (hd0,gpt3)
```

各パーティションを確認します。

```text
ls (hd0,gpt1)/
ls (hd0,gpt2)/
ls (hd0,gpt3)/
```

`boot/`、`etc/`、`home/`、`usr/`などが見えるパーティションがAlpineのルートです。

たとえばAlpine本体が`(hd0,gpt3)`の場合：

```text
set root=(hd0,gpt3)
set prefix=($root)/boot/grub
configfile /boot/grub/grub.cfg
```

メニューが表示されたら、Alpine Linuxを選んで起動します。

なお、パーティション番号はインストール状態やUSBの見え方で変わる場合があります。`(hd0,gpt3)`と決め打ちせず、必ず`ls`で確認してください。

---

# 2. rootになる

Alpineのログイン画面でログインし、rootシェルに入ります。

```sh
su -
```

確認：

```sh
id
whoami
```

次のようになればrootです。

```text
uid=0(root)
root
```

rootシェル内では、`doas`や`sudo`は付けません。

---

# 3. パーティションを確認する

`lsblk`はAlpineの最小構成では入っていない場合があります。まずは`blkid`を使います。

```sh
blkid
```

今回の実例では次の構成でした。

```text
/dev/mmcblk2p1: UUID="6497-CBA0" TYPE="vfat"
/dev/mmcblk2p2: UUID="7920bbe3-0470-4aa7-9ce8-4d1a3d7d58fb" TYPE="swap"
/dev/mmcblk2p3: UUID="69aceda9-bd2e-4580-b783-912c0dce60ce" TYPE="ext4"
```

意味は次のとおりです。

```text
/dev/mmcblk2p1 → EFIシステムパーティション（ESP）
/dev/mmcblk2p2 → swap
/dev/mmcblk2p3 → Alpineのルート
```

**再インストール後はUUIDが変わる可能性があります。今回のUUIDをそのまま再利用せず、必ず新しい`blkid`の結果を使ってください。**

必要であれば、`lsblk`を追加できます。

```sh
apk add util-linux
```

その後：

```sh
lsblk -o NAME,SIZE,FSTYPE,FSVER,LABEL,PARTTYPE,MOUNTPOINTS
```

ただし、この修復では`blkid`だけでも十分です。

---

# 4. ESPがマウント済みか確認する

```sh
mount | grep -E 'mmcblk|/boot'
```

次のような表示があれば、ESPはすでに正しくマウントされています。

```text
/dev/mmcblk2p1 on /boot/efi type vfat (...)
```

この場合、再度マウントしてはいけません。次のようなエラーになりますが、異常ではありません。

```text
mount: mounting /dev/mmcblk2p1 on /boot/efi failed: Resource busy
```

何も表示されない場合だけ、次を実行します。

```sh
mkdir -p /boot/efi
mount /dev/mmcblk2p1 /boot/efi
```

デバイス名は、自分の`blkid`の結果に合わせて変更してください。

`/etc/fstab`も確認できます。

```sh
cat /etc/fstab
```

通常は、ESPに次のような行があります。

```text
UUID=xxxx-xxxx  /boot/efi  vfat  ...
```

---

# 5. 32bit EFIローダーを準備する

X205TAには`bootia32.efi`が必要です。

ダウンロード済みファイルを探します。

```sh
find /root /home /media /mnt -iname 'bootia32.efi' 2>/dev/null
```

今回の実例では、次の場所でした。

```text
/home/hito/Downloads/bootia32.efi
```

形式を確認します。

```sh
apk add file
file /home/hito/Downloads/bootia32.efi
```

X205TA用として望ましい結果は次です。

```text
PE32 executable for EFI (application), Intel i386
```

`PE32+`と表示される場合は64bit EFI用の可能性が高く、X205TAには使いません。

注意：ダウンロードしたファイルの出所が不明な場合は、信頼できる配布元のものを使ってください。単に`PE32`と表示されるだけでは、GRUB設定の場所まで正しいとは限りません。

---

# 6. EFI標準フォールバックパスへコピーする

ESPが`/boot/efi`にマウントされている状態で、次を実行します。

```sh
mkdir -p /boot/efi/EFI/BOOT
cp /home/hito/Downloads/bootia32.efi \
   /boot/efi/EFI/BOOT/BOOTIA32.EFI
```

実際のファイルの場所が違う場合は、`cp`の左側を変更します。

確認：

```sh
ls -l /boot/efi/EFI/BOOT/BOOTIA32.EFI
file /boot/efi/EFI/BOOT/BOOTIA32.EFI
```

必要な名前は大文字で次のとおりです。

```text
BOOTIA32.EFI
```

X205TAでは、次のファイルだけでは不十分です。

```text
BOOTX64.EFI
```

---

# 7. AlpineのGRUB設定を確認する

```sh
ls -l /boot/grub/grub.cfg
```

存在する場合、Alpineのカーネル設定を確認します。

```sh
grep -E 'linux|initrd' /boot/grub/grub.cfg | head -20
```

`vmlinuz-lts`と`initramfs-lts`を含む行が表示されれば正常です。

`/boot/grub/grub.cfg`が存在しない場合：

```sh
apk add grub grub-efi
mkdir -p /boot/grub
grub-mkconfig -o /boot/grub/grub.cfg
```

再確認：

```sh
ls -l /boot/grub/grub.cfg
grep -E 'linux|initrd' /boot/grub/grub.cfg | head -20
```

---

# 8. ESP側にGRUB設定を作る

ここが今回の重要な修復箇所です。

まず、AlpineルートのUUIDを取得します。

```sh
blkid -s UUID -o value /dev/mmcblk2p3
```

表示されたUUIDを、以下の`UUID_HERE`の部分に入れます。

例：

```text
69aceda9-bd2e-4580-b783-912c0dce60ce
```

実行例：

```sh
mkdir -p /boot/efi/EFI/BOOT
mkdir -p /boot/efi/boot/grub

cat > /boot/efi/EFI/BOOT/grub.cfg <<'EOF'
search --no-floppy --fs-uuid --set=root UUID_HERE
set prefix=($root)/boot/grub
configfile ($root)/boot/grub/grub.cfg
EOF
```

`UUID_HERE`は実際のUUIDに置き換えてください。今回の再インストール直後の例では、次のようになります。

```sh
cat > /boot/efi/EFI/BOOT/grub.cfg <<'EOF'
search --no-floppy --fs-uuid --set=root 69aceda9-bd2e-4580-b783-912c0dce60ce
set prefix=($root)/boot/grub
configfile ($root)/boot/grub/grub.cfg
EOF
```

さらに、GRUBが別の標準位置を探す場合に備えて、ESP上の`boot/grub/grub.cfg`にも同じ設定を置きます。

```sh
cp /boot/efi/EFI/BOOT/grub.cfg \
   /boot/efi/boot/grub/grub.cfg
```

確認：

```sh
cat /boot/efi/EFI/BOOT/grub.cfg
cat /boot/efi/boot/grub/grub.cfg
```

内容は次の形式です。

```text
search --no-floppy --fs-uuid --set=root <AlpineルートのUUID>
set prefix=($root)/boot/grub
configfile ($root)/boot/grub/grub.cfg
```

---

# 9. Secure Bootを確認する

X205TAでは、まずSecure Bootを無効にして使用します。

```sh
apk add mokutil
mokutil --sb-state
```

理想的な結果：

```text
SecureBoot disabled
```

BIOSでは、可能なら次を設定します。

```text
Secure Boot Control: Disabled
OS Type: Other OS
Fast Boot: Disabled
```

Secure Bootが有効のままだと、未署名またはX205TAのキーで認証されない`BOOTIA32.EFI`を拒否されることがあります。

---

# 10. 最終確認

次のコマンドを実行します。

```sh
ls -l /boot/efi/EFI/BOOT/BOOTIA32.EFI
ls -l /boot/efi/EFI/BOOT/grub.cfg
ls -l /boot/efi/boot/grub/grub.cfg
ls -l /boot/grub/grub.cfg
mount | grep mmcblk2
```

理想的な構成：

```text
/dev/mmcblk2p1 on /boot/efi type vfat
/dev/mmcblk2p3 on / type ext4

/boot/efi/EFI/BOOT/BOOTIA32.EFI
/boot/efi/EFI/BOOT/grub.cfg
/boot/efi/boot/grub/grub.cfg
/boot/grub/grub.cfg
```

最後に：

```sh
sync
```

USBを抜いて再起動します。

```sh
reboot
```

---

# 11. 再起動後に`grub>`で止まった場合

`BOOTIA32.EFI`まで起動できているので、GRUB画面で次を入力します。

```text
search --no-floppy --fs-uuid --set=root <AlpineルートのUUID>
```

```text
set prefix=($root)/boot/grub
```

```text
configfile /boot/grub/grub.cfg
```

例：

```text
search --no-floppy --fs-uuid --set=root 69aceda9-bd2e-4580-b783-912c0dce60ce
set prefix=($root)/boot/grub
configfile /boot/grub/grub.cfg
```

メニューが表示されれば、Alpineを起動できます。

もし`search`が失敗する場合は、`ls`でパーティションを調べます。

```text
ls
ls (hd0,gpt1)/
ls (hd0,gpt2)/
ls (hd0,gpt3)/
```

`boot/`、`etc/`、`usr/`が見えるパーティションがAlpineルートです。たとえば`(hd0,gpt3)`なら：

```text
set root=(hd0,gpt3)
set prefix=($root)/boot/grub
configfile /boot/grub/grub.cfg
```

起動後、ESP側の設定を再確認します。特に、UUIDを再インストール前の古い値にしていないか確認してください。

---

# 12. 起動できない場合の診断

## BIOSにもGRUBにも何も表示されない

Alpineから次を確認します。

```sh
blkid
mount | grep mmcblk
ls -l /boot/efi/EFI/BOOT/BOOTIA32.EFI
```

`mmcblk2p1`がESPとして見えているか、`BOOTIA32.EFI`がESP上にあるかを確認します。

## `grub>`まで進む

32bit EFIローダーは起動しています。GRUB設定の場所、`prefix`、またはUUIDを確認します。

## `file not found`

GRUB設定またはカーネルのパスが違う可能性があります。

```text
ls (hd0,gpt3)/boot/grub/grub.cfg
ls (hd0,gpt3)/boot/
```

## `unknown filesystem`

指定したパーティションがAlpineルートではありません。`ls (hd0,gpt1)/`、`ls (hd0,gpt2)/`、`ls (hd0,gpt3)/`を調べ直します。

## `Secure Boot violation`

BIOSでSecure Bootが無効になっているか確認します。

```sh
mokutil --sb-state
```

## `root device UUID ... does not exist`

GRUB設定のUUIDは合っているが、カーネル起動時にeMMCが見えていない可能性があります。まず現在のAlpineが起動している状態で、次を確認します。

```sh
cat /etc/mkinitfs/mkinitfs.conf
ls -l /boot/initramfs-*
```

GRUB設定の`root=UUID=...`が、現在の`blkid`に表示されるAlpineルートUUIDと一致していることも確認します。

---

# 13. 成功後に残しておくべきファイル

正常起動した後も、次のファイルは削除しないでください。

```text
/boot/efi/EFI/BOOT/BOOTIA32.EFI
/boot/efi/EFI/BOOT/grub.cfg
/boot/efi/boot/grub/grub.cfg
/boot/grub/grub.cfg
```

カーネルやGRUBを更新した後は、次を実行します。

```sh
su -
grub-mkconfig -o /boot/grub/grub.cfg
sync
```

---

# 最短復旧コマンド

再インストール後、内蔵AlpineをUSBのGRUBから一度起動できており、次の構成である場合の最短手順です。

```sh
su -
blkid
mount | grep mmcblk
mkdir -p /boot/efi/EFI/BOOT /boot/efi/boot/grub
cp /home/hito/Downloads/bootia32.efi /boot/efi/EFI/BOOT/BOOTIA32.EFI
```

その後、`blkid`で確認した新しいAlpineルートUUIDを使います。

```sh
cat > /boot/efi/EFI/BOOT/grub.cfg <<'EOF'
search --no-floppy --fs-uuid --set=root <AlpineルートのUUID>
set prefix=($root)/boot/grub
configfile ($root)/boot/grub/grub.cfg
EOF
cp /boot/efi/EFI/BOOT/grub.cfg /boot/efi/boot/grub/grub.cfg
sync
reboot
```

`<AlpineルートのUUID>`は文字どおり入力せず、実際の`blkid`のext4パーティションのUUIDに置き換えます。

---

## 今回の実例での最終構成

今回のインストールでは、次のUUIDでした。

```text
ESP:          6497-CBA0
Alpine root:  69aceda9-bd2e-4580-b783-912c0dce60ce
swap:         7920bbe3-0470-4aa7-9ce8-4d1a3d7d58fb
```

ただし、再インストールするとUUIDは変わる可能性があります。将来の作業では、必ずその時点の`blkid`を確認してください。
