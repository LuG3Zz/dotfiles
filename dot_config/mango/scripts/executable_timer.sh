#!/bin/bash
# timer.sh — 学习/练习计时器 (总控台) + island live activity
# fuzzel 输入分钟数 → island 顶部常驻倒计时 (进度条+剩余时间, 5s 刷新)
# 新计时自动替换旧计时; cancel = 杀循环 + 清空活动
# 坑位记录:
#   1. IPC 发布的 persistent 活动自带 8h TTL, 扛重登 — cancel 必须显式 remove
#   2. 后台循环靠 state 文件对账: 文件消失=被取消 (退出+移除活动), tid 变了=被替换 (退出)
#   3. 时序: parent 先写 state 再启动循环, 循环启动后 parent 补写循环 pid
set -u
FZ_CFG="$HOME/.cache/mango/fz-tertiary.ini"
FZ_ARGS=()
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG" --lines=4)
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"
STATE="$HOME/.cache/mango-timer.state"
SRC="mango-timer"

mk_payload() {  # $1=title $2=subtitle $3=progress $4=persistent(1/0)
    python3 - "$1" "$2" "$3" "$4" <<'PY'
import json, sys
p = {"title": sys.argv[1], "subtitle": sys.argv[2],
     "progress": float(sys.argv[3]), "persistent": sys.argv[4] == "1",
     "icon": "hourglass-top", "clickActivity": "controlcenter",
     "announce": False}   # island 静默显示, 不自动展开 (开始确认由 notify 负责)
if p["persistent"] is False:
    p["duration"] = 8000
print(json.dumps(p, ensure_ascii=False))
PY
}
pub() { printf '%s' "$1" | dms ipc call islandActivity publish "$SRC" "${2:-primary}" - >/dev/null 2>&1; }

if [ "${1:-}" = "cancel" ]; then
    if [ -f "$STATE" ]; then
        read -r _ _ loop_pid _ <"$STATE" 2>/dev/null
        # 防误杀: pid 复用护栏 — 只杀确证是计时器循环的进程
        if [ -n "${loop_pid:-}" ] && grep -qs "executable_timer" /proc/$loop_pid/cmdline 2>/dev/null; then
            kill "$loop_pid" 2>/dev/null
        fi
    fi
    dms ipc call islandActivity clear "$SRC" >/dev/null 2>&1
    dms ipc call islandActivity remove "$SRC" primary >/dev/null 2>&1
    rm -f "$STATE"
    notify-send -a "mango" "计时器" "已取消" -t 1500 2>/dev/null
    exit 0
fi

minutes="$(printf '25\n30\n45\n' | fuzzel "${FZ_ARGS[@]}" --dmenu -p "计时(分钟,可自填)" 2>/dev/null)" || exit 0
[ -z "$minutes" ] && exit 0
case "$minutes" in ''|*[!0-9]*)
    notify-send -a "mango" "计时器" "无效输入: $minutes" -t 2000 2>/dev/null; exit 1 ;;
esac
[ "$minutes" -lt 1 ] || [ "$minutes" -gt 600 ] && { notify-send -a "mango" "计时器" "范围 1-600 分钟" -t 2000 2>/dev/null; exit 1; }

total=$((minutes * 60))
TID="$(date +%s)"
end=$((TID + total))
echo "$TID $end" > "$STATE"          # 先写 state (循环启动前就位)

(
    sleep 0.5                          # 等 parent 补写循环 pid
    while :; do
        [ ! -f "$STATE" ] && { dms ipc call islandActivity remove "$SRC" "$TID" >/dev/null 2>&1; exit 0; }
        read -r cur_tid _ <"$STATE" 2>/dev/null
        [ "$cur_tid" != "$TID" ] && { dms ipc call islandActivity remove "$SRC" "$TID" >/dev/null 2>&1; exit 0; }
        now=$(date +%s)
        remain=$((end - now))
        [ "$remain" -le 0 ] && break
        prog=$(awk "BEGIN{printf \"%.3f\", 1-$remain/$total}")
        filled=$(awk "BEGIN{printf \"%d\", (1-$remain/$total)*10+0.5}")
        bar=$(printf '●%.0s' $(seq 1 $filled 2>/dev/null) 2>/dev/null)
        bar="$bar$(printf '○%.0s' $(seq 1 $((10-filled)) 2>/dev/null) 2>/dev/null)"
        pub "$(mk_payload "⏱ $minutes 分钟" "$bar $(printf '%02d:%02d' $((remain/60)) $((remain%60)))" "$prog" 1)"
        sleep 5
    done
    pub "$(mk_payload "⏰ 时间到" "$minutes 分钟计时结束" 1 0)"
    notify-send -u critical -a "mango" "⏰ 时间到" "$minutes 分钟计时结束" -t 10000 2>/dev/null
    sleep 9
    dms ipc call islandActivity remove "$SRC" "$TID" >/dev/null 2>&1
) >/dev/null 2>&1 &
echo "$TID $end $!" >> "$STATE"      # 补写循环 pid 供 cancel 击杀
notify-send -a "mango" "计时开始" "$minutes 分钟" -t 2000 2>/dev/null
