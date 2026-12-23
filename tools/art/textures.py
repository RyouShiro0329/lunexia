# 產生像素材質（PNG）。用法：python3 textures.py
import numpy as np, os
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'tex'); os.makedirs(OUT,exist_ok=True)
R=np.random.default_rng(5)
def hx(h): return np.array([(h>>16)&255,(h>>8)&255,h&255],float)
def pal(v,cols):
    c=np.array([hx(x) for x in cols]); i=np.clip((v*len(cols)).astype(int),0,len(cols)-1); return c[i]
def noise(n,f,seed):          # 可無縫重複的平滑雜訊
    r=np.random.default_rng(seed); g=r.random((f,f)); t=np.arange(n)*f/n; i=t.astype(int); u=t-i; u=u*u*(3-2*u); j=(i+1)%f
    a=g[np.ix_(i,i)]*(1-u)+g[np.ix_(i,j)]*u; b=g[np.ix_(j,i)]*(1-u)+g[np.ix_(j,j)]*u
    return a*(1-u[:,None])+b*u[:,None]
def fbm(n,f,seed,o=4): return sum(noise(n,f*2**k,seed+k)*.5**k for k in range(o))/sum(.5**k for k in range(o))
def norm(a): return (a-a.min())/(a.max()-a.min())
def save(name,rgb,a=None):
    im=np.clip(rgb,0,255).astype(np.uint8)
    if a is not None:
        # 透明處填入平均色，縮小時邊緣才不會變黑
        m=a>0; im=im.copy(); im[~m]=im[m].mean(0).astype(np.uint8); im=np.dstack([im,(a>0).astype(np.uint8)*255])
    Image.fromarray(im).save(f'{OUT}/{name}.png')
def vor(n,k,seed,sx=1.,sy=1.):   # 可無縫重複的裂塊；回傳 最近距離、第二近、編號、位移
    r=np.random.default_rng(seed); p=r.random((k,2))*n; y,x=np.mgrid[0:n,0:n].astype(float); D=[];DX=[];DY=[]
    for q in p:
        dx=(x-q[0]+n/2)%n-n/2; dy=(y-q[1]+n/2)%n-n/2; D.append(np.hypot(dx*sx,dy*sy)); DX.append(dx); DY.append(dy)
    D=np.array(D); o=np.argsort(D,0); g=np.ogrid[0:n,0:n]
    return D[o[0],g[0],g[1]],D[o[1],g[0],g[1]],o[0],np.array(DX)[o[0],g[0],g[1]],np.array(DY)[o[0],g[0],g[1]]

