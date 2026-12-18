#!/bin/bash
# clipboard-keep.sh — 剪贴板持久化兜底 (无 wl-clip-persist 时的等价方案)
# 原理: 检测到剪贴板变化立刻回写, 把所有权转移到本常驻进程 → 来源应用关闭后内容仍在
# 限制: 仅文本; 装了 wl-clip-persist (sudo pacman -S wl-clip-persist) 会自动改用原生版
set -u
last=""
while :; do
    cur="$(wl-paste --no-newline --type text 2>/dev/null || true)"
    if [ -n "$cur" ] && [ "$cur" != "$last" ]; then
        printf '%s' "$cur" | wl-copy 2>/dev/null || true
        last="$cur"
    fi
    sleep 1
done
