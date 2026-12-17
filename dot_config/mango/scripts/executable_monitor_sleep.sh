#!/bin/bash
# monitor_sleep.sh — 切换光标所在显示器的电源 (monitor 模式 s 键)
set -u
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

mon="$(mmsg get cursorpos 2>/dev/null | jq -r '.monitor // empty')"
[ -z "$mon" ] && mon="eDP-1"
if mmsg dispatch sleep_toggle_monitor,"$mon" >/dev/null 2>&1; then
    notify-send -a "mango" "显示器电源" "$mon 已切换" -t 1500 2>/dev/null
else
    notify-send -u critical -a "mango" "显示器电源" "$mon 切换失败" -t 2000 2>/dev/null
fi
