#!/bin/bash
# monitor.sh — SUPER+P: eDP-1 内屏电源开关
# 0.19 原生 sleep/wakeup IPC 取代 wlr-randr+jq (不动输出几何, 只切电源)
set -u
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

if mmsg dispatch sleep_toggle_monitor,eDP-1 >/dev/null 2>&1; then
    notify-send -a "mango" "内屏电源" "eDP-1 已切换 · SUPER+P 再按一次恢复" -t 2000
else
    notify-send -u critical -a "mango" "内屏电源" "sleep_toggle_monitor 调用失败" -t 2000
fi
