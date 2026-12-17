#!/bin/bash
# monitor-mode.sh — SUPER+m: 进入/退出显示器键位层
# 层内: hjkl 焦点屏 · SHIFT+hjkl 移窗到屏 · s 光标屏电源 · v 虚拟屏 · Esc/m 退出
set -u
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

cur="$(mmsg get keymode 2>/dev/null | jq -r '.keymode // empty')"
if [ "$cur" = "monitor" ]; then
    mmsg dispatch setkeymode,default >/dev/null 2>&1
    notify-send -a "mango" "显示器模式" "已退出" -t 1500 2>/dev/null
else
    mmsg dispatch setkeymode,monitor >/dev/null 2>&1
    notify-send -a "mango" "显示器模式" "hjkl 焦点屏 · SHIFT+hjkl 移窗 · s 电源 · v 虚拟屏 · Esc 退出" -t 3000 2>/dev/null
fi
