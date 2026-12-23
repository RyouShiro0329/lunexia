#!/usr/bin/env python3
"""把 CC0 錄音混成遊戲音效。來源清單在 CREDITS.md；原始檔放在 SRC（不放進專案）。
輸出：tools/web/sfx/iai.mp3（立體聲）、blade.mp3（單聲道），以及 tools/web/sfx.js（每段的起點與長度）。
每個 mp3 開頭有一個對位用的脈衝，瀏覽器解碼後靠它找到真正的起點，不受 mp3 填充影響。"""
import json, os, re, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly, fftconvolve
SR = 44100
SRC = os.environ.get('SFX_SRC', '/home/claude/sfx')
APP, RPG = SRC + '/oga/weapons-apparel/sfx/', SRC + '/oga/rpg_sound_pack/RPG Sound Pack/battle/'
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'web')
rng = np.random.default_rng(12)
db = lambda x: 10 ** (x / 20)
_c = {}

def raw(p):
    if p not in _c:
        f = f'{SRC}/fs/{p}.ogg' if p.isdigit() else p
        b = subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
        _c[p] = np.frombuffer(b, np.float32).reshape(-1, 2).astype(np.float64)
    return _c[p]

def filt(x, kind, f, n=2):
    return sosfilt(butter(n, f, kind, fs=SR, output='sos'), x, axis=0)

def clip(p, a=0.0, b=None, rate=1.0, hp=None, lp=None, fi=0.002, fo=0.03, rev=False, mono=False):
    """取一段錄音：rate>1 變快變尖。輸出峰值為 1"""
    x = raw(p)[int(a * SR):None if b is None else int(b * SR)].copy()
    if rev: x = x[::-1].copy()
    if hp: x = filt(x, 'highpass', hp)
    if lp: x = filt(x, 'lowpass', lp)
    if rate != 1.0:
        n = int(len(x) / rate); t = np.linspace(0, len(x) - 1, n); i = np.arange(len(x)); x = np.stack([np.interp(t, i, x[:, c]) for c in (0, 1)], 1)
    if mono: x = np.repeat(x.mean(1, keepdims=True), 2, 1)
    n1, n2 = max(1, int(fi * SR)), max(1, int(fo * SR)); x[:n1] *= np.linspace(0, 1, n1)[:, None]; x[-n2:] *= np.linspace(1, 0, n2)[:, None] ** 1.5
    return x / (np.abs(x).max() + 1e-9)

def peak(x):
    e = fftconvolve(np.abs(x).max(1), np.ones(220) / 220, 'same'); return int(e.argmax()) / SR

def decay(x, t0, tau):
    """從 t0 秒起指數衰減，把太長的尾巴收短"""
    t = np.arange(len(x)) / SR; return x * np.where(t < t0, 1, np.exp(-(t - t0) / tau))[:, None]

class Mix:
    def __init__(s, sec): s.o = np.zeros((int(sec * SR), 2)); s.w = np.zeros_like(s.o)
    def add(s, x, at=0.0, gain=0.0, pan=0.0, wet=0.0, on_peak=False, move=None):
        """at 秒、gain 分貝、pan -1~1、wet 送到殘響的比例。on_peak：讓最大聲的那一刻落在 at。move=(起,訖)：聲像移動"""
        if on_peak: at -= peak(x)
        i = int(round(at * SR))
        if i < 0: x = x[-i:].copy(); i = 0; x[:88] *= np.linspace(0, 1, 88)[:, None]
        x = x[:max(0, len(s.o) - i)]; p = np.full(len(x), pan) if move is None else np.interp(np.arange(len(x)) / SR, [0, move[2]], move[:2])
        g = np.stack([np.cos((p + 1) * np.pi / 4), np.sin((p + 1) * np.pi / 4)], 1) * 1.414 * db(gain)
        s.o[i:i + len(x)] += x * g; s.w[i:i + len(x)] += x * g * wet; return s
    def choke(s, at, g=.25, ms=6):
        """新的一刀進來時把前面的乾聲壓掉，刀與刀之間才分得開（殘響不壓）"""
        i, n = int(at * SR), int(ms / 1000 * SR); s.o[i:i + n] *= np.linspace(1, g, n)[:, None]; s.o[i + n:] *= g; return s
    def out(s, drive=1.0, hp=32, peak_=0.89):
        x = s.o + fftconvolve(s.w, IR, axes=0)[:len(s.o)]
        x = filt(x, 'highpass', hp); x = limit(x / np.abs(x).max() * drive); n = int(.04 * SR); x[-n:] *= np.linspace(1, 0, n)[:, None]
        return x / np.abs(x).max() * peak_

