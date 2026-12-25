"""試玩版重做版次元斬的收尾聲，全部用算的，不需要錄音素材。輸出 src/trial/sfx/neo.mp3 與 neo.js。
參考主人給的影片：收尾是低沉柔軟的悶響，九成以上的能量在 300 Hz 以下，沒有刺耳的碎玻璃聲。
手機喇叭放不出很低的音，所以另外疊一層 150~400 Hz 的聲音。用法：python3 tools/sfx/mix_neo.py"""
import os, subprocess
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'src', 'trial', 'sfx')
rng = np.random.default_rng(7)

def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * (1 / (1 + (lo / np.maximum(f, 1)) ** 4)) * (1 / (1 + (f / hi) ** 4)), len(x))

def norm(x): return x / np.abs(x).max()

def fall():
    n = int(2.6 * SR); t = np.arange(n) / SR
    rise = lambda a: 1 - np.exp(-t / a)
    f = 52 + 120 * np.exp(-t / .055)
    sub = np.sin(2 * np.pi * np.cumsum(f) / SR) * rise(.004) * np.exp(-t / .34)
    sub = np.tanh(1.7 * sub) * .62                                            # 一點飽和，讓小喇叭聽得到輪廓
    out = []
    for c in range(2):
        body = norm(band(rng.standard_normal(n), 110, 330)) * rise(.018) * np.exp(-t / .42) * .60      # 空氣被推開
        air = norm(band(rng.standard_normal(n), 400, 1700)) * rise(.05) * np.exp(-t / .60) * .30      # 散開的風
        x = sub + body + air
        for k in range(9):                                                     # 遠遠落下的幾片碎玻璃，很小聲
            at, p = .16 + .95 * rng.random(), 1500 + 1500 * rng.random()
            u = np.maximum(0, t - at); x = x + .016 * np.sin(2 * np.pi * p * u) * (t > at) * (1 - np.exp(-u / .003)) * np.exp(-u / .10)
        out.append(x)
    x = np.stack(out, 1); x *= np.minimum(1, (t[-1] - t) / .5)[:, None]
    return x * .72 / np.abs(x).max()

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); x = fall()
    head = np.zeros((int(.10 * SR), 2)); head[int(.02 * SR):int(.02 * SR) + 40] = .9      # 對位脈衝，和 mix.py 相同
    raw = np.concatenate([head, x, np.zeros((2205, 2))]).astype(np.float32).tobytes()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-b:a', '160k', OUT + '/neo.mp3'], input=raw, check=True)
    open(OUT + '/neo.js', 'w').write('// 由 tools/sfx/mix_neo.py 產生\nwindow.LunSfx.neo = {"neo_break": [[0.08, %.5f]]};\n' % (len(x) / SR))
