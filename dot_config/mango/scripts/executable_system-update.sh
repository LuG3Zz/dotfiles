#!/bin/bash
# system-update.sh — 系统更新 (总控台: 检查 → 确认 → 终端执行 paru -Syu)
# 流程: checkupdates 数量 → fuzzel 确认 → alacritty 拉起终端跑 paru -Syu (sudo 密码在终端输)
set -u
FZ_CFG="$HOME/.cache/mango/fz-tertiary.ini"
FZ_ARGS=()
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG" --lines=6)
updates="$(checkupdates 2>/dev/null)"
n=$(printf '%s\n' "$updates" | grep -c .)
if [ "$n" -eq 0 ]; then
    notify-send -a "mango" "系统更新" "已是最新, 无需更新" -t 2000 2>/dev/null
    exit 0
fi
notify-send -a "mango" "系统更新" "发现 $n 个可更新包" -t 2000 2>/dev/null

choice="$(printf '%s\n' "$updates" | head -20 | fuzzel "${FZ_ARGS[@]}" --dmenu -p "($n 个更新) 回车执行" 2>/dev/null)" || { notify-send -a "mango" "系统更新" "已取消" -t 1200 2>/dev/null; exit 0; }
[ -z "$choice" ] && { notify-send -a "mango" "系统更新" "已取消" -t 1200 2>/dev/null; exit 0; }

# 终端执行 (密码在终端输, 进度可见; 完成后停留查看)
exec alacritty --class sysupdate -t "系统更新" -e bash -c 'paru -Syu; echo; echo "== 完成, 按 Enter 关闭 =="; read -r'
