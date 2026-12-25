"""試玩版重做版次元斬的收尾聲。輸出 src/trial/sfx/neo.mp3 與 neo.js。用法：python3 tools/sfx/mix_neo.py
素材取自已經混好的 tools/web/sfx/*.mp3（來源與授權見 CREDITS.md），和這一招前面的出鞘、斬擊是同一批錄音，聽起來才連得起來。
12 下連打全部混在同一段裡（時刻和 src/combat/iai_combo.gd 的 GAP 一致）：碎開 → 愈來愈重的連斬 → 空一瞬 → 最後一刀最重，餘音自己散掉，不硬切。"""
import json, os, re, subprocess
import numpy as np
SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
WEB, OUT = HERE + '/../web', HERE + '/../../src/trial/sfx'
TAB = json.loads(re.search(r'= (\{.*\});', open(WEB + '/sfx.js').read())[1])
GAP, HITS = .045, 12
rng = np.random.default_rng(7)
db = lambda x: 10 ** (x / 20)
_c = {}

def clip(bank, name, k=0):
    if bank not in _c:
        raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{WEB}/sfx/{bank}.mp3', '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
        a = np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float); h = np.abs(a[:int(.16 * SR), 0])
        _c[bank] = a[np.argmax(h > h.max() * .5):]      # 從對位脈衝算起
    t, n = TAB[bank][name][k]; x = _c[bank][int(t * SR):int((t + n) * SR)]
    return x / np.abs(x).max()

def eq(x, lo=0, hi=0, shelf=None):
    """lo、hi：高通、低通；shelf＝(頻率, dB)：這個頻率以上慢慢加減"""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1); g = np.ones(len(f))
    if lo: g /= np.sqrt(1 + (lo / f) ** 4)
    if hi: g /= np.sqrt(1 + (f / hi) ** 4)
    if shelf: g *= db(shelf[1] / (1 + (shelf[0] / f) ** 2))
    return np.fft.irfft(np.fft.rfft(x, axis=0) * g[:, None], len(x), axis=0)

def pitch(x, r):
    i = np.arange(0, len(x) - 1, r); return np.stack([np.interp(i, np.arange(len(x)), x[:, c]) for c in range(2)], 1)

def fade(x, tau, hold=0.):
    t = np.arange(len(x)) / SR; return x * np.exp(-np.maximum(0, t - hold) / tau)[:, None]

class Mix:
    def __init__(self, sec): self.o = np.zeros((int(sec * SR), 2)); self.w = np.zeros_like(self.o)
    def add(self, x, at=0., g=0., pan=0., wet=0.):
        i = int(at * SR); x = x[:len(self.o) - i] * db(g) * np.array([min(1, 1 - pan), min(1, 1 + pan)]); self.o[i:i + len(x)] += x; self.w[i:i + len(x)] += x * wet
    def duck(self, a, b, g):
        """a 到 b 秒之間讓開，最後一刀才顯得重"""
        t = np.arange(len(self.o)) / SR; self.o *= (1 - (1 - g) * np.clip((t - a) / .02, 0, 1) * (t < b))[:, None]
    def out(self, peak):
        n = len(self.o); f = np.fft.rfft(self.w, 2 * n, axis=0) * np.fft.rfft(room(), 2 * n, axis=0); x = self.o + np.fft.irfft(f, 2 * n, axis=0)[:n]
        x = eq(x, 32); k = int(.25 * SR); x[-k:] *= np.linspace(1, 0, k)[:, None]
        return np.tanh(x / np.abs(x).max() * 1.9) / np.tanh(1.9) * peak

def room(sec=1.5, rt=.95):
    """石室般的短殘響，尾巴愈後面愈暗，像聲音往遠處散開"""
    n = int(sec * SR); t = np.arange(n) / SR; x = rng.standard_normal((n, 2)); hi, lo = eq(x, 250, 5200), eq(x, 180, 1500)
    y = hi * np.exp(-6.9 * t / (rt * .55))[:, None] + lo * np.exp(-6.9 * t / rt)[:, None]; y[:int(.012 * SR)] = 0
    return y / np.sqrt((y ** 2).sum(0)).max()

