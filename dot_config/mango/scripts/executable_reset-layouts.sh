#!/bin/bash
# reset-layouts.sh — 有窗口的 tag 布局重置回 tag.conf 策略 (动态解析)
# 关键认知 (实测): view 到空 tag 会被自动隐藏, setlayout 会落回原 tag —— 因此空 tag
# 无法被误设布局、也就不会漂移; 需要重置的只有 client_count>0 的 tag。
# 特殊区 (tag 0) 不上报 is_active, 走尽力而为路径。
set -u
CONF="$HOME/.config/mango/tag.conf"
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

orig="$(mmsg get all-tags 2>/dev/null | jq -r '.all_tags[].tags[] | select(.is_active==true) | .index' | head -1)"
[ -z "$orig" ] && orig=1

declare -A POLICY
while IFS= read -r line; do
    id="$(printf '%s' "$line" | grep -o 'id:[0-9]' | head -1 | cut -d: -f2)"
    lay="$(printf '%s' "$line" | grep -o 'layout_name:[a-z_]*' | head -1 | cut -d: -f2)"
    [ -n "$id" ] && [ -n "$lay" ] && POLICY[$id]="$lay"
done < <(grep '^tag_rule=' "$CONF")

wait_active() {
    local idx=$1 n a
    for n in $(seq 1 40); do
        a="$(mmsg get all-tags 2>/dev/null | jq -r --argjson i "$idx" \
            '.all_tags[].tags[] | select(.is_active==true and .index==$i) | .index' | head -1)"
        [ "$a" = "$idx" ] && return 0
        sleep 0.05
    done
    return 1
}

# 只重置有窗口的 tag (空 tag 不会漂移)
TAGS="$(mmsg get all-tags 2>/dev/null | jq -r '.all_tags[].tags[] | select(.client_count>0) | .index' | sort -n | tr '\n' ' ')"
for i in $TAGS; do
    lay="${POLICY[$i]:-tile}"
    mmsg dispatch view,$i,0 >/dev/null 2>&1
    if wait_active "$i"; then
        sleep 0.15
    else
        # 特殊区等不上报 active 的 tag: 固定间隔尽力而为
        sleep 0.3
    fi
    mmsg dispatch setlayout,"$lay" >/dev/null 2>&1
    sleep 0.15
done
mmsg dispatch view,"$orig",0 >/dev/null 2>&1
notify-send -a "mango" "布局重置" "有窗口的 tag 已按 tag.conf 策略恢复" -t 1500 2>/dev/null