n=128
# 草地：底色分塊加短草筆觸
v=norm(fbm(n,4,1))*.55+norm(fbm(n,16,9,3))*.3+R.random((n,n))*.1
g=pal(norm(v),[0x23512c,0x2b5f30,0x357036,0x42803a,0x4f8f3f])
for _ in range(900):
    x,y=R.integers(0,n,2); c=hx([0x5fa045,0x74ad4a,0x2a5b30,0x1f4a2c,0x8bbd58][R.choice(5,p=[.34,.2,.22,.18,.06])])
    for k in range(R.integers(2,5)): g[(y-k)%n,(x+(k//2)*(1 if x%2 else -1))%n]=c
save('grass',g)
# 泥土與碎石
v=norm(fbm(n,6,21))*.6+norm(fbm(n,24,33,2))*.3+R.random((n,n))*.12
d=pal(norm(v),[0x5e432d,0x6e5036,0x7e5e3f,0x8d6c49,0x9b7a55])
for _ in range(120):
    x,y=R.integers(0,n,2);w,h=R.integers(2,5),R.integers(2,4);c=hx([0x8f8b84,0x7a756f,0xa39f95][R.integers(3)])
    for j in range(h):
        for i in range(w):
            if (i in(0,w-1)) and (j in(0,h-1)) and w>2 and h>2: continue
            d[(y+j)%n,(x+i)%n]=c*(1.12 if j==0 else .72 if j==h-1 else 1)
save('dirt',d)
# 岩壁：層層裂塊，上緣受光、下緣陰影
f1,f2,idx,dx,dy=vor(n,46,3,.8,1.25); e=f2-f1; r=np.random.default_rng(8); tone=r.random(46)[idx]
sh=.5+.22*(tone-.5)-dy*.022-dx*.008+.22*(norm(fbm(n,12,51,3))-.5)
f1b,f2b,_,_,dyb=vor(n,190,6); sh+=-dyb*.018-(f2b-f1b<1.0)*.09
sh=np.where(e<1.6,.06,np.where(e<3.0,sh-.12,sh))
save('rock',pal(np.clip(sh,0,.999),[0x333d4c,0x444f5f,0x566272,0x6a7685,0x7f8a96,0x959fa8,0xadb5ba]))
# 樹皮：直向厚片
f1,f2,idx,dx,dy=vor(64,30,12,1.7,.55); e=f2-f1; tone=np.random.default_rng(2).random(30)[idx]
sh=.55+.35*(tone-.5)-dx*.05+.2*(norm(fbm(64,8,61,3))-.5); sh=np.where(e<1.5,.05,sh)
save('bark',pal(np.clip(sh,0,.999),[0x241b1a,0x382a26,0x4b3931,0x5e493d,0x72594a,0x876c59]))
# 石磚
N=64; im=np.zeros((N,N,3)); 
for row in range(8):
    y0=row*8; x=0 if row%2 else -5; rr=np.random.default_rng(row)
    while x<N-(0 if row%2 else 5):
        w=int(rr.choice([8,10,12,14])); 
        if (N-(0 if row%2 else 5))-(x+w)<6: w=(N-(0 if row%2 else 5))-x
        t=rr.random()
        for j in range(8):
            for i in range(w):
                s=.5+.3*(t-.5)+(.2 if j==1 else -.18 if j==6 else 0)+(.08 if i==1 else -.08 if i==w-2 else 0)+.12*(rr.random()-.5)
                if j in(0,) or i==0: s=.02
                im[y0+j,(x+i)%N]=pal(np.array([np.clip(s,0,.99)]),[0x3a3f49,0x555b66,0x6b717b,0x828890,0x989da2,0xb0b3b4])[0]
        x+=w
save('brick',im)
# 木板（直向）
im=np.zeros((N,N,3)); gr=norm(fbm(N,4,71,2))
for b in range(8):
    rr=np.random.default_rng(100+b); t=rr.random(); ph=rr.random()*9; cut=int(rr.integers(10,54))
    for y in range(N):
        for i in range(8):
            x=b*8+i; s=.5+.35*(t-.5)+.13*np.sin(i*1.9+np.sin(y*.13+ph)*1.6+ph)+.14*(rr.random()-.5)
            if i==0: s=.03
            elif i==1: s+=.15
            elif i==7: s-=.12
            if y==cut: s=.05
            if abs(y-cut) in(3,) and i in(2,5): s=.02
            im[y,x]=pal(np.array([np.clip(s,0,.99)]),[0x2e1f18,0x4a3222,0x5f412b,0x755236,0x8a6442,0xa07850])[0]
save('plank',im)
# 屋瓦（木片瓦）
im=np.zeros((N,N,3))
for row in range(6,-1,-1):
    y0=row*10-3; rr=np.random.default_rng(300+row)
    for b in range(8):
        t=rr.random(); L=12+int(rr.integers(-1,2)); x0=b*8+(4 if row%2 else 0)
        for j in range(L):
            for i in range(8):
                y=y0+j
                if not 0<=y<N: continue
                s=.5+.4*(t-.5)-.03*(10-j)+.12*(rr.random()-.5)+(-.4 if i==0 else 0)+(.2 if j==L-2 else 0)+(-.45 if j==L-1 else 0)
                im[y,(x0+i)%N]=pal(np.array([np.clip(s,0,.99)]),[0x1f2530,0x2e3644,0x3e4857,0x505b69,0x65707b,0x7c868d])[0]
save('shingle',im)

# ---- 透空貼圖 ----
G5=[0x143a2f,0x1c4d38,0x276241,0x357848,0x4a8f50,0x68a85c]
def leafpx(im,al,x,y,s):
    h,w=al.shape
    if 0<=x<w and 0<=y<h: im[y,x]=hx(G5[int(np.clip(s,0,.99)*6)]); al[y,x]=1
# 雲杉枝：由左(樹幹)往右伸，小枝左右分岔再下垂，每根小枝長滿短針
def branch(seed,w=96,h=56):
    im=np.zeros((h,w,3)); al=np.zeros((h,w)); rr=np.random.default_rng(seed); cy=h/2
    twigs=[]
    for x in range(8,w-4,4):
        L=(1-((x/w-.32)/.72)**2)*h*.50 if x>w*.3 else h*.50*(.45+.55*x/(w*.3))
        for s in(-1,1): twigs.append((x+rr.uniform(-1.5,1.5),s,L*rr.uniform(.72,1.05)))
    twigs+= [(w-15,0,13)]
    rr.shuffle(twigs)
    for x0,s,L in twigs:
        ax,ay=(.62,s*.80) if s else (1,0); lum=rr.uniform(-.08,.1)
        for t in np.arange(0,max(L,3),.8):
            px=x0+ax*t+.004*t*t; py=cy+ay*t; u=t/max(L,1)
            wd=2.7*(1-u*.65)
            for k in np.arange(-wd,wd+.1,.7):
                j=rr.uniform(-.8,.8)
                leafpx(im,al,int(px-ay*k+j+abs(k)*.7),int(py+ax*k),.30+.42*u+lum-.05*abs(k)+rr.uniform(-.13,.13)+(.0 if k<0 else -.08))
    for x in range(0,w-16):
        for k in range(2 if x<w*.5 else 1):
            if rr.random()<.72: im[int(cy)+k,x]=hx(0x4a382d if k==0 else 0x2e2320); al[int(cy)+k,x]=1
    return im,al
save('branch',*branch(4))
# 遠景整棵樹
def treeSprite(w=64,h=128):
    im=np.zeros((h,w,3)); al=np.zeros((h,w)); rr=np.random.default_rng(6)
    for y in range(int(h*.8),h):
        for x in range(w//2-2,w//2+2): im[y,x]=hx(0x3a2c28 if x<w//2 else 0x2a2020); al[y,x]=1
    tiers=13
    for i in range(tiers-1,-1,-1):
        u=i/(tiers-1); y0=int(3+u*h*.72); W=2+u**.85*w*.45
        for x in range(int(-W),int(W)+1):
            q=abs(x)/W; top=y0+q*W*.36; th=(8*(1-q*.75)+3)*(.6+.4*u)
            j=rr.integers(-1,3)
            for y in range(int(top),int(top+th)+j):
                leafpx(im,al,w//2+x,y,.30+.34*(1-(y-top)/(th+2))+(.08 if x<0 else -.06)+rr.uniform(-.14,.14))
    return im,al
save('fartree',*treeSprite())
# 草叢
def tuft(seed,w=48,h=32,cols=(0x24542d,0x357038,0x4b8a3e,0x6aa34a,0x93c062),nb=34,flower=None):
    im=np.zeros((h,w,3)); al=np.zeros((h,w)); rr=np.random.default_rng(seed)
    for b in range(nb):
        x0=rr.uniform(6,w-6); L=rr.uniform(.4,.97)*h*(1-.5*abs(x0/w-.5)); bend=rr.uniform(-.38,.38)+(x0/w-.5)*.5; d=rr.uniform(-.12,.12)
        for t in range(int(L)):
            u=t/L; x=int(x0+bend*t*u*1.0); y=h-1-t
            for k in range(2 if u<.55 else 1):
                if 0<=x+k<w: im[y,x+k]=hx(cols[int(np.clip(u*.9+d+(.1 if k==0 else -.08),0,.99)*5)]); al[y,x+k]=1
        if flower and b%5==0 and 1<=x<w-2 and 2<=y:
            for a_,b_,c in((0,0,flower[1]),(1,0,flower[0]),(-1,0,flower[0]),(0,1,flower[0]),(0,-1,flower[0])): im[y+b_-0,x+a_]=hx(c); al[y+b_,x+a_]=1
    return im,al
save('tuft',*tuft(1)); save('tuft2',*tuft(2,nb=26,cols=(0x2c5a30,0x46793a,0x71994a,0xa3b866,0xd0d08a)))
save('flower',*tuft(3,nb=22,flower=(0xe8e4f2,0xe6c34a)))
# 蕨
def fern(w=64,h=48):
    im=np.zeros((h,w,3)); al=np.zeros((h,w)); rr=np.random.default_rng(3)
    for a in np.linspace(-1.25,1.25,9):
        L=rr.uniform(34,44); 
        for t in np.arange(0,L,.5):
            u=t/L; x=w/2+np.sin(a)*t*(1); y=h-2-np.cos(a)*t+u*u*L*.42*abs(np.sin(a))+u*u*5
            ww=5*(np.sin(np.pi*min(1,u*1.05+.1)))
            if int(t*2)%4<3:
                for k in np.arange(-ww,ww+.1,1): leafpx(im,al,int(x+k*np.cos(a)+abs(k)*.3*np.sign(np.sin(a))),int(y+k*np.sin(a)*.8-abs(k)*.4),.3+.45*u+rr.uniform(-.1,.1)-(0.05*abs(k)))
            leafpx(im,al,int(x),int(y),.12)
    return im,al
save('fern',*fern())
# 闊葉叢與藤蔓
def leaves(seed,w=64,h=64,nl=150,shape='disc'):
    im=np.zeros((h,w,3)); al=np.zeros((h,w)); rr=np.random.default_rng(seed); L=[]
    while len(L)<nl:
        x,y=rr.uniform(3,w-4),rr.uniform(3,h-4)
        if shape=='disc' and np.hypot(x-w/2,y-h/2)>w*.44: continue
        if shape=='vine' and y>h*(.45+.5*abs(np.sin(x*.21+1)*np.cos(x*.09))): continue
        L.append((x,y))
    for i,(x,y) in enumerate(L):
        t=i/nl
        for j in range(-3,4):
            for k in range(-3,4):
                if abs(j)+abs(k)<=3 and not(abs(j)==0 and k==-3):
                    s=.12+.55*t+(.14 if j+k<-1 else -.1 if j+k>1 else 0)+rr.uniform(-.05,.05)-(.12 if j==0 else 0)
                    leafpx(im,al,int(x+k),int(y+j),s)
    return im,al
save('bush',*leaves(5)); save('vine',*leaves(9,nl=230,shape='vine'))
# 鐵件：深灰鋼板加鉚釘與鏽
N=32; im=np.zeros((N,N,3)); rr=np.random.default_rng(31); nz=norm(fbm(N,4,81,3))
for y in range(N):
    for x in range(N):
        s=.42+.35*(nz[y,x]-.5)+.08*(rr.random()-.5)+(.16 if y%16==1 else -.2 if y%16==0 else 0)+(.10 if x%16==1 else -.14 if x%16==0 else 0)
        col=pal(np.array([np.clip(s,0,.99)]),[0x23262c,0x343941,0x474d56,0x5c636c,0x747b84])[0]
        if nz[y,x]>.72: col=col*.5+hx(0x7a4a2c)*.5
        im[y,x]=col
for y in(4,20):
    for x in(4,20): im[y,x]=hx(0x9aa1a8); im[y+1,x]=hx(0x22252a)
save('iron',im)
# 結晶：直向切面，越往上越亮（v=0 是頂端）
w,h=32,64; im=np.zeros((h,w,3))
for y in range(h):
    for x in range(w):
        f=x//8; e=x%8; s=[.62,.40,.74,.50][f]+.30*(1-y/h)-.10+(.22 if e==0 else -.06 if e==7 else 0)+(.16 if (x+y*2+f*7)%23<2 else 0)
        im[y,x]=pal(np.array([np.clip(s,0,.99)]),[0x123c58,0x1c6582,0x2a96ab,0x46c8cf,0x83eeea,0xd2fffa])[0]
save('crystal',im)
# 水面與瀑布
f1,f2,_,_,_=vor(64,26,33); e=f2-f1; v=np.where(e<1.1,.95,np.where(e<2.0,.70,.28+.25*norm(fbm(64,6,41,3)))); save('water',pal(np.clip(v,0,.99),[0x16425e,0x1d5672,0x286d88,0x3b8ba2,0x6fb8c4,0xbfe6ea]))
n1=norm(fbm(64,4,91,3)); cols_=norm(np.repeat(np.random.default_rng(9).random((1,64)),64,0)*.7+np.roll(n1,7,0)*.5); im=pal(np.clip(cols_,0,.99),[0x2f7f98,0x4aa3b8,0x79c6d4,0xb0e2ea,0xe6fafc]); al=(cols_>.16)|((np.arange(64)[:,None]%64)<0); save('fall',im,al.astype(float))
# 垂根、長藤、香菇、根草
def hang(seed,w,h,n,cols,leaf=False):
    im=np.zeros((h,w,3)); al=np.zeros((h,w)); r=np.random.default_rng(seed)
    for i in range(n):
        x=r.uniform(3,w-4); L=r.uniform(.45,.98)*h*(1-.35*abs(x/w-.5)*2); ph=r.uniform(0,6); am=r.uniform(.4,1.6)
        for y in range(int(L)):
            q=int(x+am*np.sin(y*.13+ph)); 
            for k in range(2 if (not leaf and y<L*.45) else 1):
                if 0<=q+k<w: im[y,q+k]=hx(cols[min(len(cols)-1,int((1-y/L)*len(cols)*.9+(k==0)*.6))]); al[y,q+k]=1
            if leaf and y>1 and r.random()<.62:
                s=1 if r.random()<.5 else -1; lum=r.uniform(.25,.95)
                for a_,b_ in((1,0),(2,0),(1,1),(2,1),(3,1),(2,2),(1,-1)): leafpx(im,al,q+a_*s,y+b_,lum-.08*b_+(.08 if a_==1 else 0))
    return im,al
save('roots',*hang(4,48,64,13,(0x2a1c18,0x3f2c23,0x56402f,0x6d543d))); save('hangvine',*hang(5,56,96,11,(0x1d3a26,0x27502e,0x35663a),True)); save('rootgrass',*tuft(8,nb=24,cols=(0x1b2f33,0x27484a,0x3a6562,0x5a8a7c,0x93bda0)))
def shroom(w=48,h=40):
    im=np.zeros((h,w,3)); al=np.zeros((h,w)); 
    for x0,H_,R_,c0 in((13,16,7,0),(27,26,9,0),(38,12,6,0),(20,9,4,0),(33,20,5,0)):
        for y in range(H_):
            for k in range(-1,2 if R_>5 else 1): im[h-1-y,x0+k]=hx(0xd8e6e2 if k<0 else 0x9db8bc if k==0 else 0x6f8f98); al[h-1-y,x0+k]=1
        for dy in range(-R_,3):
            ww=R_*np.sqrt(max(0,1-(dy/R_)**2)) if dy<0 else R_*.92
            for dx in range(-int(ww),int(ww)+1):
                yy=h-1-H_+int(dy*.72)
                s=.55-.045*dx-.05*dy; col=pal(np.array([np.clip(s,0,.99)]),[0x14506a,0x1f7f96,0x35b3bf,0x6be2de,0xc6fff6])[0]
                if dy>=1: col=hx(0x0f3a50)
                if (dx*3+dy*5)%17==0 and dy<0: col=hx(0xe8fffb)
                im[yy,x0+dx]=col; al[yy,x0+dx]=1
    return im,al
save('shroom',*shroom())
# 灌木葉叢的常春藤版本：葉片較大、五角
def ivy(w=64,h=64,nl=120):
    im=np.zeros((h,w,3)); al=np.zeros((h,w)); r=np.random.default_rng(15); G=[0x17402a,0x215a33,0x2f773c,0x46964a,0x67b659,0x9ad477]
    SH=["..#..",".###.","#####",".###.",".#.#."]
    for i in range(nl):
        x,y=r.uniform(2,w-7),r.uniform(2,h-7)
        if np.hypot(x+2-w/2,y+2-h/2)>w*.47: continue
        t=i/nl
        for j in range(5):
            for k in range(5):
                if SH[j][k]=='#': im[int(y)+j,int(x)+k]=hx(G[int(np.clip((.10+.62*t+(.14 if k<2 else -.08 if k>2 else .02)-(.12 if k==2 and j>0 else 0)+(.06 if j==0 else 0)),0,.99)*6)]); al[int(y)+j,int(x)+k]=1
    return im,al
save('ivy',*ivy())
# 打擊星芒（三格）與刀光
# 雜訊圖：R 近看的細碎交界（每公尺 20 格取樣）、G 與 B 是大片的明暗起伏。著色器查表比即時計算省很多
def _n(f,seed): a=norm(noise(256,f,seed)); return a
save('noise',np.stack([norm(_n(9,31)*.34+_n(23,32)*.28+_n(61,37)*.24+_n(128,38)*.16),norm(_n(15,33)*.7+_n(33,34)*.3),norm(_n(7,35)*.75+_n(15,36)*.25)],-1)*255)
# 粗布：淺色經緯，顏色由模型的頂點色決定（棚子、布袋、旗子）
yy,xx=np.mgrid[0:32,0:32]; w_=.62+.16*((xx+yy)%2)+.10*((xx//2+yy//2)%2)+.14*norm(fbm(32,4,77,2))-.10*(yy%8==0); save('cloth',pal(np.clip(w_-.1,0,.99),[0x6f685c,0x8a8172,0xa59b89,0xbdb39f,0xd2c9b5,0xe6dfcd]))
def star(k):
    S=64; y,x=np.mgrid[0:S,0:S]-S/2+.5; r=np.hypot(x,y); a=np.arctan2(y,x); rr=np.random.default_rng(40+k); im=np.zeros((S,S,3)); al=np.zeros((S,S))
    rad=np.zeros((S,S))
    for i in range(15):
        th=2*np.pi*i/15+rr.uniform(-.15,.15); L=rr.uniform(.5,1)*[24,31,31][k]; w=rr.uniform(.1,.2)*[1.3,1,.55][k]
        dd=np.abs((a-th+np.pi)%(2*np.pi)-np.pi); rad=np.maximum(rad,L*np.clip(1-dd/w,0,1))
    rad=np.maximum(rad,[15,11,0][k]); inn=[0,7,15][k]
    for lim,c in((1,0xc8321e),(.84,0xf08a24),(.68,0xffd84f),(.5,0xfffbe6)):
        m=(r<rad*lim)&(r>=inn); im[m]=hx(c); al[m]=1
    return im,al
for k in range(3): save(f'star{k}',*star(k))
# 合併檢視
fs=sorted(f for f in os.listdir(OUT) if f.endswith('.png')); W=Image.new('RGB',(5*200,((len(fs)+4)//5)*200),(90,120,150))
for i,f in enumerate(fs):
    if f=='_sheet.png': continue
    a=Image.open(f'{OUT}/{f}').convert('RGBA'); s=190/max(a.size); a=a.resize((int(a.width*s),int(a.height*s)),0); W.paste(a,(i%5*200,i//5*200),a)
if os.path.isdir('/home/claude'): W.save('/home/claude/tex.png')