def thump(tau, f0=150, f1=58, bend=.045):
    t = np.arange(int(1.6 * SR)) / SR; f = f1 + (f0 - f1) * np.exp(-t / bend)
    s = np.tanh(1.8 * np.sin(2 * np.pi * np.cumsum(f) / SR) * (1 - np.exp(-t / .002)) * np.exp(-t / tau)); return np.stack([s, s], 1)

def ringing(k, r, tau, hi=5200):      # 刀身的餘韻
    return fade(eq(pitch(clip('blade', 'parry', k), r), 350, hi), tau)

def ending():
    m = Mix(2.3); end = GAP * (HITS - 1); brk = clip('iai', 'iai_break')
    # 碎開：保留原本那一響的開頭
    m.add(fade(eq(brk, 60, shelf=(5000, -3)), .075, .06), 0, 1, wet=.15); m.add(thump(.06, 260, 95), 0, -14)
    # 連斬：一下比一下重、比一下高，左右交錯，往最後一刀推
    for k in range(1, HITS - 1):
        u = k / (HITS - 2); p = (.55 if k % 2 else -.55) * (1 - .5 * u)
        m.add(fade(eq(pitch(clip('blade', 'cut', k % 4), .92 + .40 * u), 200, shelf=(6000, -3)), .05), k * GAP, -9 + 8 * u, p, wet=.10)
        m.add(thump(.028, 200 + 60 * u, 90), k * GAP, -27 + 9 * u)
    # 往刀口收的氣流，最後一刀前一瞬間抽空
    n = int((end - .02) * SR); t = np.arange(n) / n; air = eq(rng.standard_normal((n, 2)), 500, 5000); air = air / np.abs(air).max() * (t ** 2.6)[:, None]
    m.add(air, 0, -8); m.duck(end - .055, end, .12)
    # 最後一刀：重斬、低音、刀鳴一起到，餘音照自己的速度散
    m.add(fade(eq(pitch(clip('blade', 'cut2', 0), .86), 110), .16, .03), end, 4, -.15, wet=.30); m.add(fade(eq(pitch(clip('blade', 'cut2', 1), .74), 110), .18, .03), end + .006, 2, .15, wet=.30)
    m.add(fade(eq(pitch(brk, .82), 120, shelf=(5000, -3)), .15, .05), end, 4, wet=.30)
    m.add(fade(eq(pitch(clip('world', 'crash', 0), .72), 110, 3200), .17), end, -5, wet=.18)
    m.add(thump(.15, 320, 72, .05), end, -8)      # 手機喇叭放不出太低的聲音，力道靠 100～400 Hz 撐
    m.add(ringing(0, .74, .36), end + .004, 1, -.3, wet=.35); m.add(ringing(2, .56, .44, 3800), end + .010, 0, .3, wet=.35)
    m.add(fade(eq(clip('iai', 'iai_go'), 700, shelf=(4500, -5)), .16), end, 0, .2, wet=.25)
    return m.out(.92)

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); head = np.zeros((int(.10 * SR), 2)); head[int(.02 * SR):int(.02 * SR) + 40] = .9      # 對位脈衝，和 mix.py 相同
    x = ending(); tab = {'neo_end': [[.08, round(len(x) / SR, 5)]]}
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-b:a', '192k', OUT + '/neo.mp3'], input=np.concatenate([head, x, np.zeros((2205, 2))]).astype(np.float32).tobytes(), check=True)
    open(OUT + '/neo.js', 'w').write('// 由 tools/sfx/mix_neo.py 產生\nwindow.LunSfx.neo = %s;\n' % json.dumps(tab))
