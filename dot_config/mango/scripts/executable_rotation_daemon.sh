#!/bin/bash
# rotation_daemon.sh — X13 Yoga 屏幕翻转自动旋转
#   --watch (默认): 监听 iio-sensor-proxy 翻转事件 → 改 rotation.conf → mango 热重载
#   --cycle       : 手动循环旋转 normal → left → upside_down → right
# 原理: mango 无旋转调度器, 但 reload_config 会重放 monitor_rule;
#       本守护只重写 ~/.config/mango/rotation.conf (非 chezmoi 管理的运行态文件)。
# 触摸屏/手写笔随输出 transform 自动跟随, 无需额外处理。

set -u
CONF="$HOME/.config/mango/runtime/rotation.conf"
BASE="$HOME/.config/mango/monitor.conf"
NAME="eDP-1"

# 无加速度计的机器直接退出 (借到别的设备也不误事)
grep -qs accel /sys/bus/iio/devices/iio:device*/name 2>/dev/null || exit 0

[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

# rr 数值 (0/90/180/270); 值未变则静默跳过; 开机首次对齐不提示
set_rr() {
	local rr="$1" quiet="${2:-}"
	local state="$HOME/.cache/mango-rotation.state"
	[ -f "$state" ] && [ "$(cat "$state" 2>/dev/null)" = "$rr" ] && return 0
	local line
	line="$(grep "^monitor_rule=name:$NAME," "$BASE" | head -1)"
	[ -z "$line" ] && return 1
	line="$(printf '%s' "$line" | sed -E "s/(,rr:)[0-9]+/\\1${rr}/")"
	echo "$line" >"$CONF"
	mmsg dispatch reload_config >/dev/null 2>&1
	mkdir -p "$(dirname "$state")"
	echo "$rr" >"$state"
	[ "$quiet" = "quiet" ] || notify-send -a "mango" "屏幕旋转" "$NAME → rr:$rr" -t 2000 2>/dev/null
}

# 当前 transform (mmsg 返回 normal/left/upside_down/right 等)
current_transform() {
	mmsg get all-monitors 2>/dev/null | jq -r --arg n "$NAME" '.monitors[] | select(.name == $n) | .transform' 2>/dev/null
}

if [ "${1:-}" = "--cycle" ]; then
	# rr 是枚举索引: 0=normal 1=90 2=180 3=270 (4+=flipped 系, 会镜像!)
	case "$(current_transform)" in
	90 | 1) set_rr 2 ;;
	180 | 2) set_rr 3 ;;
	270 | 3) set_rr 0 ;;
	*) set_rr 1 ;;
	esac
	exit 0
fi

# ── 守护模式 ──
# 首个事件 = 开机对齐, 静默处理不弹通知
FIRST=1
monitor-sensor 2>/dev/null | while read -r line; do
	Q=""; [ "$FIRST" = 1 ] && Q=quiet
	case "$line" in
	*"orientation changed: normal"*) set_rr 0 "$Q" ;;
	*"orientation changed: left-up"*) set_rr 1 "$Q" ;;
	*"orientation changed: bottom-up"*) set_rr 2 "$Q" ;;
	*"orientation changed: right-up"*) set_rr 3 "$Q" ;;
	esac
	FIRST=0
done
