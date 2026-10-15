if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
  exec startx
fi


# Added by Antigravity CLI installer
export PATH="/home/hito/.local/bin:$PATH"
