#!/bin/bash
# session-scenes.sh — 命名布局场景 (增删查改)
#   save          采集当前窗口/标签/布局 → fuzzel 输入场景名保存 (同名覆盖)
#   menu          场景弹窗: 选场景=恢复 / 删除 / 重命名
#   restore <名>   恢复场景: 布局回放 + 已存活窗口打回 + 消失窗口按 cmdline 重放
# 快照含 /proc/<pid>/cmdline 与 cwd, 重放原样重launch; scratchpad/桌宠/无名窗不采集
set -u
DIR="$HOME/.local/state/mango/scenes"
FZ_CFG="$HOME/.cache/mango/fz-tertiary.ini"
FZ_ARGS=()
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG")
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"
mkdir -p "$DIR"

fz() { fuzzel "${FZ_ARGS[@]}" --lines=10 --dmenu "$@" 2>/dev/null; }

# ── 采集当前会话 → 场景文件 ──
capture() {  # $1 = 场景名
    python3 - "$1" "$DIR" <<'PY'
import json, os, sys, subprocess
name, ddir = sys.argv[1], sys.argv[2]
sig = os.environ.get("MANGO_INSTANCE_SIGNATURE", "")
env = dict(os.environ)
def mmsg(*args):
    r = subprocess.run(["mmsg", *args], capture_output=True, text=True, env=env)
    return json.loads(r.stdout) if r.stdout.strip() else {}
clients = mmsg("get", "all-clients").get("clients", [])
tags = mmsg("get", "all-tags").get("all_tags", [])
layouts = {}
for m in tags:
    for t in m.get("tags", []):
        layouts.setdefault(m["monitor"], {})[str(t["index"])] = t["layout"]
wins = []
for c in clients:
    if c.get("is_scratchpad") or c.get("is_namedscratchpad"):
        continue
    appid, title = c.get("appid") or "", c.get("title") or ""
    if not appid and not title:
        continue
    pid = c.get("pid")
    cmd = cwd = None
    if pid:
        try: cmd = open(f"/proc/{pid}/cmdline", "rb").read().decode(errors="replace").replace("\0", " ").strip()
        except Exception: pass
        try: cwd = os.readlink(f"/proc/{pid}/cwd")
        except Exception: pass
    wins.append({"appid": appid, "title": title[:80], "cmd": cmd, "cwd": cwd,
                 "tags": c.get("tags", []), "monitor": c.get("monitor"),
                 "floating": c.get("is_floating", False),
                 "fullscreen": c.get("is_fullscreen", False)})
scene = {"version": 1, "name": name, "windows": wins, "layouts": layouts}
os.makedirs(ddir, exist_ok=True)
json.dump(scene, open(os.path.join(ddir, f"{name}.json"), "w"), ensure_ascii=False, indent=1)
print(len(wins))
PY
}

