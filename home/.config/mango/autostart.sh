#!/bin/sh
# Mango session startup - minimal replacement for Noctalia
# Started from ~/.config/mango/config.conf:
#   exec_once = /home/atheeq/.config/mango/autostart.sh

# Notifications
dunst &

# Status bar
mangobar &

# Wallpaper (solid color; use "swaybg -i /path/to/image" instead)
swaybg -c '#1a1b26' &

# PolicyKit authentication agent
lxpolkit &

# Clipboard history
wl-paste --type text --watch cliphist store &
wl-paste --type image --watch cliphist store &

# MPRIS/media-key bridge
mpris-proxy &

# OSD pipe for wob
[ -p /tmp/wobpipe ] || mkfifo /tmp/wobpipe
tail -f /tmp/wobpipe | wob &

# Night light: add your coordinates, or delete this line
# wlsunset -l <latitude> -L <longitude> &

# Idle: dim after 5 minutes, restore on input
swayidle -w \
  timeout 300 'brightnessctl -s set 10%' \
  resume 'brightnessctl -r' &