def limit(x, th=0.8):
    """超過門檻才壓的前視限幅器，保留起音的銳利"""
    e = np.abs(x).max(1); n = int(.0015 * SR); e = np.array([1.0]) if len(e) == 0 else np.maximum.reduce([np.roll(e, k) for k in range(-n, n, 8)])
    g = np.minimum(1, th / np.maximum(e, 1e-9)); r = np.exp(-1 / (.045 * SR)); y = 1.0; o = np.empty(len(g))
    for i, v in enumerate(g): y = v if v < y else v + (y - v) * r; o[i] = y
    return np.tanh(x * o[:, None] * 1.05)

def make_ir(sec=2.4, rt=1.5):
    n = int(sec * SR); t = np.arange(n) / SR; x = rng.normal(size=(n, 2)) * np.exp(-6.9 * t / rt)[:, None]
    hi = filt(x, 'lowpass', 7000) * np.exp(-t * 2.2)[:, None]; lo = filt(x, 'lowpass', 2200); y = filt(hi * .6 + lo * .6, 'highpass', 220); y[:int(.016 * SR)] = 0
    for k in range(9): i = int((.011 + .009 * k + rng.random() * .006) * SR); y[i, k % 2] += 2.2 * .8 ** k
    return y / np.sqrt((y ** 2).sum(0)).max() * .9
IR = make_ir()

# ---------- 素材 ----------
WH = [(a, b) for a, b in ((0.20, .42), (.48, .68), (.68, .92), (.95, 1.18), (1.33, 1.56), (1.78, 2.05), (2.16, 2.38), (2.62, 2.92))]      # 535359 裡的八次揮動
whoosh = lambda k, r=1.0, hp=120: clip('535359', *WH[k % 8], rate=r, hp=hp)
swish = lambda k, r=1.0: [clip('784302', .0, .42, r), clip('784302', .88, 1.2, r), clip('784302', 1.78, 2.15, r), clip('877976', .02, .5, r), clip('395263', 0, .28, r), clip('395265', 0, .3, r), clip('394877', .05, .42, r), clip('850168', .02, .38, r, hp=300)][k % 8]
heavy = lambda k, r=1.0, hp=70: clip('512785', *[(.12, .52), (.74, 1.24), (1.50, 2.24), (2.38, 3.25)][k % 4], rate=r, hp=hp, fo=.08)
ring = lambda k, r=1.0: [clip('840716', .06, .75, r, hp=900, fo=.2), clip('529019', .0, 1.35, r, hp=900, fo=.4), clip('441666', .0, .78, r, hp=1500, fo=.2), clip('581594', .27, 1.6, r, hp=900, fo=.4)][k % 4]
clash = lambda k, r=1.0, sec=1.2: clip(APP + f'sword-knife-clash-{k:02d}.wav', 0, sec, r, hp=350, fo=.3)
ARC = [.10 + .86 * (i / 64) ** .75 for i in range(2, 64, 5)]      # 彎月斬光的時刻，和 src/combat/rift.gd 一致

def iai_charge():
    m = Mix(3.4)
    m.add(clip('877977', .1, 1.7, 1.15, lp=2600, fo=.5), .26, -12, on_peak=True)                                     # 沉腰的低風壓
    m.add(clip(APP + 'sheath-squeeze-01.wav', .55, .86, .9, hp=200), .06, -15, -.2)                                # 握緊鞘
    s = clip('877966', .75, 3.2, 1.0, hp=180, fo=.7); s *= np.exp(2.6 * np.minimum(0, np.arange(len(s)) / SR / 1.45 - 1))[:, None]; m.add(s, 1.15 - 1.45, -3, wet=.10)                             # 往刀口收束的氣流，頂點在蓄滿的一刻
    m.add(clip('9523', 1.75, 3.14, 1.2, hp=500, fi=.5, fo=.02), 1.15 - 1.158, -13, wet=.35)                            # 玻璃感的共鳴一起升上來
    m.add(clip('240713', 1.0, 2.38, 1.2, hp=300, fi=.4, fo=.01), 1.15 - 1.15, -12, wet=.3)
    for at, r, p, g in ((.17, 1.0, -.55, -13), (.39, .88, .5, -13), (.67, .77, -.4, -12), (1.0, .66, .35, -11)):         # 愈走愈慢的鐘
        m.add(clip('188033', .165, .24, r, hp=250), at, g, p, wet=.6)
    m.add(clip('593484', 1.22, 1.50, 1.0, hp=700, fo=.1), 1.09, -8, .1, wet=.15, on_peak=True)                          # 拇指推開刀鐔（真的武士刀）
    m.add(clip('523517', .17, 2.2, .92, hp=900, fo=1.0), 1.15, -8, .1, wet=.5)                                           # 刃口一閃
    return m.out(1.1)

