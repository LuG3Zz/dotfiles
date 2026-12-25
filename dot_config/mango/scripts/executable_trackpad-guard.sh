#!/bin/bash
# trackpad-guard.sh — 智能触摸板开关 (ThinkPad 修正版)
# 全局 trackpad_send_events_mode=2 的坑: 小红点(TPPS/2 Elan TrackPoint)和 keyd 虚拟指针
# 都被 libinput 当成"外接鼠标" → 触摸板永禁。
# 本守护把"真实外接鼠标"定义为: 带 pointer 类型且
#   - types 不含 trackpad (排除触摸板本体, 它是 ['trackpad','pointer'])
#   - name 不含 trackpoint/virtual (排除小红点与 keyd 虚拟设备)
# 检测到时写运行态 device-rules.conf 禁用触摸板, 拔掉恢复; mango auto_reload 生效
# 用法: trackpad-guard.sh [--daemon]
set -u
OUT="$HOME/.config/mango/runtime/device-rules.conf"
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

eval_state() {
    mmsg get all-devices 2>/dev/null | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    print("none"); raise SystemExit
ext = 0
for dev in d.get("devices", []):
    types = dev.get("types", [])
    if "pointer" not in types:
        continue
    if "trackpad" in types:
        continue
    n = dev.get("name", "").lower()
    if "trackpoint" in n or "virtual" in n:
        continue
    ext += 1
print("off" if ext else "on")'
}

set_trackpad() {
    printf 'device_rule=type:trackpad,send_events_mode:%s\n' "$1" > "$OUT"
    mmsg dispatch reload_config >/dev/null 2>&1
}

if [ "${1:-}" = "--daemon" ]; then
    last=""
    while :; do
        st="$(eval_state)"
        if [ "$st" != "none" ] && [ "$st" != "$last" ]; then
            [ "$st" = "off" ] && set_trackpad 1 || set_trackpad 0
            last=$st
        fi
        sleep 3
    done
else
    st="$(eval_state)"
    [ "$st" = "off" ] && set_trackpad 1 || set_trackpad 0
fi
