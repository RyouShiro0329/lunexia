# 像素寫實畫風的貼圖。植物與地面只畫明暗（紅色分量），顏色由著色器依地點上色。用法：python3 textures_pix.py
import numpy as np, os
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../assets/pix/tex'); os.makedirs(OUT,exist_ok=True)
R=np.random.default_rng(11)
def noise(n,f,seed,m=None):
    m=m or n; r=np.random.default_rng(seed); fy=max(1,round(f*m/n)); g=r.random((fy,f))
    def ax(N,F): t=np.arange(N)*F/N; i=t.astype(int); u=t-i; return i,(i+1)%F,u*u*(3-2*u)
    i,j,u=ax(n,f); a,b,w=ax(m,fy); T=g[np.ix_(a,i)]*(1-u)+g[np.ix_(a,j)]*u; B=g[np.ix_(b,i)]*(1-u)+g[np.ix_(b,j)]*u; return T*(1-w[:,None])+B*w[:,None]
def fbm(n,f,seed,o=4,m=None): return sum(noise(n,f*2**k,seed+k,m)*.55**k for k in range(o))/sum(.55**k for k in range(o))
def nm(a): return (a-a.min())/(a.max()-a.min())
def hx(h): return np.array([(h>>16)&255,(h>>8)&255,h&255],float)
def pal(v,cols): c=np.array([hx(x) for x in cols]); return c[np.clip((v*len(cols)).astype(int),0,len(cols)-1)]
def save(name,im,al=None):
    im=np.clip(im,0,255).astype(np.uint8); im=np.dstack([im]*3) if im.ndim==2 else im
    if al is not None: im=im.copy(); im[~al]=im[al].mean(0).astype(np.uint8); im=np.dstack([im,al.astype(np.uint8)*255])
    Image.fromarray(im).save(f'{OUT}/{name}.webp',lossless=True); print(name,im.shape)
