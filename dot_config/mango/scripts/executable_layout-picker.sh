#!/bin/bash
# layout-picker.sh — 布局可视化选择器 (SUPER+ALT+Tab)
# fuzzel 弹窗: 中文标签 [技术名], Enter 应用; Esc 取消不动
set -u
FZ_CFG="$HOME/.cache/mango/fz-primary.ini"
FZ_ARGS=(--lines=15)
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG")

[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

list="平铺 (主从) [tile]
滚动 (横排) [scroller]
堆叠 (标签页) [monocle]
网格 [grid]
二分树 [dwindle]
牌组 [deck]
居中主列 [center_tile]
右侧主列 [right_tile]
均匀 [fair]
纵向滚动 [vertical_scroller]
纵向平铺 [vertical_tile]
纵向网格 [vertical_grid]
纵向牌组 [vertical_deck]
纵向均匀 [vertical_fair]
⟳ 重置全部 (tag.conf 策略) [__reset__]"

choice="$(printf '%s\n' "$list" | fuzzel "${FZ_ARGS[@]}" --dmenu -p "布局" 2>/dev/null)" || exit 0
[ -z "$choice" ] && exit 0
layout="$(printf '%s' "$choice" | sed -n 's/^.*\[\([^]]*\)\]$/\1/p')"
[ -z "$layout" ] && exit 0
name="$(printf '%s' "$choice" | sed 's/ \[[^]]*\]$//')"

if [ "$layout" = "__reset__" ]; then
    exec bash ~/.config/mango/scripts/reset-layouts.sh
fi

mmsg dispatch setlayout,"$layout" >/dev/null 2>&1
notify-send -a "mango" "布局" "$name ($layout)" -t 1500 2>/dev/null
