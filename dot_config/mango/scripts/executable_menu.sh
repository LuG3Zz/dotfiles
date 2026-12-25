#!/bin/bash
# menu.sh — Mango 总控台 (SUPER+Grave)
# 菜单数据: ~/.config/mango/menu.conf (声明式, 一行一条 label [code])
# 路由表:   本文件 case 块 (sub:* 二级弹窗 / act:* 直接动作)
set -u
FZ_CFG="$HOME/.cache/mango/fz-primary.ini"
FZ_ARGS=()
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG")   # --lines 由条目数动态决定 (重复传参时 fuzzel 取第一个)
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"
CONF="$HOME/.config/mango/menu.conf"
[ -f "$CONF" ] || { notify-send -a "mango" "总控台" "menu.conf 缺失" -t 2000 2>/dev/null; exit 1; }

list="$(grep -vE '^\s*#|^\s*$' "$CONF")"
[ -z "$list" ] && exit 0
n=$(printf '%s\n' "$list" | grep -c .)
[ "$n" -gt 15 ] && n=15

choice="$(printf '%s\n' "$list" | fuzzel "${FZ_ARGS[@]}" --lines="$n" --dmenu -p "总控台" 2>/dev/null)" || exit 0
[ -z "$choice" ] && exit 0
code="$(printf '%s' "$choice" | sed -n 's/^.*\[\([^]]*\)\]$/\1/p')"
[ -z "$code" ] && exit 0

case "$code" in
    # ── 二级弹窗 ──
    sub:monitor) exec bash ~/.config/mango/scripts/monitor-picker.sh ;;
    sub:scenes)  exec bash ~/.config/mango/scripts/session-scenes.sh menu ;;
    sub:layout)  exec bash ~/.config/mango/scripts/layout-picker.sh ;;
    sub:jump)    exec bash ~/.config/mango/scripts/window-jump.sh ;;
    # ── 直接动作 (新增功能在此加 case) ──
    act:theme)   dms ipc call theme toggle >/dev/null 2>&1 ;;
    act:dnd)     dms ipc call notifications toggleDoNotDisturb >/dev/null 2>&1
                 st=$(dms ipc call notifications getDoNotDisturb 2>/dev/null)
                 [ "$st" = "true" ] && x="已开启" || x="已关闭"
                 notify-send -a "mango" "勿扰模式" "$x" -t 1500 2>/dev/null ;;
    act:color)   dms ipc call color-picker toggle >/dev/null 2>&1 ;;
    act:shot)    mark-shot >/dev/null 2>&1 ;;
    act:record)  exec bash ~/.config/mango/scripts/record_toggle.sh ;;
    act:calendar) exec /usr/bin/dcal ;;
    act:gif) exec bash ~/.config/mango/scripts/gifcut.sh menu ;;
    act:sleep)   mon=$(mmsg get cursorpos 2>/dev/null | jq -r '.monitor // "eDP-1"')
                 mmsg dispatch sleep_monitor,"$mon" >/dev/null 2>&1 ;;

    act:timer) exec bash ~/.config/mango/scripts/timer.sh ;;
    act:resize) mmsg dispatch setkeymode,resize >/dev/null 2>&1
                notify-send -a "mango" "缩放模式" "hjkl/方向键=缩放浮窗 · Esc 退出" -t 2500 2>/dev/null ;;

    act:justtalk) exec bash ~/.config/mango/scripts/justtalk-toggle.sh ;;
    act:update)  exec bash ~/.config/mango/scripts/system-update.sh ;;
    act:power)   dms ipc call powermenu toggle >/dev/null 2>&1 ;;
    *) notify-send -a "mango" "总控台" "未知路由: $code" -t 2000 2>/dev/null ;;
esac
