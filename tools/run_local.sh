#!/bin/bash
# 在沒有螢幕的機器上用軟體繪圖跑遊戲（測試與截圖用）。用法：tools/run_local.sh [秒數] [其他 Godot 參數]
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
T="${1:-20}"; shift
timeout "$T" xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --resolution ${RES:-1800x840} "$@" 2>&1 | grep -vE "^$|Godot Engine|OpenGL API|ALSA"
