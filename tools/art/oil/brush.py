# 厚塗寫實貼圖共用的工具：讀素材、把照片併成筆觸、把一片片葉子貼成一張
import math, os
import numpy as np, cv2
SRC = os.environ.get('OIL_SRC', '/tmp/oil_src') + '/'; OUT = os.environ.get('OIL_OUT', '/tmp/oil_out') + '/'
LUM = np.array([.11, .59, .30], np.float32)                        # cv2 的順序是藍綠紅
lum = lambda c: c.astype(np.float32) @ LUM

def kuwa(im, r, q=6.):
    """Kuwahara 濾鏡：八個扇形各算平均與變異數，越平的扇形說話越大聲，細碎的雜訊就併成一筆一筆。四邊相接，所以先補邊"""
    p = 2 * r; s = cv2.copyMakeBorder(im, p, p, p, p, cv2.BORDER_WRAP).astype(np.float32); s = s[..., None] if s.ndim == 2 else s
    y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32); d = np.hypot(x, y); a = np.arctan2(y, x); num = 0; den = 0
    for i in range(8):
        k = np.cos(np.clip((a - i * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi, -np.pi / 4, np.pi / 4) * 2) ** 2 * (d <= r) * np.exp(-d * d / (2 * (r * .55) ** 2)); k[r, r] = .25; k /= k.sum()
        m = np.dstack([cv2.filter2D(s[..., c], -1, k) for c in range(s.shape[2])]); v = sum(np.maximum(cv2.filter2D(s[..., c] ** 2, -1, k) - m[..., c] ** 2, 0) for c in range(s.shape[2]))
        w = 1 / (1 + (v / 40) ** (q / 2)); num = num + m * w[..., None]; den = den + w
    o = (num / den[..., None])[p:-p, p:-p]; return o[..., 0] if im.ndim == 2 else o
def sharp(c, s=1.6, k=.8):
    p = 16; b = cv2.copyMakeBorder(c.astype(np.float32), p, p, p, p, cv2.BORDER_WRAP); return c + (b - cv2.GaussianBlur(b, (0, 0), s))[p:-p, p:-p] * k
def blur(z, s, p=None):                                            # 四邊相接的模糊
    p = p or int(s * 4) + 2; return cv2.GaussianBlur(cv2.copyMakeBorder(z, p, p, p, p, cv2.BORDER_WRAP), (0, 0), s)[p:-p, p:-p]
def noise(r, h, w, s):                                             # 四邊相接的雲狀雜訊，平均 0、標準差 1
    n = blur(r.normal(size=(h, w)).astype(np.float32), s, min(h, w) // 2); return (n - n.mean()) / n.std()

def parts(c, a, th=2500, tone=lum):
    """把一張圖裡的每一片葉子切開，每片給（明暗, 透明度）"""
    k, lb, st, _ = cv2.connectedComponentsWithStats((a > 100).astype(np.uint8)); o = []
    for i in range(1, k):
        x, y, w, h, s = st[i]
        if s > th: o.append((tone(c[y:y + h, x:x + w]), ((lb[y:y + h, x:x + w] == i) * a[y:y + h, x:x + w]).astype(np.float32)))
    return o
def leafset(n): d = f'{SRC}leaf/{n}/{n}_1K-JPG_'; return parts(cv2.imread(d + 'Color.jpg'), cv2.imread(d + 'Opacity.jpg', 0))

class Sheet:
    """一張空白的圖，葉子一片一片往上貼：c 明暗、g 每片自己的色差、a 透明度"""
    def __init__(s, w, h): s.c = np.zeros((h, w), np.float32); s.g = np.zeros((h, w), np.float32) + 128; s.a = np.zeros((h, w), np.float32); s.w, s.h = w, h
    def put(s, r, p, x, y, size, ang, v=1., hue=None, box=None, ax=.5, ay=.5, flip=False, add=0.):     # size 是長邊幾像素，v 是明暗倍率，ax、ay 是貼著哪一點轉
        c, a = p; h, w = a.shape; k = size / max(h, w); ca, sa = math.cos(ang) * k, math.sin(ang) * k; f = -1 if flip else 1
        A = np.array([[ca * f, -sa, x - ca * f * w * ax + sa * h * ay], [sa * f, ca, y - sa * f * w * ax - ca * h * ay]], np.float32)
        x0, y0, x1, y1 = box or (0, 0, s.w, s.h); A[0, 2] -= x0; A[1, 2] -= y0; z = (x1 - x0, y1 - y0)
        src = cv2.GaussianBlur(c, (0, 0), max(.01, .35 / k)) if k < .6 else c; sa_ = cv2.GaussianBlur(a, (0, 0), max(.01, .35 / k)) if k < .6 else a
        q = cv2.warpAffine(src, A, z, flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); m = cv2.warpAffine(sa_, A, z, flags=cv2.INTER_LINEAR) / 255
        C, G, B = s.c[y0:y1, x0:x1], s.g[y0:y1, x0:x1], s.a[y0:y1, x0:x1]; C[:] = C * (1 - m) + (q * v + add) * m; G[:] = G * (1 - m) + (hue if hue is not None else r.uniform(60, 196)) * m; B[:] = np.maximum(B, m * 255)
def bleed(c, a, s=9):
    """透明的地方填上旁邊的顏色，縮小之後邊緣才不會泛黑或泛白"""
    m = (a > 40).astype(np.float32); c = c if c.ndim == 3 else c[..., None]; w = cv2.GaussianBlur(m, (0, 0), s)
    f = np.dstack([np.where(m > 0, c[..., i], np.where(w > 1e-3, cv2.GaussianBlur(c[..., i] * m, (0, 0), s) / np.maximum(w, 1e-3), c[..., i][m > 0].mean())) for i in range(c.shape[2])]); return f if f.shape[2] > 1 else f[..., 0]
def save(n, c, a=None):
    os.makedirs(OUT, exist_ok=True); c = np.clip(c, 0, 255).astype(np.uint8); cv2.imwrite(OUT + n + '.png', c if a is None else np.dstack([c, np.clip(a, 0, 255).astype(np.uint8)]))
