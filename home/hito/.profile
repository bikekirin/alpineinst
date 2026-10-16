export LANG=ja_JP.UTF-8
export LC_ALL=ja_JP.UTF-8

if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
  exec startx
fi


# Added by Antigravity CLI installer
export PATH="/home/hito/.local/bin:$PATH"