# ---- 草地：色塊打底，疊短草筆觸和落葉點
n=128; v=nm(fbm(n,5,1))*.62+nm(fbm(n,20,9,2))*.30; v=np.round(nm(v)*6)/6*.62+.14
for _ in range(1500):
    x,y=R.integers(0,n,2); L=R.integers(2,5); s=v[y,x]+R.uniform(-.16,.22); dx=R.choice([-1,0,1])
    for k in range(L): v[(y-k)%n,(x+(k//2)*dx)%n]=np.clip(s+k*.035,.05,.95)
for _ in range(90): x,y=R.integers(0,n,2); v[y,x]=v[y,(x+1)%n]=R.choice([.9,.08])
save('grass',v*255)
# ---- 泥土：紫褐色，大片明暗，少量半埋的小石
v=nm(fbm(n,4,21))*.55+nm(fbm(n,14,33,3))*.45; v=nm(v)
d=pal(v*.98,[0x3b2c2b,0x4a3733,0x59433b,0x685046,0x776053,0x857060])
for _ in range(46):
    x,y=R.integers(0,n,2); w,h=R.integers(2,6),R.integers(2,4); b=hx([0x7a6b66,0x8c7d76,0x6a5e5e][R.integers(3)])
    for j in range(h):
        for i in range(w):
            if i in(0,w-1) and j in(0,h-1): continue
            d[(y+j)%n,(x+i)%n]=b*(1.10 if j==0 else .74 if j==h-1 else .96)
for _ in range(260): x,y=R.integers(0,n,2); d[y,x]*=R.choice([.8,1.13])
save('dirt',d)
# ---- 岩石：水平岩層、直向裂隙、風化斑點；對比低，遠看是一整塊
n=256; y,x=np.mgrid[0:n,0:n]; w1=fbm(n,3,41,4); w2=fbm(n,10,51,3); warp=(w1-.5)*46+(w2-.5)*12
st=np.sin((y+warp)*2*np.pi*7/n)*.5+.5; st2=np.sin((y+warp*1.6)*2*np.pi*17/n+1)*.5+.5
v=.50+.30*(w1-.5)*2+.16*(st-.5)+.10*(st2-.5)+.34*(w2-.5)
cr=np.abs(((x+(w1-.5)*80+(w2-.5)*26)*3/n)%1-.5); v=np.where(cr<.012+.02*(w2-.4),v-.26,v)
ed=(np.roll(v,1,0)-np.roll(v,-1,0)); v=v+np.clip(ed*2.2,-.16,.16)+(R.random((n,n))<.03)*-.10+(R.random((n,n))<.03)*.08
save('rock',pal(np.clip(nm(v)*.9+.04,0,.99),[0x4b4757,0x5c5766,0x6e6874,0x807a83,0x928b90,0xa49c9d,0xb5ada9,0xc5bdb4]))
# ---- 樹皮：紅褐直向厚片
w,h=64,128; r=np.random.default_rng(4); v=np.full((h,w),.5)
c=nm(fbm(w,8,61,3,h)); x=np.arange(w)[None]; y=np.arange(h)[:,None]
g=np.abs((((x+ (fbm(w,4,71,2,h)-.5)*14)*7/w)%1)-.5); v=.40+.5*c+.12*np.sin(y*.5+np.floor((x*7/w))*2.1); v=np.where(g>.43,.04,np.where(g>.36,v-.16,v))
b=((y+np.floor(x*7/w)*37+(c*9))%31)<1.6; v=np.where(b,v*.45,v)
save('bark',pal(np.clip(v,0,.99),[0x231a20,0x3a2829,0x523633,0x6a463d,0x7f5848,0x946b57]))
# ---- 枝葉圖集 128×128：上半雲杉（平伸、小枝下垂），下半松樹（一團團往上翹的針葉）
W=128; A=np.zeros((W,W)); M=np.zeros((W,W),bool)
def px(x,y,s,lo,hi):
    x=int(x);y=int(y)
    if 0<=x<W and lo<=y<hi: A[y,x]=np.clip(s,.04,.97); M[y,x]=True
r=np.random.default_rng(6); tw=[]
for x0 in range(4,124,5):                                                         # 雲杉：由左（樹幹）往右，每根小枝短、往外斜，針葉成梳狀
    L=27*min(1,(x0+16)/44)*(1-max(0,(x0-60)/72)**1.5)
    for s in(-1,1): tw.append((x0+r.uniform(-1.5,1.5),s,max(4,L*r.uniform(.6,1.1))))
r.shuffle(tw)
for x0,s,L in tw:
    lum=r.uniform(-.08,.08)
    for t in np.arange(0,L,.7):
        cx=x0+t*.62; cy=32+s*t*.86; u=t/L
        for k in range(-2,3):
            if abs(k)>2.6*(1-u*.75): continue
            if (int(t*1.4)+k)%4==0: continue
            px(cx+k*.5,cy+k*s*-.7,.26+.44*u+lum-.07*abs(k)+r.uniform(-.06,.06),0,63)
for x0 in range(0,112): px(x0,32,.10,0,63); px(x0,31,.16,0,63) if x0<70 else 0
cl=[(18,103,9),(30,92,11),(34,110,10),(47,98,12),(50,113,9),(62,90,11),(66,104,13),(80,94,12),(84,108,11),(97,99,12),(104,88,8),(108,107,9),(116,97,8)]
for x0 in range(0,100): px(x0,100-6*np.sin(x0/36),.08,66,128); px(x0,101-6*np.sin(x0/36),.05,66,128) if x0<60 else 0
for cx,cy,q in cl:                                                                 # 松樹：針葉團，上緣受光
    for _ in range(int(q*q*1.5)):
        a=r.uniform(0,2*np.pi); d=q*np.sqrt(r.random()); x1,y1=cx+np.cos(a)*d,cy+np.sin(a)*d*.72; e=np.arctan2(y1-cy-5,x1-cx+3)
        for k in range(4): px(x1+np.cos(e)*k,y1+np.sin(e)*k,.46-.030*(y1-cy)+k*.05+r.uniform(-.05,.05),66,128)
save('branch',A*255,M)
# ---- 草叢：兩格寬的葉片，根部暗、尖端亮
def blades(name,w,h,nb,seed,hmin,flw=None,seedh=0):
    A=np.zeros((h,w)); M=np.zeros((h,w),bool); r=np.random.default_rng(seed); F={}
    for i in range(nb):
        x=r.integers(1,w-2); L=int(h*r.uniform(hmin,1.0)*(1-.45*abs(x/w-.5)*2)); ln=r.choice([-1,0,0,1]); l=r.uniform(-.09,.09)
        for k in range(L):
            q=x+ln*int(k*k/(h*1.6)); y=h-1-k
            for e in((0,1) if k<L*.6 else (0,)):
                if 0<=q+e<w: A[y,q+e]=np.clip(.18+.58*k/h+l+(.05 if e==0 else -.05),.04,.95); M[y,q+e]=True
        if seedh and i%3==0 and 0<=q<w: A[max(0,y-1),q]=.96; M[max(0,y-1),q]=True; A[y,q]=.90
        if flw and i%flw[1]==0:
            for a,b in((0,0),(-1,0),(1,0),(0,-1),(-1,-1),(1,-1),(-2,-1),(2,-1)): F[max(0,y+b),min(w-1,max(0,q+a))]=flw[0][(a+b)%len(flw[0])]
            F[y,q]=0xe6c34a if a==9 else flw[0][0]
    if not flw: save(name,A*255,M); return
    c=pal(A,[0x1f3328,0x2b4430,0x3a5738,0x4d6b40,0x62804a]); 
    for (y,x),k in F.items(): c[y,x]=hx(k); M[y,x]=True
    save(name,c,M)
blades('tuft',48,16,34,3,.45); blades('tuft2',48,22,30,4,.5,seedh=1); blades('flower',40,22,16,5,.55,((0x6a53b8,0x8a74d6,0x4d3a95),3))
# ---- 蕨葉
w,h=48,28; A=np.zeros((h,w)); M=np.zeros((h,w),bool); r=np.random.default_rng(8)
for a in np.linspace(-1.25,1.25,7):
    L=25*(1-.12*abs(a))
    for t in np.arange(0,1,.03):
        x=w/2+np.sin(a)*L*t*.92; y=h-1-(np.cos(a)*L*t*1.15+L*.34*t*(1-t)*2-abs(a)*7*t*t); 
        for k in range(-int(4*(1-t)+1),int(4*(1-t)+2)):
            if int(t*34)%2 and k: continue
            X,Y=int(x+k*np.cos(a)),int(y+k*np.sin(a)*.6+abs(k)*.5)
            if 0<=X<w and 0<=Y<h: A[Y,X]=np.clip(.22+.46*t+.05*(k<0)-(k==0)*.12+r.uniform(-.04,.04),.05,.95); M[Y,X]=True
save('fern',A*255,M)
# ---- 灌木葉團
w=48; A=np.zeros((w,w)); M=np.zeros((w,w),bool); r=np.random.default_rng(9)
for _ in range(330):
    a=r.uniform(0,6.283); d=21*np.sqrt(r.random()); x=w/2+np.cos(a)*d; y=w/2+np.sin(a)*d*.9; s=.52-.42*(y-w/2)/w-.10*(d/21)+r.uniform(-.13,.13)
    for q,(i,j) in enumerate(((0,0),(1,0),(0,1),(-1,0),(1,-1))):
        X,Y=int(x+i),int(y+j)
        if 0<=X<w and 0<=Y<w: A[Y,X]=np.clip(s+(.10 if q in(0,4) else 0),.05,.95); M[Y,X]=True
save('bush',A*255,M)
# ---- 木板：偏紅的老木頭，板與板的落差小、木紋長，邊角磨亮
n=64; im=np.zeros((n,n,3)); W_=[0x33231f,0x4c342c,0x624339,0x785445,0x8d6853,0xa57d62]; r=np.random.default_rng(41)
for k in range(8):
    b=r.uniform(-.09,.09); g=noise(n,16,50+k,64)[:, :8]*.30+np.repeat(r.random(8)[None],n,0)*.26+noise(8,2,60+k,n)*.24+.16+b; im[:,k*8:k*8+8]=pal(np.clip(g,.02,.98),W_)
    cut=int(r.integers(6,58)); im[cut,k*8:k*8+8]=hx(W_[0]); im[(cut+1)%n,k*8+1:k*8+7]=hx(W_[5]); im[:,k*8]=hx(W_[0]); im[:,k*8+1]=pal(np.clip(g[:,1]+.16,0,.99),W_)
    for q in(2,5):
        im[(cut-3)%n,k*8+q]=im[(cut+4)%n,k*8+q]=hx(0x1f1618)
save('plank',im)
# ---- 石牆：大小不一的石塊，灰紫底、少數偏暖，轉角磨圓，縫裡長一點苔
im=np.zeros((n,n,3))+hx(0x3b3845); r=np.random.default_rng(17); mo=nm(fbm(n,6,71,3)); gr=nm(fbm(n,20,77,2))
S_=[[0x5b5768,0x6b6677,0x7d7886,0x8f8a95,0xa39ea6],[0x64594f+0x000a10,0x776b66,0x8a7d75,0x9c8f86,0xb0a49a],[0x525466,0x616577,0x737888,0x868c9a,0x9aa1ac]]
y=0
for h in(8,9,7,10,8,7,8,7):
    x=int(r.integers(0,9)); x0=x; seg=[]
    while x<x0+n: w=min(int(r.integers(7,16)),x0+n-x); w=x0+n-x if x0+n-x-w<6 else w; seg.append((x,w)); x+=w
    for x,w in seg:
        P_=S_[r.choice(3,p=[.6,.16,.24])]; b=r.uniform(-.14,.14)
        for j in range(h-1):
            for i in range(w-1):
                if (i in(0,w-2)) and (j in(0,h-2)): continue
                v=.42+b+.34*(gr[(y+j)%n,(x+i)%n]-.5)+(.22 if j==0 or i==0 else 0)-(.24 if j==h-2 or i==w-2 else 0); im[(y+j)%n,(x+i)%n]=pal(np.clip(v,0,.99),P_)
    y+=h
ms=(mo>.80)&(gr>.35); im[ms]=im[ms]*.35+hx(0x4f5a3a)*.65; save('brick',im)
# ---- 屋瓦：木瓦片，灰紫褐，長短不齊
im=np.zeros((n,n,3)); R_=[0x25222c,0x34303c,0x443f4b,0x565059,0x6a636a,0x807880]; r=np.random.default_rng(23); gr=nm(fbm(n,20,88,2))
for row in range(8,-1,-1):
    o=4 if row%2 else 0; x=o
    while x<n+o:
        w=int(r.integers(5,9)); w=n+o-x if n+o-x-w<5 else w; L=8+int(r.integers(0,3)); b=r.uniform(.38,.76); y0=row*8-8
        for i in range(w):
            for j in range(L):
                v=b+.26*(gr[(y0+j)%n,(x+i)%n]-.5)-.030*(L-j)+(.20 if j==L-1 else 0)-(.28 if i==w-1 else 0); im[(y0+j)%n,(x+i)%n]=pal(np.clip(v,0,.99),R_)
        x+=w
mo=nm(fbm(n,5,93,3)); ms=(mo>.82)&(gr>.4); im[ms]=im[ms]*.4+hx(0x4c5639)*.6; save('shingle',im)
