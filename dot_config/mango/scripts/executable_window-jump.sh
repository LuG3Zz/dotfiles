#!/bin/bash
# window-jump.sh — SUPER+ALT+W: 窗口跳转器
# fuzzel 列出所有标签/屏幕的窗口, 回车 focusid 直跳 (实测连视图一起切)
# scratchpad 不列出 — SUPER+E/S/SHIFT+E 随时可召唤
set -u
FZ_CFG="$HOME/.cache/mango/fuzzel-theme.ini"
FZ_ARGS=()
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG")

[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

# jq 程序独立成变量, 避免 $() 内多层引号嵌套出错
jq_prog='
  .clients[]
  | select(.is_scratchpad == false and .is_namedscratchpad == false)
  | (if .is_minimized == true then "[最小化]"
     elif (.tags | length) > 0 then "[T" + ((.tags | join(","))) + "]"
     else "[浮动]" end)
    + " " + (.title | .[0:70])
    + "  ·  " + (.appid // "?")
    + "  [id:\(.id)]"'

list="$(mmsg get all-clients 2>/dev/null | jq -r "$jq_prog")"
[ -z "$list" ] && { notify-send -a "mango" "窗口跳转" "没有窗口" -t 1200 2>/dev/null; exit 0; }

choice="$(printf '%s\n' "$list" | fuzzel "${FZ_ARGS[@]}" --dmenu -p "跳转" 2>/dev/null)" || exit 0
[ -z "$choice" ] && exit 0

id="$(printf '%s' "$choice" | sed -n 's/^.*\[id:\([0-9]*\)\]$/\1/p')"
[ -z "$id" ] && exit 0
mmsg dispatch focusid,client,"$id" >/dev/null 2>&1
