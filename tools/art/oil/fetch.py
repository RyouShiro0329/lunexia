# 下載厚塗寫實用到的實拍素材到 $OIL_SRC（預設 /tmp/oil_src）。全部是 CC0（可商用、可再散布、不用署名）：
#   https://polyhaven.com/license 、https://docs.ambientcg.com/license/
# 用法：python3 fetch.py，接著依序跑 photo.py、paint.py、small.py、trees.py，再照 import.gd 開頭寫的匯入
import json, os, subprocess, zipfile
from concurrent.futures import ThreadPoolExecutor
from brush import SRC
TEX = ['reed_roof_04', 'weathered_planks', 'worn_plaster_wall', 'brown_mud_dry', 'forest_leaves_02', 'leafy_grass', 'rock_face_03', 'pine_bark', 'japanese_stone_wall', 'grey_roof_tiles', 'grey_roof_tiles_02', 'metal_plate_02', 'rust_coarse_01', 'hessian_230']
MDL = [('fir_tree_01', 'twig_diff', '2k', 'jpg'), ('fir_tree_01', 'twig_alpha', '2k', 'png'), ('grass_medium_01', 'Diffuse', '2k', 'jpg'), ('grass_medium_01', 'Alpha', '2k', 'png'), ('grass_bermuda_01', 'Diffuse', '1k', 'jpg'), ('grass_bermuda_01', 'Alpha', '1k', 'png'), ('fern_02', 'Diffuse', '1k', 'jpg'), ('fern_02', 'Alpha', '1k', 'png')]
LEAF = ['LeafSet010', 'LeafSet021', 'LeafSet024', 'Foliage002']
curl = lambda *a: subprocess.run(['curl', '-sfL', '-m', '120', *a], capture_output=True, check=True).stdout
info = lambda n: json.loads(curl('https://api.polyhaven.com/files/' + n))
def tex(n): d = info(n); [curl('-o', f'{SRC}tex/{n}_{k}.jpg', d[k]['1k']['jpg']['url']) for k in ('Diffuse', 'nor_gl', 'Rough', 'AO')]
def mdl(a): n, k, s, e = a; curl('-o', f'{SRC}mdl/{n}__{k}{"_2k" if s == "2k" else ""}.{e}', info(n)[k][s][e]['url'])
def leaf(n): z = f'{SRC}leaf/{n}.zip'; curl('-o', z, f'https://ambientcg.com/get?file={n}_1K-JPG.zip'); zipfile.ZipFile(z).extractall(f'{SRC}leaf/{n}')
for d in ('tex', 'mdl', 'leaf'): os.makedirs(SRC + d, exist_ok=True)
with ThreadPoolExecutor(8) as p: [q.result() for q in [p.submit(tex, n) for n in TEX] + [p.submit(mdl, a) for a in MDL] + [p.submit(leaf, n) for n in LEAF]]
print('ok', len(TEX) + len(MDL) + len(LEAF))