def iai_go():
    m = Mix(1.6)
    m.add(clip('468695', .155, 1.6, 1.12, hp=420, fo=.6), 0, -2, -.25, wet=.22)                                        # 瞬間出鞘
    m.add(clip('581594', .33, 1.9, 1.05, hp=700, fo=.7), .05, -5, .2, wet=.25, on_peak=True)
    m.add(clip('107589', .10, .5, 1.25, hp=900), .0, -10, .3)
    m.add(whoosh(7, .9), .05, -3, on_peak=True, move=(-.9, .9, .2)); m.add(clip('877976', .02, .6, .8), .09, -5, on_peak=True, move=(-.7, .9, .25))
    m.add(decay(clip('827562', 0, 1.2, 1.1, hp=45, fo=.4), .10, .16), 0, -4)                                              # 蹬地
    m.add(decay(clip('559529', 0, 1.2, 1.2, fo=.5), .08, .2), 0, -5)
    return m.out(1.2)

def iai_cuts():
    m = Mix(2.4); n = len(ARC); acc = {0: 0, 1: -1.5, 3: -1, 5: 0, 7: -1, 9: -.5, 11: 0}      # 重音；其餘是輕快的帶過
    for k, at in enumerate(ARC[:-1]):
        hard = k in acc; p = (1 if k % 2 else -1) * (.35 + .5 * rng.random()); up = 2 ** (k / n * .30); g = acc.get(k, -7)
        m.choke(at - .012, .22 if hard else .45)
        m.add(decay(whoosh(k * 3 + 1, (1.05 if hard else 1.35) * up, 170 if hard else 400), peak(whoosh(k * 3 + 1, (1.05 if hard else 1.35) * up)) + .012, .035), at, g - 1, p, wet=.07, on_peak=True)
        if hard:
            m.add(decay(heavy(k, 1.2 * up, 110), .035, .035), at - .004, g, p * .4, wet=.10)                       # 刃口切進去的爆音
            m.add(decay(ring(k // 2, (1.0 + .16 * rng.random()) * up), .16, .07), at + .005, g - 6, p * .8, wet=.22, on_peak=True)
        else: m.add(decay(swish(k * 5 + 2, 1.3 * up, ), .10, .05), at, g, -p * .5, wet=.06, on_peak=True)
    at = ARC[-1]; m.choke(at - .03, .12, 14)      # 最後一刀：前面全部讓開
    m.add(decay(heavy(3, .92, 55), .10, .10), at - .015, 1, 0, wet=.22); m.add(whoosh(7, .72, 60), at, 0, on_peak=True, move=(-.6, .6, .3)); m.add(clip('877977', .45, 1.3, 1.8, hp=60, fo=.3), at + .02, -6, on_peak=True)
    m.add(decay(ring(1, .92), .10, .22), at, -5, wet=.3); m.add(ring(3, .86), at + .02, -9, .25, wet=.35, on_peak=True); m.add(clash(4, .8, 1.6), at + .01, -13, -.3, wet=.4)
    return m.out(1.15)

def iai_slide():
    m = Mix(1.2)
    m.add(clip('160734', 2.0, 3.2, 1.0, hp=500, fi=.12, fo=.12), 0, -25, wet=.3)                                          # 凍住的斬光微微共鳴
    m.add(clip('523517', .17, 1.6, 1.33, hp=2500, fo=.8), .0, -20, .4, wet=.5)
    m.add(swish(6, .85), .19, -9, .2, on_peak=True, wet=.1); m.add(clip('240640', 0, .33, .9, hp=500), .19, -17, .2, on_peak=True)      # 血振
    m.add(clip('276873', 3.06, 3.52, .80, hp=600, fi=.06, fo=.02), .455, -7, .1, wet=.05)                                   # 刀背沿鞘口滑入
    m.add(clip('708027', .75, 2.25, 2.45, hp=1200, fi=.08, fo=.02), .42, -13, .12, wet=.05)
    m.add(clip('776203', .12, .53, .72, hp=700, fi=.1, fo=.02), .46, -10, .05)
    return m.out(1.0)

def iai_click():
    m = Mix(1.0)
    m.add(clip('56264', .455, .66, 1.0, hp=90, fo=.1), 0, 0, wet=.16); m.add(clip('107590', .452, .625, 1.04, hp=150, fo=.08), 0, -3, .1, wet=.12)      # 上漆木鞘合上
    m.add(clip(APP + 'seax-sheathe-05.wav', .135, .25, 1.15, hp=110, fo=.06), 0, -5, -.1, wet=.1)
    m.add(decay(clash(5, 1.25, .9), .02, .10), .004, -13, .1, wet=.35)                                                      # 刀鐔輕輕碰響
    return m.out(1.3)

def iai_break():
    m = Mix(3.6)
    m.add(decay(clip('755054', .10, 1.7, 1.0, hp=48, fo=.7), .12, .40), 0, 0, wet=.08); m.add(decay(clip('749465', .33, 3.4, 1.0, hp=48, fo=1.5), .10, .45), 0, -4)
    m.add(decay(clip('827562', 0, 2.0, .94, hp=48, fo=.9), .10, .35), 0, -3); m.add(decay(clip('408141', 0, 2.2, 1.1, fo=.8), .2, .35), 0, -8)
    for k, (h, r, p) in enumerate(((0, 1.1, -.7), (1, 1.2, .7), (3, 1.0, 0), (2, 1.25, -.4), (0, .95, .5))): m.add(decay(heavy(h, r, 160), .05, .07), k * .020, -1 - k, p, wet=.16)      # 每一刀同時到
    m.add(ring(1, .8), .0, -8, .3, wet=.35); m.add(ring(3, .75), .06, -10, -.4, wet=.4, on_peak=True)
    m.add(clip('861044', .02, .8, .95, hp=250, fo=.2), .005, -3, -.35, wet=.15); m.add(clip('848312', .385, 1.45, .92, hp=250, fo=.3), .02, -4, .4, wet=.15)      # 空間碎裂
    m.add(clip('336425', 0, 3.6, 1.0, hp=300, fo=.8), .03, 2, wet=.2); m.add(clip('349905', .05, 3.6, 1.05, hp=700, fi=.05, fo=1.2), .10, -5, wet=.2)
    m.add(clip('877966', .9, 2.21, 1.9, hp=250, fi=.2, fo=.02), .42, -15, wet=.2)                                              # 時間重新流動
    m.o *= (.62 + .38 * np.exp(-np.maximum(0, np.arange(len(m.o)) / SR - .05) / .05))[:, None]      # 第一下最響，後面讓開
    return m.out(1.35, hp=42)

def swing(k): m = Mix(.42); m.add(swish(k, 1.0 + .05 * (k % 3)), .075, 0, on_peak=True); m.add(whoosh(k * 3 + 2, .95 + .06 * (k % 3), 230), .075, -4, on_peak=True); return m.out(1.1)
def cut(k):
    m = Mix(.5); m.add(clip(*[('442903', 0, .27), ('420674', .04, .35), ('574821', .06, .6), ('504610', .22, .62)][k], hp=130, fo=.1), 0, -2)
    m.add(decay(heavy(k % 2, 1.25, 110), .04, .045), 0, 0); m.add(decay(clip('879272', 0, .4, 1.5), .04, .06), 0, -7); m.o = decay(m.o, .09, .10); return m.out(1.15)
def cut2(k):
    m = Mix(.75); m.add(decay(heavy(2 + k, 1.05, 60), .09, .09), 0, 0, wet=.08); m.add(decay(clip('827562', 0, .7, 1.25, hp=45, fo=.3), .06, .12), 0, -3); m.add(clip('420674', .06, .35, .85), 0, -4); m.add(decay(ring(1, .95), .08, .12), 0, -9, wet=.1); return m.out(1.2)
def draw(k): m = Mix(1.0); m.add(*[(clip('581594', .27, 1.4, 1.05, hp=400, fo=.5), .16), (clip(RPG + 'sword-unsheathe.wav', 0, .5, 1.0, hp=300, fo=.15), .13)][k], 0, on_peak=True); m.add(clip('107589', .1, .7, 1.1, hp=700, fo=.3), .02, -8); return m.out(1.1)
def sheath(k): m = Mix(.62); m.add(*[(clip('107590', .05, .625, 1.1, hp=120, fo=.08), 0), (clip('56264', .04, .7, 1.2, hp=120, fo=.12), 0)][k], 0); return m.out(1.2)
def parry(k):
    m = Mix(1.7); m.add(clash([4, 3, 1][k], 1.0, 1.7), 0, 0, wet=.12); m.add(clash([28, 14, 32][k], .92, .8), 0, -3); m.add(clip('442769', 0, .7, 1.05, hp=200, fo=.3), 0, -5); m.add(decay(clip('879272', 0, .4, 1.7), .03, .05), 0, -10); return m.out(1.3)
def block(k): m = Mix(.7); m.add(clash([28, 14, 16][k], .82, .7), 0, -2); m.add(clip('334169', .04, .5, .95, fo=.2), 0, -2); m.add(decay(clip('879272', 0, .4, 1.4), .04, .05), 0, -10); m.add(clash([9, 5, 7][k], .8, .7), 0, -6); return m.out(1.2)

BANK = {'iai': (2, '224k', {'iai_charge': [iai_charge], 'iai_go': [iai_go], 'iai_cuts': [iai_cuts], 'iai_slide': [iai_slide], 'iai_click': [iai_click], 'iai_break': [iai_break]}),
        'blade': (1, '128k', {'swing': [lambda k=k: swing(k) for k in range(5)], 'cut': [lambda k=k: cut(k) for k in range(4)], 'cut2': [lambda k=k: cut2(k) for k in range(2)], 'draw': [lambda k=k: draw(k) for k in range(2)], 'sheath': [lambda k=k: sheath(k) for k in range(2)], 'parry': [lambda k=k: parry(k) for k in range(3)], 'block': [lambda k=k: block(k) for k in range(3)]})}

def write_bank(bank, ch, br, items, keep=False):
    """輸出一包 mp3，並更新 sfx.js 裡對應的段落表（其他包不動）"""
    os.makedirs(OUT + '/sfx', exist_ok=True); js = OUT + '/sfx.js'
    table = json.loads(re.search(r'= (\{.*\});', open(js).read())[1]) if os.path.exists(js) else {}
    head = np.zeros((int(.10 * SR), 2)); head[int(.02 * SR):int(.02 * SR) + 40] = .9; parts, t, tab = [head], .08, {}      # 脈衝在 .02，內容從脈衝後 .08 秒開始
    for name, fs in items.items():
        tab[name] = []
        for f in fs:
            x = f(); tab[name].append([round(t, 5), round(len(x) / SR, 5)]); parts += [x, np.zeros((int(.05 * SR), 2))]; t += len(x) / SR + int(.05 * SR) / SR
    x = np.concatenate(parts).astype(np.float32); x = x if ch == 2 else x.mean(1, keepdims=True)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', str(ch), '-i', '-', '-c:a', 'libmp3lame', '-b:a', br, f'{OUT}/sfx/{bank}.mp3'], input=x.tobytes(), check=True)
    table[bank] = tab; print(bank, f'{t:.0f} 秒', os.path.getsize(f'{OUT}/sfx/{bank}.mp3') // 1024, 'KB')
    if keep: x.tofile(f'/tmp/{bank}.f32')
    open(js, 'w').write('// 由 tools/sfx 產生：每段音效在 sfx/*.mp3 裡的 [起點秒, 長度秒]，從開頭的對位脈衝後 0.08 秒算起\nwindow.LunSfx = ' + json.dumps(table) + ';\n')

if __name__ == '__main__':
    for bank, (ch, br, items) in BANK.items(): write_bank(bank, ch, br, items, '-w' in sys.argv)
