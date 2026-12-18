#!/bin/bash
# window-jump.sh — SUPER+ALT+W: 窗口跳转器
# fuzzel 列出所有标签/屏幕的窗口, 回车 focusid 直跳 (实测连视图一起切)
# scratchpad 不列出 — SUPER+E/S/SHIFT+E 随时可召唤
set -u
FZ_CFG="$HOME/.cache/mango/fz-neutral.ini"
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

list="$(mmsg get all-clients 2>/dev/null | python3 -c '
import json, sys
d = json.load(sys.stdin)
cs = [c for c in d.get("clients", [])
      if not c.get("is_scratchpad") and not c.get("is_namedscratchpad")]
cs.sort(key=lambda c: (not c.get("is_focused"), c.get("id", 0)))
def pad(s, n):
    s = s or ""
    w = sum(2 if ord(ch) > 0x2E80 else 1 for ch in s)
    return s + " " * max(0, n - w) if len(s) <= n else s[:n-1] + "…"
for c in cs:
    tags = c.get("tags") or []
    if c.get("is_minimized"):
        badge = "[最小化]"
    elif tags:
        badge = "[T" + ",".join(map(str, tags)) + "]"
    else:
        badge = "[浮动]"
    mark = "◉" if c.get("is_focused") else " "
    title = (c.get("title") or "")
    title = title[:51] + "…" if len(title) > 52 else title
    appid = c.get("appid") or "?"
    cid = c.get("id")
    print(f"{mark} {badge:<10} {pad(title, 54)} · {appid[:18]} [id:{cid}]")')"
[ -z "$list" ] && { notify-send -a "mango" "窗口跳转" "没有窗口" -t 1200 2>/dev/null; exit 0; }
# fuzzel 的 lines=0 是"显示0行"而非自适应, 按条目数动态传 --lines
N_LINES=$(printf '%s\n' "$list" | grep -c .)

choice="$(printf '%s\n' "$list" | fuzzel "${FZ_ARGS[@]}" --lines="$N_LINES" --dmenu -p "跳转" 2>/dev/null)" || exit 0
[ -z "$choice" ] && exit 0

id="$(printf '%s' "$choice" | sed -n 's/^.*\[id:\([0-9]*\)\]$/\1/p')"
[ -z "$id" ] && exit 0
mmsg dispatch focusid,client,"$id" >/dev/null 2>&1
