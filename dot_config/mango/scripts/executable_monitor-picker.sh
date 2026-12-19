#!/bin/bash
# monitor-picker.sh — 显示器操作弹窗 (SUPER+m)
# fuzzel 菜单: 焦点跨屏 / 送窗跨屏 / 光标屏电源 / 虚拟显示器; Esc 取消
set -u
FZ_CFG="$HOME/.cache/mango/fz-secondary.ini"
FZ_ARGS=(--lines=10)
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG")
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

list="焦点到上屏 [focusmon:up]
焦点到下屏 [focusmon:down]
焦点到左屏 [focusmon:left]
焦点到右屏 [focusmon:right]
窗口送到上屏 [tagmon:up]
窗口送到下屏 [tagmon:down]
窗口送到左屏 [tagmon:left]
窗口送到右屏 [tagmon:right]
光标所在屏电源开关 [sleep]
虚拟显示器 (Sunshine) [virmon]"

choice="$(printf '%s\n' "$list" | fuzzel "${FZ_ARGS[@]}" --dmenu -p "🖥 显示器" 2>/dev/null)" || exit 0
[ -z "$choice" ] && exit 0
code="$(printf '%s' "$choice" | sed -n 's/^.*\[\([^]]*\)\]$/\1/p')"
[ -z "$code" ] && exit 0

case "$code" in
    sleep)  exec bash ~/.config/mango/scripts/monitor_sleep.sh ;;
    virmon) exec bash ~/.config/mango/scripts/virmon.sh ;;
    focusmon:*|tagmon:*)
        mmsg dispatch "${code/:/,}" >/dev/null 2>&1
        ;;
esac
