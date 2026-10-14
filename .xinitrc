export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
export XMODIFIERS=@im=fcitx
export LANG=ja_JP.UTF-8

exec dbus-run-session -- sh -c "fcitx5 -d & exec icewm-session"
