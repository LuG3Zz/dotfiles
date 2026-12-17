#!/bin/bash
# ocrshot.sh — SUPER+Print: 区域截图 → 2x 放大 → OCR → 剪贴板
set -u
OCR_DIR="/home/brownlu/Project/ocr"

tmpfile=$(mktemp /tmp/ocrshot-XXXXXX.png)
tmpfile_big="${tmpfile%.png}@2x.png"
cleanup() { rm -f "$tmpfile" "$tmpfile_big"; }
trap cleanup EXIT

# 选区取消 = 静默退出 (slurp 被 Esc/右键取消时 grim 报错, 不弹通知)
grim -g "$(slurp -b '#2E2A1E55' -c '#fb751bff')" "$tmpfile" || exit 0

[ -x "$OCR_DIR/.venv/bin/python" ] || {
    notify-send "OCR 识别失败" "缺少 $OCR_DIR/.venv"
    exit 1
}

magick "$tmpfile" -scale 200% "$tmpfile_big" || {
    notify-send "OCR 识别失败" "预处理 (magick) 失败"
    exit 1
}

cd "$OCR_DIR" || exit 1
text=$(.venv/bin/python ocr.py "$tmpfile_big")
if [ -n "$text" ]; then
  echo "$text" | wl-copy
  notify-send "OCR 识别成功" "$(echo "$text" | head -c 200)"
else
  notify-send "OCR 识别失败" "未识别到文字"
fi
