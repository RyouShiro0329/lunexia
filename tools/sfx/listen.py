#!/usr/bin/env python3
"""量遊戲現有的音效：多大聲、尾音多長、同一種聲音的幾個版本差多少。只量，不改任何檔案。
先跑一次 tools/sfx/setup.sh，再用它裝好的 Python 執行：

  ~/.cache/lunexia/earshot/bin/python tools/sfx/listen.py             # 全部，約 5 秒
  ~/.cache/lunexia/earshot/bin/python tools/sfx/listen.py squeal cut  # 只看幾種，逐個版本列出
  ... listen.py --out /tmp/bank                                       # 另外把每段聲音拆成 .ogg，給 earshot describe、match、ab 用

量的是 assets/audio/bank.*（Android 版實際播放的檔案），音量已經乘上遊戲裡的倍率，
所以不同聲音可以直接比。呼叫處另外給的分貝、距離衰減和總輸出的壓縮不算在內。"""
import io, json, sys
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import resample_poly, sosfilt

BANK = Path(__file__).resolve().parents[2] / "assets/audio"
SR = 48000
# ITU-R BS.1770 的耳朵加權（48 kHz）
K = np.array([[1.53512485958697, -2.69169618940638, 1.19839281085285, 1, -1.69065929318241, 0.73248077421585],
              [1.0, -2.0, 1.0, 1, -1.99004745483398, 0.99007225036621]])
db = lambda v: 10 * np.log10(max(float(v), 1e-12))


def loudness(x, win=0.4):
    """最大聲的 0.4 秒有多大聲（LUFS）。比 0.4 秒短的補上靜音，長短不同的聲音才能比。"""
    e = np.cumsum(np.pad((sosfilt(K, x, axis=0) ** 2).sum(1), (1, int(win * SR))))
    n = int(win * SR)
    return -0.691 + db((e[n:] - e[:-n]).max() / n)


def tail(x, drop=30.0):
    """最大聲之後，多久才掉到低 drop 分貝以下（秒）"""
    n = int(0.02 * SR)
    p = (x ** 2).sum(1)
    e = np.add.reduceat(p, np.arange(0, len(p), n)) / n
    on = np.nonzero(e > e.max() * 10 ** (-drop / 10))[0]
    return (on[-1] - e.argmax()) * n / SR


def parts(names=()):
    """一段一段讀出來：（名稱、第幾個版本、原始 .ogg、乘上遊戲倍率的波形）"""
    idx = json.loads((BANK / "bank.json").read_text())
    raw = (BANK / "bank.bin").read_bytes()
    for k, v in idx.items():
        if k in names or not names and not k.startswith(("song_", "amb_")):
            for i, (at, size) in enumerate(v["parts"]):
                ogg = raw[at:at + size]
                x, sr = sf.read(io.BytesIO(ogg), always_2d=True)
                x = resample_poly(x, SR, sr, axis=0) if sr != SR else x
                yield k, i, ogg, np.repeat(x, 3 - x.shape[1], 1) * v["level"]      # 單聲道的檔案，Godot 會用原音量從兩邊一起播


def main():
    a = sys.argv[1:]
    out = None
    if "--out" in a:
        i = a.index("--out")
        out = Path(a[i + 1])
        out.mkdir(parents=True, exist_ok=True)
        del a[i:i + 2]
    rows = {}
    for k, i, ogg, x in parts(a):
        if out:
            (out / f"{k}_{i}.ogg").write_bytes(ogg)
        rows.setdefault(k, []).append((loudness(x), tail(x), len(x) / SR, db((x ** 2).max())))
    if miss := set(a) - set(rows):
        sys.exit("沒有這種聲音：" + "、".join(sorted(miss)))
    if a:
        for k, v in rows.items():
            for i, (l, t, sec, pk) in enumerate(v):
                print(f"{k}_{i}  音量 {l:6.1f}  尾音 {t:.2f} 秒  全長 {sec:.2f} 秒  峰值 {pk:5.1f} dB")
        return
    mid = float(np.median([max(r[0] for r in v) for v in rows.values()]))
    print(f"{len(rows)} 種、{sum(map(len, rows.values()))} 段。音量是 LUFS，中位數 {mid:.1f}\n\n名稱          版本  音量  比中位數  版本差  尾音  全長")
    for k, v in sorted(rows.items(), key=lambda kv: -max(r[0] for r in kv[1])):
        l = [r[0] for r in v]
        print(f"{k:12s} {len(v):4d} {max(l):7.1f} {max(l) - mid:+7.1f} {max(l) - min(l):7.1f} {max(r[1] for r in v):6.2f} {max(r[2] for r in v):5.2f}")


if __name__ == "__main__":
    main()
