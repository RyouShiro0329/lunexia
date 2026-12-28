# 厚塗寫實的貼圖第一步：把實拍素材（Poly Haven、ambientCG，都是 CC0，見 fetch.py）裁好、調好明暗，存到 $OIL_OUT/photo。法線與粗糙度併成一張 *_n，第二步畫筆觸時當成高低起伏的材料
import math, os
import numpy as np, cv2
import brush
from brush import SRC, lum, parts, leafset, Sheet, bleed, save
R = np.random.default_rng(11); T = SRC + 'tex/'; M = SRC + 'mdl/'; brush.OUT += "photo/"
rd = lambda p, f=1: cv2.imread(p, f)
def seam(im,p):
    h,w=im.shape[:2]; s=np.roll(im,(h//2,w//2),(0,1)); y=np.minimum(np.arange(h),np.arange(h)[::-1])[:,None]; x=np.minimum(np.arange(w),np.arange(w)[::-1])[None]; k=np.clip(np.minimum(x,y)/p,0,1)[...,None]; return im*k+s*(1-k)
def flat(im,s=90,k=.7):               # 去掉大塊的明暗，重複鋪才看不出格子
    b=cv2.GaussianBlur(cv2.copyMakeBorder(im,s*2,s*2,s*2,s*2,cv2.BORDER_WRAP),(0,0),s)[s*2:-s*2,s*2:-s*2]; return im-(b-im.reshape(-1,3).mean(0))*k
def photo(n,src,mean,sat=1.,con=1.,crop=None,size=1024,ao=.8,ns=512,pad=60,tint=None,fk=(90,.7)):
    c=rd(T+src+'_Diffuse.jpg').astype(np.float32); q=rd(T+src+'_AO.jpg',0).astype(np.float32)/255; N=rd(T+src+'_nor_gl.jpg').astype(np.float32); g=rd(T+src+'_Rough.jpg',0).astype(np.float32)
    c*=(1-ao+ao*q/q.mean()).clip(0,1.3)[...,None]; N[...,0]=g
    if crop:
        y0,y1,x0,x1=[int(v*1024) for v in crop]; c,N=seam(c[y0:y1,x0:x1],pad),seam(N[y0:y1,x0:x1],pad)
    c=flat(c,*fk); y=c@np.array([.11,.59,.30],np.float32); c=y[...,None]+(c-y[...,None])*sat; m=c.reshape(-1,3).mean(0); c=(c-m)*con+m; c*=mean/(c@np.array([.11,.59,.30],np.float32)).mean()
    if tint is not None: c*=np.array(tint[::-1],np.float32)
    s=(size,size) if np.isscalar(size) else size; save(n,cv2.resize(c,s,interpolation=cv2.INTER_AREA)); save(n+'_n',cv2.resize(N,(ns,ns) if np.isscalar(size) else (size[0]//2,size[1]//2),interpolation=cv2.INTER_AREA))
photo('thatch','reed_roof_04',96,.95,1.1,crop=(.13,1,0,1),pad=90,tint=(1.05,1,.90),fk=(38,.92))
photo('plank','weathered_planks',84,.95,1.35,tint=(1.06,1,.92))
photo('plaster','worn_plaster_wall',146,.7,.8,crop=(0,1,0,.62),size=512,pad=70,tint=(1.05,1,.92))
photo('dirt','brown_mud_dry',96,.85,1.05)
photo('litter','forest_leaves_02',98,.95,1.05)
photo('grass','leafy_grass',98,1.0,1.1)
photo('rock','rock_face_03',118,.35,1.25)
photo('bark','pine_bark',84,.45,1.3,size=(512,1024))
photo('brick','japanese_stone_wall',112,.6,1.2,size=512)
photo('kawara','grey_roof_tiles',92,.55,1.2,size=512)
photo('shingle','grey_roof_tiles_02',88,.5,1.15,size=512)
# ---------- 枝葉
def shade(s, k): s.c *= k
def keep(s, n, mean=112, std=44):                                  # 枝葉：紅＝明暗、綠＝每片葉子自己的色差，顏色由著色器上
    m = s.a > 40; w = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 9); f = lambda q: np.where(m, q, cv2.GaussianBlur(q * m, (0, 0), 9) / np.maximum(w, 1e-3) * (w > 1e-3) + (w <= 1e-3) * q[m].mean())
    c = f(s.c); g = f(s.g); q = c[s.a > 128]; c = (c - q.mean()) / q.std() * std + mean; save(n, np.dstack([np.zeros_like(c), g, c]), s.a)
S=Sheet(1024,1024)
fd=rd(M+'fir_tree_01__twig_diff_2k.jpg'); fa=rd(M+'fir_tree_01__twig_alpha_2k.png',0); fa[:, :330]=0; fa[1560:]=0; tw=parts(fd,fa,30000); tw.sort(key=lambda p:-p[1].size)
box=(0,0,1024,496)                    # 上半：針葉枝，從左邊的樹幹往右長
for i in range(15):
    for sd in(-1,1):
        x=20+i*62+R.uniform(-10,10); pr=x/1024; ln=(300-205*pr**1.2)*min(1,.5+x/300)*R.uniform(.85,1.08); a=math.pi/2+sd*(math.radians(62)-.45*pr)+R.normal()*.08
        S.put(R,tw[i%min(2,len(tw))],x,246,ln,a,(.80 if sd>0 else 1.05)*R.uniform(.9,1.1),box=box,ax=.5,ay=.97,flip=R.random()<.5)
S.put(R,tw[0],760,246,300,math.pi/2,1.15,box=box,ax=.5,ay=.97)
gl=leafset('LeafSet024'); mp=leafset('LeafSet010')+leafset('LeafSet021')[:3]
mp=[(c/c[a>128].mean()*120,a) for c,a in mp]; gl=[(c/c[a>128].mean()*120,a) for c,a in gl]
for h,(P,sz) in enumerate(((gl,(30,46)),(mp,(36,56)))):      # 一團葉子＝十幾根小枝，每根小枝上的葉尖都往下垂，底層暗、上層亮，中間留洞
    bx=(512*h,512,512*h+512,1024); cx,cy=256+512*h,762; tw_=[]
    for i in range(46):
        a=R.uniform(0,2*math.pi); d=205*R.random()**.55*(1+.13*math.sin(a*4+h)); tw_.append((cx+math.cos(a)*d,cy+math.sin(a)*d*.86,a,i/46))
    for x,y,a,z in tw_:
        for q in range(15):
            u,v=R.normal(0,30),R.normal(0,19); S.put(R,P[R.integers(len(P))],x+u,y+v,R.uniform(*sz),math.pi+R.normal()*.75+.35*math.cos(a),(.40+.62*z)*R.uniform(.78,1.2)*(1-(y+v-cy)/800),box=bx,ax=.5,ay=.8)
keep(S,'branch',112,46)
# ---------- 草。grass_medium_01 圖下緣有幾叢現成的草
gd=rd(M+'grass_medium_01__Diffuse_2k.jpg'); ga=rd(M+'grass_medium_01__Alpha_2k.png',0); H=ga.shape[0]; y0=int(H*.755)
cl=parts(gd[y0:],cv2.dilate(ga[y0:],np.ones((1,1),np.uint8)),14000); cl=[p for p in cl if p[1].shape[1]>p[1].shape[0]*.8]
gb=rd(M+'grass_bermuda_01__Diffuse.jpg'); bb=rd(M+'grass_bermuda_01__Alpha.png',0); bl=parts(gb[:, :940],bb[:, :940],1500); tall=[p for p in bl if p[1].shape[0]>p[1].shape[1]*1.15 and (p[1]>100).mean()>.05 and p[1].shape[1]>40]
fo=rd(SRC+'leaf/Foliage002/Foliage002_1K-JPG_Color.jpg'); fp=rd(SRC+'leaf/Foliage002/Foliage002_1K-JPG_Opacity.jpg',0); sd=parts(fo,fp,800)
def tuft(n,W,H,N,seeds=0):
    s=Sheet(W,H); cc=[(c/c[a>128].mean()*110,a) for c,a in cl]; tt=[(c/c[a>128].mean()*110,a) for c,a in tall]
    for i in range(N):
        z=R.uniform(.55,1.0)*(.75+.25*i/N); p=cc[R.integers(len(cc))]; h,w=p[1].shape; k=H*z/h; s.put(R,p,R.uniform(W*.12,W*.88),H+4,max(h,w)*k,R.normal()*.10,(.62+.5*i/N)*R.uniform(.9,1.1),ax=.5,ay=1.0,flip=R.random()<.5)
    for i in range(N): p=tt[R.integers(len(tt))]; s.put(R,p,R.uniform(W*.08,W*.92),H+2,H*R.uniform(.6,.95),R.normal()*.14,(.8+.4*i/N),ax=.5,ay=1.0,flip=R.random()<.5)
    for i in range(seeds): p=sd[R.integers(len(sd))]; s.put(R,p,R.uniform(W*.1,W*.9),H+2,H*R.uniform(.8,1.04),R.normal()*.13,.95,hue=230,ax=.5,ay=1.0)
    y=np.linspace(1.12,.55,H)[:,None]; shade(s, y); keep(s,n,104,44)
tuft('tuft',768,256,16); tuft('tuft2',768,352,14,14)
fe=parts(rd(M+'fern_02__Diffuse.jpg'),rd(M+'fern_02__Alpha.png',0),9000); fe=[p for p in fe if p[1].shape[0]>p[1].shape[1]*1.8]; s=Sheet(768,448)
for i,a in enumerate(np.concatenate([np.linspace(-1.35,1.35,9),np.linspace(-1.0,1.0,6)])): s.put(R,fe[i%len(fe)],384,440,R.uniform(330,420),a,.7+.035*i,ax=.5,ay=1.0)
keep(s,'fern',108,42)
s=Sheet(768,768)
for i in range(74):
    a=R.uniform(0,2*math.pi); d=300*R.random()**.55; x,y=384+math.cos(a)*d,400+math.sin(a)*d*.84; z=i/74
    for q in range(14): u,v=R.normal(0,34),R.normal(0,24); s.put(R,gl[R.integers(len(gl))],x+u,y+v,R.uniform(34,52),R.normal()*.9+.5*math.cos(a),(.38+.62*z)*R.uniform(.8,1.2)*(1-(y+v-400)/1200))
keep(s,'bush',108,44)
