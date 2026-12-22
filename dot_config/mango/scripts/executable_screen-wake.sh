#!/bin/bash
# screen-wake.sh — Super 单击唤醒显示器 (熄屏方案 A 的唤醒键)
# mango sleep_monitor 熄屏后输入不自动唤醒 (实测), 键绑定在合成器里屏幕黑着也触发
# date 追加到日志供调试 bind 是否触发 (零轮转, 文件小)
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"
date '+%F %T wake' >> "$HOME/.cache/mango-screenwake.log"
mmsg get all-monitors 2>/dev/null | jq -r '.monitors[].name' 2>/dev/null | while read -r mon; do
    [ -n "$mon" ] && mmsg dispatch wakeup_monitor,"$mon" >/dev/null 2>&1
done
