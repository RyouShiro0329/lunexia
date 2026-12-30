#!/usr/bin/env python3
"""用 ImageMagick 將 B+C 原始圖格編成方形、圓形圖集。"""
import json, pathlib, re, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parents[2]
COLS,CELL,PAD=28,128,3
SIZE=CELL-2*PAD
FRAMES=["_plate","_ring","_ringc"]
APPROVED={"w-katana":(0,0),"w-great":(1,0),"t-tusk":(2,0),"rift":(0,1),"w-bolt":(1,1),"b-three":(2,1),"s-poke":(3,1),"m-half":(0,2),"d-cleft":(1,2),"eye":(3,2)}
def mg(*args): subprocess.run(["magick",*map(str,args)],check=True)
def source(stem):
    for ext in (".webp",".png"):
        p=HERE/(stem+ext)
        if p.exists(): return p
    raise FileNotFoundError(stem)
tiles={name:(ROOT/"assets/ui/pics.png",(i*192+4,4,184,184)) for i,name in enumerate(FRAMES)}
for name,(c,r) in APPROVED.items():
    tiles[name]=(source("approved"),([83,432,781,1130][c],[16,355,674][r],320,[312,294,313][r]))
for i,batch in enumerate(json.loads((HERE/"manifest.json").read_text())):
    p=source(f"sheets/{i:02d}")
    w,h=map(int,subprocess.check_output(["magick","identify","-format","%w %h",str(p)],text=True).split())
    for j,tile in enumerate(batch["tiles"]):
        name=tile["id"]
        assert name not in tiles,name
        x,y=round((j%5)*w/5),round((j//5)*h/5)
        x2,y2=round((j%5+1)*w/5),round((j//5+1)*h/5)
        tiles[name]=(p,(x+2,y+2,x2-x-4,y2-y-4))
required=set(json.loads(re.search(r"const IDS := (\[.*\])",(ROOT/"src/ui/icon_ids.gd").read_text()).group(1)))
required-={p.stem for p in (HERE.parent/"med").glob("*.webp")}      # 還在用暫代圖的
assert required<=tiles.keys(),required-tiles.keys()
ids=list(tiles)+["hud-"+x for x in tiles if x not in FRAMES]
with tempfile.TemporaryDirectory() as d:
    tmp=pathlib.Path(d); mask=tmp/"mask.png"
    mg("-size",f"{SIZE}x{SIZE}","xc:none","-fill","white","-draw",f"circle {(SIZE-1)/2},{(SIZE-1)/2} {(SIZE-1)/2},1",mask)
    def render(pair):
        name,(p,(x,y,w,h))=pair; raw=tmp/f"{name}-raw.png"
        mg(p,"-crop",f"{w}x{h}+{x}+{y}","+repage","-resize",f"{SIZE}x{SIZE}!",raw)
        mg(raw,"-background","none","-gravity","center","-extent",f"{CELL}x{CELL}",tmp/f"{name}.png")
        if name not in FRAMES:
            mg(raw,mask,"-alpha","set","-compose","CopyOpacity","-composite","-compose","Over","-background","none","-gravity","center","-extent",f"{CELL}x{CELL}",tmp/f"hud-{name}.png")
    with ThreadPoolExecutor(max_workers=6) as pool: list(pool.map(render,tiles.items()))
    blank=tmp/"blank.png"; mg("-size",f"{CELL}x{CELL}","xc:none",blank)
    paths=[tmp/f"{x}.png" for x in ids]+[blank]*(-len(ids)%COLS)
    mg("montage",*paths,"-tile",f"{COLS}x","-geometry",f"{CELL}x{CELL}+0+0","-background","none",tmp/"atlas.png")
    mg(tmp/"atlas.png","-quality","90","-define","webp:method=4",ROOT/"assets/ui/bc_pics.webp")
(ROOT/"src/ui/pic_ids.gd").write_text("extends RefCounted\n## 由 tools/art/bc_icons/build.py 產生。\n\n"+f"const COLS := {COLS}\nconst CELL := {CELL}\nconst PAD := {PAD}\n"+"const IDS := "+json.dumps(ids)+"\n")
print(f"完成：{len(tiles)} 個原圖、{len(ids)} 個格位。")
