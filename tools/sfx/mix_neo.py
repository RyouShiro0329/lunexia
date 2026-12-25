"""試玩版重做版次元斬的三種收尾聲。輸出 src/trial/sfx/neo.mp3 與 neo.js。
素材取自已經混好的 tools/web/sfx/*.mp3（來源與授權見 CREDITS.md），和這一招前面的出鞘、斬擊是同一批錄音，聽起來才連得起來。
原本的收尾吵在兩點：2.5 kHz 以上太多、碎玻璃拖了一秒多不減。這裡把高頻壓下來、尾巴收快。用法：python3 tools/sfx/mix_neo.py"""
import json, os, re, subprocess
import numpy as np
SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
WEB, OUT = HERE + '/../web', HERE + '/../../src/trial/sfx'
TAB = json.loads(re.search(r'= (\{.*\});', open(WEB + '/sfx.js').read())[1])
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
    def __init__(self, sec): self.o = np.zeros((int(sec * SR), 2))
    def add(self, x, at=0., g=0., pan=0.):
        i = int(at * SR); x = x[:len(self.o) - i] * db(g) * np.array([min(1, 1 - pan), min(1, 1 + pan)]); self.o[i:i + len(x)] += x
    def out(self, peak):
        n = int(.35 * SR); self.o[-n:] *= np.linspace(1, 0, n)[:, None] ** 1.5
        return np.tanh(self.o / np.abs(self.o).max() * 1.25) / np.tanh(1.25) * peak

def thump(tau, f0=150, f1=58):
    t = np.arange(int(1.4 * SR)) / SR; f = f1 + (f0 - f1) * np.exp(-t / .045)
    s = np.tanh(1.8 * np.sin(2 * np.pi * np.cumsum(f) / SR) * (1 - np.exp(-t / .003)) * np.exp(-t / tau)); return np.stack([s, s], 1)

def ringing(k, r, tau, hi=4200):      # 刀身的餘韻
    return fade(eq(pitch(clip('blade', 'parry', k), r), 350, hi), tau)

def cut_end():
    """1 刀聲：十幾刀在同一瞬間斬到底，刀鳴拖一小段就靜下來"""
    m = Mix(1.9)
    for k, (at, g, p) in enumerate(((0, 0, -.3), (.028, -3, .35), (.055, -6, -.5), (.085, -9, .5))): m.add(fade(eq(pitch(clip('blade', 'cut2', k % 2), 1.0 - .05 * k), 170, shelf=(3500, -5)), .24), at, g, p)
    m.add(fade(eq(clip('iai', 'iai_go'), 500, shelf=(4000, -6)), .38), 0, -2, .2)
    m.add(ringing(0, .80, .55), .015, 3, -.25); m.add(ringing(1, .60, .70), .03, 1, .3)
    m.add(thump(.10), 0, -14); return m.out(.80)

def glass_end():
    """2 碎玻璃：原本的碎裂聲，高頻壓低、一下子就散掉"""
    m = Mix(1.9); b = clip('iai', 'iai_break')
    m.add(fade(eq(b, 130, shelf=(3000, -7)), .28, .08), 0, 0)
    m.add(fade(eq(b, 1200, 5500), .50, .1), 0, -4)      # 玻璃落地只留一點點
    m.add(ringing(2, .72, .50), .02, -9, .2); m.add(thump(.12), 0, -14); return m.out(.80)

def void_end():
    """3 空間震盪：短短一陣風往外推開，低音托著，帶兩次回音"""
    m = Mix(2.4); n = int(1.6 * SR); t = np.arange(n) / SR
    w = eq(rng.standard_normal((n, 2)), 300, 2600); w = w / np.abs(w).max() * ((1 - np.exp(-t / .02)) * np.exp(-t / .30))[:, None]
    s = fade(eq(clip('blade', 'cut2', 1), 170, 4500), .16); r = ringing(1, .5, .9, 3200)
    for at, g, p in ((0, 0, 0), (.17, -9, -.6), (.34, -16, .6)): m.add(w, at, g + 1, p); m.add(s, at, g - 2, -p); m.add(r, at, g - 4, p)
    m.add(thump(.18, 170, 62), 0, -9); return m.out(.80)

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); head = np.zeros((int(.10 * SR), 2)); head[int(.02 * SR):int(.02 * SR) + 40] = .9      # 對位脈衝，和 mix.py 相同
    parts, tab, t = [head], {}, .08
    for name, f in (('neo_cut', cut_end), ('neo_glass', glass_end), ('neo_void', void_end)):
        x = f(); tab[name] = [[round(t, 5), round(len(x) / SR, 5)]]; parts += [x, np.zeros((2205, 2))]; t += (len(x) + 2205) / SR
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-b:a', '192k', OUT + '/neo.mp3'], input=np.concatenate(parts).astype(np.float32).tobytes(), check=True)
    open(OUT + '/neo.js', 'w').write('// 由 tools/sfx/mix_neo.py 產生\nwindow.LunSfx.neo = %s;\n' % json.dumps(tab))
