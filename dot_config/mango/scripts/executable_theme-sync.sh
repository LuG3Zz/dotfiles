#!/bin/bash
# theme-sync.sh — DMS 壁纸主题 → mango 内置 UI 联动
# 守护: 监听 dms/colors.conf 变更 (DMS 在壁纸/主题切换时重写) → 从 dms-colors.json
#       提取当前模式调色板 → 生成 theme-bars.conf (标签栏/jump 牌/标题条/状态色)
#       → mango auto_reload_config 自动重载生效
# 用法: theme-sync.sh [--daemon]
set -u
COLORS_CONF="$HOME/.config/mango/dms/colors.conf"
PALETTE="$HOME/.cache/dms/dms-colors.json"
OUT="$HOME/.config/mango/runtime/theme-bars.conf"
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"

FZ_DIR="$HOME/.cache/mango"
gen() {
  [ -f "$PALETTE" ] && [ -f "$COLORS_CONF" ] || return 1
  python3 - "$PALETTE" "$OUT" "$FZ_DIR" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
mode = d.get("mode", "dark")
c = d["colors"][mode]
def hx(k, a="ff"):
    v = c.get(k)
    return f"0x{v[1:]}{a}" if v else None
lines = [f"# 由 theme-sync.sh 生成 — 源: dms-colors.json ({mode} mode) 勿手改"]
for pre, r in (("tab_bar", 8), ("group_bar", 8)):
    lines += [
        f"{pre}_decorate_bg_color={hx('surface_container')}",
        f"{pre}_decorate_fg_color={hx('on_surface')}",
        f"{pre}_decorate_focus_bg_color={hx('primary_container')}",
        f"{pre}_decorate_focus_fg_color={hx('on_primary_container')}",
        f"{pre}_decorate_border_color={hx('outline')}",
        f"{pre}_decorate_border_width=0",
        f"{pre}_decorate_corner_radius={r}",
        f"{pre}_decorate_font_desc=Maple Mono NF CN Bold 13",
    ]
lines += [
    f"jump_label_decorate_bg_color={hx('surface_container')}",
    f"jump_label_decorate_fg_color={hx('on_surface')}",
    f"jump_label_decorate_focus_bg_color={hx('primary')}",
    f"jump_label_decorate_focus_fg_color={hx('on_primary')}",
    f"jump_label_decorate_border_color={hx('primary')}",
    "jump_label_decorate_border_width=3",
    "jump_label_decorate_corner_radius=8",
    "jump_label_decorate_padding_x=8",
    "jump_label_decorate_padding_y=6",
    "jump_label_decorate_font_desc=Maple Mono NF CN Bold 14",
    f"title_message_bar_decorate_bg_color={hx('primary_container')}",
    f"title_message_bar_decorate_fg_color={hx('on_primary_container')}",
    f"title_message_bar_decorate_focus_bg_color={hx('primary')}",
    f"title_message_bar_decorate_focus_fg_color={hx('on_primary')}",
    "title_message_bar_decorate_corner_radius=12",
    "title_message_bar_decorate_font_desc=Maple Mono NF CN Bold 13",
    f"maximized_screen_color={hx('primary_container')}",
    f"drop_color={hx('primary','88')}",
    f"split_color={hx('primary')}",
]
open(sys.argv[2], "w").write("\n".join(lines) + "\n")

# ── fuzzel 主题 ×4 (毛玻璃 + 三色弹窗家族; 静态骨架 + 动态调色板) ──
import os
FONT = "Noto Sans CJK SC:size=11"
if not os.path.exists("/usr/share/fonts") or True:
    pass
def fz_ini(accent, accent_text, border_accent):
    return f"""# 由 theme-sync.sh 生成 — 源: dms-colors.json ({mode} mode) 勿手改
font={FONT}
dpi-aware=no
icon-theme=Papirus
namespace=layout-picker
# fuzzel 锚点合法值: top/left/center/bottom 及组合 (无 top-center 这类写法)
anchor=top
prompt=布局
placeholder=输入过滤…
lines=15
width=34
horizontal-pad=16
vertical-pad=14
inner-pad=10

[border]
width=2
radius=12
selection-radius=12

[colors]
background={c['surface']}c0
text={c['on_surface']}ff
prompt={c['outline']}ff
placeholder={c['outline']}88
input={c['on_surface']}ff
match={c['primary']}ff
selection={accent}ff
selection-text={accent_text}ff
selection-match={c['primary']}ff
counter={c['outline']}ff
border={border_accent}ff
"""
variants = {
    "fz-neutral.ini":   (c['primary_container'], c['on_primary_container'], c['outline']),
    "fz-primary.ini":   (c['primary_container'], c['on_primary_container'], c['primary_container']),
    "fz-secondary.ini": (c['secondary_container'], c['on_secondary_container'], c['secondary_container']),
    "fz-tertiary.ini":  (c['tertiary_container'], c['on_tertiary_container'], c['tertiary_container']),
}
os.makedirs(sys.argv[3], exist_ok=True)
for fname, (acc, acc_text, border_acc) in variants.items():
    open(os.path.join(sys.argv[3], fname), "w").write(fz_ini(acc, acc_text, border_acc))
PY
}

if [ "${1:-}" = "--daemon" ]; then
    last=$(md5sum "$COLORS_CONF" 2>/dev/null | cut -d' ' -f1)
    while :; do
        sleep 5
        cur=$(md5sum "$COLORS_CONF" 2>/dev/null | cut -d' ' -f1)
        if [ "$cur" != "$last" ]; then
            last=$cur
            gen && mmsg dispatch reload_config >/dev/null 2>&1
        fi
    done
else
    gen
fi
