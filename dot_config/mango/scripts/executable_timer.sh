#!/bin/bash
# timer.sh — 学习/练习计时器 (总控台)
# fuzzel 输入分钟数 (可自填) → 后台倒计时 → 结束通知
# 并发计时器互不干扰; 输错时长只能等它自然结束 (无取消, v1)
set -u
FZ_CFG="$HOME/.cache/mango/fz-tertiary.ini"
FZ_ARGS=()
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG" --lines=4)
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

minutes="$(printf '25\n30\n45\n' | fuzzel "${FZ_ARGS[@]}" --dmenu -p "计时(分钟,可自填)" 2>/dev/null)" || exit 0
[ -z "$minutes" ] && exit 0
case "$minutes" in
    ''|*[!0-9]*) notify-send -a "mango" "计时器" "无效输入: $minutes" -t 2000 2>/dev/null; exit 1 ;;
esac
[ "$minutes" -lt 1 ] || [ "$minutes" -gt 600 ] && { notify-send -a "mango" "计时器" "范围 1-600 分钟" -t 2000 2>/dev/null; exit 1; }

notify-send -a "mango" "计时开始" "$minutes 分钟" -t 2000 2>/dev/null
nohup bash -c "sleep $((minutes * 60)); notify-send -u critical -a 'mango' '⏰ 时间到' '${minutes} 分钟计时结束' -t 0 2>/dev/null" >/dev/null 2>&1 &
disown
