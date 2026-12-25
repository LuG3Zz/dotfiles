#!/bin/bash
# gifcut.sh — GIF 工坊 (总控台 + SUPER+ALT+G 直录)
#   menu → fuzzel 选流程   |   record → 区域录 GIF   |   cut → 从 MP4 剪 GIF
# 质量标准: palettegen/paletteuse 两遍调色板 (GIF 最高质量), 12fps, 720p 宽
# 产物: ~/Videos/gif-*.gif + wl-copy (image/gif, 支持的应用可直接粘贴)
set -u
FZ_CFG="$HOME/.cache/mango/fz-tertiary.ini"
FZ_ARGS=()
[ -f "$FZ_CFG" ] && FZ_ARGS=(--config "$FZ_CFG" --lines=2)
[ -n "${MANGO_INSTANCE_SIGNATURE:-}" ] || export MANGO_INSTANCE_SIGNATURE="$(ls -t /run/user/$(id -u)/mango-*.sock | head -1)"
VIDDIR="$HOME/Videos"
mkdir -p "$VIDDIR"
OUT="$VIDDIR/gif-$(date +%m%d-%H%M%S).gif"

do_record() {
    # 已在录制? 先停
    if pgrep -f "wf-recorder.*gif" >/dev/null 2>&1; then
        pkill -INT -f "wf-recorder.*gif"; sleep 0.8
        last=$(ls -t "$VIDDIR"/gif-*.gif 2>/dev/null | head -1)
        notify-send -a "mango" "GIF 录制完成" "${last##*/}" -t 2500 2>/dev/null
        exit 0
    fi
    geom=$(slurp 2>/dev/null) || { notify-send -a "mango" "GIF 录制" "已取消选区" -t 1500 2>/dev/null; exit 0; }
    setsid wf-recorder -c gif -r 12 -g "$geom" -f "$OUT" >/dev/null 2>&1 &
    notify-send -a "mango" "GIF 录制中" "拖选区域 → 再按一次 SUPER+ALT+G 停止" -t 4000 2>/dev/null
}

do_cut() {
    src="$(ls -t "$VIDDIR"/rec-*.mp4 2>/dev/null | head -1)"
    src="${src:-$(printf '%s\n' "$VIDDIR"/*.mp4 2>/dev/null | head -1)}"
    src="$(printf '%s' "$src" | fuzzel "${FZ_ARGS[@]}" --dmenu -p "源视频" 2>/dev/null)" || exit 0
    [ -z "$src" ] && exit 0
    range="$(printf '1-3\n1-5\n2-8\n' | fuzzel "${FZ_ARGS[@]}" --dmenu -p "剪辑秒数(起-止,可自填)" 2>/dev/null)" || exit 0
    [ -z "$range" ] && exit 0
    a="${range%%-*}"; b="${range#*-}"
    case "$a$b" in ''|*[!0-9-]*) notify-send -a "mango" "GIF" "格式: 起-止 (秒)" -t 2000 2>/dev/null; exit 1 ;; esac
    [ "$b" -le "$a" ] && { notify-send -a "mango" "GIF" "止需大于起" -t 2000 2>/dev/null; exit 1; }
    ffmpeg -y -hide_banner -loglevel error -ss "$a" -t $((b - a)) -i "$src" \
        -vf "fps=12,scale=720:-2:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" \
        "$OUT" || { notify-send -a "mango" "GIF" "ffmpeg 失败" -t 2000 2>/dev/null; exit 1; }
    printf '%s' "$OUT" | wl-copy --type image/gif 2>/dev/null || true
    sz=$(du -h "$OUT" | cut -f1)
    notify-send -a "mango" "GIF 完成" "$sz · ${OUT##*/} · 已复制" -t 3000 2>/dev/null
}

case "${1:-menu}" in
    record) do_record ;;
    cut)    do_cut ;;
    menu)   choice="$(printf '✂ 从 MP4 剪辑 [cut]\n⏺ 立即录 GIF [record]\n' | fuzzel "${FZ_ARGS[@]}" --dmenu -p "GIF 工坊" 2>/dev/null)" || exit 0
            code="$(printf '%s' "$choice" | sed -n 's/^.*\[\([^]]*\)\]$/\1/p')"
            [ "$code" = "cut" ] && do_cut
            [ "$code" = "record" ] && do_record ;;
    *) exit 1 ;;
esac