# ── 恢复: 生成计划并执行 ──
restore() {  # $1 = 场景名
    local f="$DIR/$1.json"
    [ -f "$f" ] || { notify-send -a "mango" "场景恢复" "场景不存在: $1" -t 2000 2>/dev/null; return 1; }
    local plan claimed
    plan=$(mktemp /tmp/session-plan.XXXX) claimed=$(mktemp /tmp/session-claimed.XXXX)
    python3 - "$f" "$plan" <<'PY'
import json, os, sys
scene = json.load(open(sys.argv[1]))
sig = os.environ.get("MANGO_INSTANCE_SIGNATURE", "")
import subprocess
r = subprocess.run(["mmsg", "get", "all-clients"], capture_output=True, text=True, env=os.environ)
live = json.loads(r.stdout).get("clients", [])
SYM = {"S": "scroller", "T": "tile", "M": "monocle", "G": "grid", "D": "dwindle"}
ops = []
# 1) 布局 (未知符号跳过保持现状)
for mon, tl in scene.get("layouts", {}).items():
    for idx, sym in tl.items():
        if sym in SYM:
            ops.append({"op": "layout", "tag": int(idx), "layout": SYM[sym]})
# 2) 窗口: 先匹配已存活, 其余生成
claimed = set()
for w in scene.get("windows", []):
    hit = None
    for c in live:
        cid = str(c["id"])
        if cid in claimed: continue
        if (c.get("appid") or "") == w["appid"] and w["appid"]:
            hit = cid; break
    if hit:
        claimed.add(hit)
        ops.append({"op": "tag", "id": int(hit), "tags": w["tags"], "monitor": w.get("monitor"),
                    "floating": w["floating"], "fullscreen": w["fullscreen"]})
    elif w.get("cmd"):
        ops.append({"op": "spawn", "cmd": w["cmd"], "cwd": w.get("cwd"),
                    "appid": w["appid"], "tags": w["tags"], "monitor": w.get("monitor"),
                    "floating": w["floating"], "fullscreen": w["fullscreen"]})
    else:
        ops.append({"op": "skip", "appid": w["appid"]})
with open(sys.argv[2], "w") as f:
    for o in ops:
        f.write(json.dumps(o, ensure_ascii=False) + "\n")
PY
    # 执行计划
    spawn_fail=0
    while IFS= read -r op; do
        o="$(printf '%s' "$op" | jq -c .)"
        case "$(printf '%s' "$op" | jq -r .op)" in
          layout)
            tg=$(jq -r .tag <<<"$o"); lay=$(jq -r .layout <<<"$o")
            mmsg dispatch view,"$tg",0 >/dev/null 2>&1
            for n in $(seq 1 30); do
                a=$(mmsg get all-tags 2>/dev/null | jq -r --argjson i "$tg" '.all_tags[].tags[] | select(.is_active==true and .index==$i) | .index' | head -1)
                [ "$a" = "$tg" ] && break; sleep 0.05
            done
            mmsg dispatch setlayout,"$lay" >/dev/null 2>&1
            sleep 0.1
            ;;
          tag)
            cid=$(jq -r .id <<<"$o"); tgs=$(jq -r '.tags | join("|")' <<<"$o")
            # 必须带 client 定向, 否则打到焦点窗口
            [ -n "$tgs" ] && mmsg dispatch tag,"$tgs" client,"$cid" >/dev/null 2>&1
            # 多屏位置还原: 快照屏存在且窗口当前不在该屏 → tagmon 送过去
            mon=$(jq -r '.monitor // ""' <<<"$o")
            if [ -n "$mon" ]; then
              mexists=$(mmsg get all-monitors 2>/dev/null | jq -r --arg m "$mon" '.monitors[] | select(.name==$m) | .name' | head -1)
              curmon=$(mmsg get all-clients 2>/dev/null | jq -r --argjson i "$cid" '.clients[] | select(.id==$i) | .monitor' | head -1)
              if [ -n "$mexists" ] && [ "$curmon" != "$mon" ]; then
                mmsg dispatch tagmon,"$mon" client,"$cid" >/dev/null 2>&1
              fi
            fi
            fl=$(jq -r .floating <<<"$o"); fu=$(jq -r .fullscreen <<<"$o")
            cur=$(mmsg get all-clients | jq -r --argjson i "$cid" '.clients[] | select(.id==$i) | .is_floating')
            [ "$fl" = "true" ] && [ "$cur" != "true" ] && mmsg dispatch togglefloating client,"$cid" >/dev/null 2>&1
            [ "$fu" = "true" ] && mmsg dispatch togglefullscreen client,"$cid" >/dev/null 2>&1
            ;;
          spawn)
            cmd=$(jq -r .cmd <<<"$o"); cwd=$(jq -r '.cwd // "."' <<<"$o")
            appid=$(jq -r .appid <<<"$o"); tgs=$(jq -r '.tags | join("|")' <<<"$o")
            ( cd "$cwd" 2>/dev/null && setsid bash -c "$cmd" >/dev/null 2>&1 & ) 
            hit=""
            for n in $(seq 1 50); do
                hit=$(mmsg get all-clients 2>/dev/null | jq -r --arg a "$appid" --slurpfile cl "$claimed" '
                  .clients[] | select(.appid==$a) | .id' 2>/dev/null \
                  | while read -r id; do grep -qs "^${id}$" "$claimed" || { echo "$id"; break; }; done | head -1)
                [ -n "$hit" ] && break
                sleep 0.3
            done
            if [ -n "$hit" ]; then
                echo "$hit" >>"$claimed"
                [ -n "$tgs" ] && mmsg dispatch tag,"$tgs" client,"$hit" >/dev/null 2>&1
                mon=$(jq -r '.monitor // ""' <<<"$o")
                if [ -n "$mon" ]; then
                  mexists=$(mmsg get all-monitors 2>/dev/null | jq -r --arg m "$mon" '.monitors[] | select(.name==$m) | .name' | head -1)
                  curmon=$(mmsg get all-clients 2>/dev/null | jq -r --argjson i "$hit" '.clients[] | select(.id==$i) | .monitor' | head -1)
                  if [ -n "$mexists" ] && [ "$curmon" != "$mon" ]; then
                    mmsg dispatch tagmon,"$mon" client,"$hit" >/dev/null 2>&1
                  fi
                fi
            else
                spawn_fail=$((spawn_fail+1))
            fi
            ;;
          skip) : ;;
        esac
    done <"$plan"
    rm -f "$plan" "$claimed"
    [ "$spawn_fail" -gt 0 ] && notify-send -a "mango" "场景恢复" "完成 (跳过 $spawn_fail 个未能启动)" -t 2500 2>/dev/null \
        || notify-send -a "mango" "场景恢复" "完成" -t 1500 2>/dev/null
}

