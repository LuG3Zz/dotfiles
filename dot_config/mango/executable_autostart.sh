#!/bin/bash

set +e

# polkit 图形授权 agent (pkexec/系统的提权弹窗; DMS 自身不注册 agent)
/usr/lib/polkit-kde-authentication-agent-1 >/dev/null 2>&1 &

# 屏幕翻转自动旋转 (X13 Yoga; 无加速度计自动退出)
~/.config/mango/scripts/rotation_daemon.sh --watch >/dev/null 2>&1 &



# ime
fcitx5 --replace -d >/dev/null 2>&1 &

# clipboard history
wl-paste --type text --watch cliphist store >/dev/null 2>&1 &

# clipboard persist (来源应用关闭后内容不丢; 装了 wl-clip-persist 自动用原生版)
if command -v wl-clip-persist >/dev/null 2>&1; then
    wl-clip-persist --clipboard regular >/dev/null 2>&1 &
else
    ~/.config/mango/scripts/clipboard-keep.sh >/dev/null 2>&1 &
fi

# DMS 主题 -> mango 内置 UI 同步 (壁纸换色时标签栏/jump 牌/标题条跟随)
~/.config/mango/scripts/theme-sync.sh --daemon >/dev/null 2>&1 &

# 触摸板守卫: 真外接鼠标插入才禁触摸板 (小红点不算)
~/.config/mango/scripts/trackpad-guard.sh --daemon >/dev/null 2>&1 &
