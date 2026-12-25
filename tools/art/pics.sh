#!/bin/bash
# B+C 彩色圖集。原始美術與格位表在 bc_icons/，需要 Python 3、ImageMagick 7。
set -e
cd "$(dirname "$0")/../.."
"${PYTHON:-python3}" tools/art/bc_icons/build.py