# ── 场景管理动作 ──
scenes() { ls "$DIR" 2>/dev/null | sed 's/\.json$//' | sort; }

do_save() {
    local name existing
    existing=$(scenes)
    name=$(printf '%s\n' $existing | fz -p "场景名 (回车保存/同名覆盖)") || return 0
    [ -z "$name" ] && return 0
    name="${name//\//-}"
    local n
    n=$(capture "$name")
    notify-send -a "mango" "场景已保存" "$name · $n 个窗口" -t 1800 2>/dev/null
}

do_delete() {
    local name
    name=$(scenes | fz -p "删除哪个场景") || return 0
    [ -z "$name" ] && return 0
    local ok
    ok=$(printf 'Y\n' | fz -p "确认删除『$name』? 输入 Y") || return 0
    [ "$ok" = "Y" ] && { rm -f "$DIR/$name.json"; notify-send -a "mango" "场景删除" "$name" -t 1500 2>/dev/null; }
}

do_rename() {
    local name new
    name=$(scenes | fz -p "重命名哪个场景") || return 0
    [ -z "$name" ] && return 0
    new=$(fz -p "新名字: $name") || return 0
    [ -z "$new" ] || [ "$new" = "$name" ] && return 0
    new="${new//\//-}"
    mv "$DIR/$name.json" "$DIR/$new.json"
    notify-send -a "mango" "场景重命名" "$name → $new" -t 1500 2>/dev/null
}

do_menu() {
    local menu items=()
    while IFS= read -r s; do
        [ -n "$s" ] && items+=("⟳ 恢复: $s [restore:$s]")
    done < <(scenes)
    items+=("✕ 删除场景 [del]" "✎ 重命名场景 [ren]")
    menu=$(printf '%s\n' "${items[@]}" | fz -p "布局场景") || return 0
    [ -z "$menu" ] && return 0
    local code
    code="$(printf '%s' "$menu" | sed -n 's/^.*\[\([^]]*\)\]$/\1/p')"
    case "$code" in
        restore:*) restore "${code#restore:}" ;;
        del) do_delete ;;
        ren) do_rename ;;
    esac
}

case "${1:-menu}" in
    save) do_save ;;
    menu) do_menu ;;
    restore) [ -n "${2:-}" ] && restore "$2" ;;
    delete) [ -n "${2:-}" ] && { rm -f "$DIR/$2.json"; } ;;
    rename) [ -n "${3:-}" ] && mv "$DIR/$2.json" "$DIR/$3.json" ;;
    *) do_menu ;;
esac
