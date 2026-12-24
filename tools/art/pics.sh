#!/bin/bash
# 彩色圖示一次重做：堆模型 → 用 Godot 拍照 → 合成圖集。用法：tools/art/pics.sh，之後重新匯入。
# 成品是 assets/ui/pics.png 與 src/ui/pic_ids.gd。只改構圖時直接跑最後一步就好。
set -e
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
python3 tools/art/pics_models.py
timeout 100 xvfb-run -a -s "-screen 0 640x360x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --resolution 320x180 res://tools/art/pics_shoot.tscn 2>&1 | grep -E "SCRIPT ERROR|張照片"
NODE_PATH="${NODE_PATH:-$(npm root -g)}" node tools/art/pics.js
