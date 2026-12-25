#!/bin/bash
# scroller-mode.sh — scroller 双模式切换 (SUPER+SHIFT+C)
# 状态即 ~/.config/mango/scroller-mode.conf 文件本身 (auto_reload 自动生效, 无漂移):
#   niri = 焦点永远居中   fill = 窗口铺满空余 (半半并排)
# mango auto_reload_config 检测到文件变化会自动重载 — 无需手动 reload
set -u
CONF="$HOME/.config/mango/runtime/scroller-mode.conf"
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"
[ -f "$CONF" ] || { echo "scroller_focus_center=1\nscroller_prefer_overspread=0\nscroller_prefer_center=0" > "$CONF"; }

cur=$(grep -oE "scroller_focus_center=[01]" "$CONF" | cut -d= -f2)
if [ "$cur" = "1" ]; then
    sed -i 's/^scroller_focus_center=.*/scroller_focus_center=0/; s/^scroller_prefer_overspread=.*/scroller_prefer_overspread=1/' "$CONF"
    notify-send -a "mango" "scroller 模式" "填满铺开 — 窗口并排占满 (再按切回居中)" -t 1800 2>/dev/null
else
    sed -i 's/^scroller_focus_center=.*/scroller_focus_center=1/; s/^scroller_prefer_overspread=.*/scroller_prefer_overspread=0/' "$CONF"
    notify-send -a "mango" "scroller 模式" "niri 居中 — 焦点永远正中 (再按切回铺满)" -t 1800 2>/dev/null
fi
