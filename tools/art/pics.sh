#!/bin/bash
# 彩色圖示一次重做：用 Blender 算寫實照片 → 合成圖集。用法：tools/art/pics.sh，之後重新匯入。
# 需要 Python 3.13 和 pip install bpy；PYTHON 可指定執行檔。成品是 assets/ui/pics.png 與 src/ui/pic_ids.gd。
# 只重做幾張照片：python3 tools/art/pics_real.py sword,bow；只改構圖時直接跑最後一步就好。
set -e
cd "$(dirname "$0")/../.."
"${PYTHON:-python3}" tools/art/pics_real.py > /dev/null
NODE_PATH="${NODE_PATH:-$(npm root -g)}" node tools/art/pics.js
