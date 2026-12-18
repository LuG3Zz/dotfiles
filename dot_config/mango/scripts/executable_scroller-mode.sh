#!/bin/bash
# scroller-mode.sh — scroller 双模式切换 (SUPER+SHIFT+C)
#   niri  : 焦点永远居中, 两侧胶卷滚动 (tag.conf 持久默认)
#   fill  : 窗口铺满空余, 半半并排填满屏幕
# 实现: setoption 运行时切换 (不落盘), state 文件跟踪当前模式
# 注意: 配置重载后运行时会回到持久默认 (niri), 若 state=fill 按第一次会重新对齐, 再按一次进 fill
set -u
STATE="$HOME/.cache/mango-scroller-mode"
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

cur="$(cat "$STATE" 2>/dev/null || echo niri)"
if [ "$cur" = "niri" ]; then
    mmsg dispatch setoption,scroller_focus_center,0 >/dev/null 2>&1
    mmsg dispatch setoption,scroller_prefer_overspread,1 >/dev/null 2>&1
    echo fill > "$STATE"
    notify-send -a "mango" "scroller 模式" "填满铺开 — 窗口并排占满 (再按切回居中)" -t 1800 2>/dev/null
else
    mmsg dispatch setoption,scroller_focus_center,1 >/dev/null 2>&1
    mmsg dispatch setoption,scroller_prefer_overspread,0 >/dev/null 2>&1
    echo niri > "$STATE"
    notify-send -a "mango" "scroller 模式" "niri 居中 — 焦点永远正中 (再按切回铺满)" -t 1800 2>/dev/null
fi
