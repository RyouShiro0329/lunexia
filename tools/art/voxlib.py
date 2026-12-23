# 方塊模型共用工具：體素畫布、上色、陰影、輸出網格
import numpy as np, json, math
from scipy import ndimage
rr=np.random.default_rng(3)
P={}; PIV={}; BEND={}
def c(h,glow=0): return ((h>>16&255)/255,(h>>8&255)/255,(h&255)/255,0. if glow else 1.)
def mixc(a,b,t): return tuple(a[i]*(1-t)+b[i]*t for i in range(3))+(a[3],)
class V:
    def __init__(s): s.d={}
    def box(s,x0,x1,y0,y1,z0,z1,col,round_=0):
        for x in range(x0,x1):
            for y in range(y0,y1):
                for z in range(z0,z1):
                    if round_:
                        e=sum((a==lo)or(a==hi-1) for a,lo,hi in((x,x0,x1),(y,y0,y1),(z,z0,z1)))
                        if e>=4-round_: continue
                    s.d[x,y,z]=col(x,y,z) if callable(col) else col
        return s
    def set(s,x,y,z,col): s.d[int(x),int(y),int(z)]=col(x,y,z) if callable(col) else col; return s
    def add(s,x,y,z,col):
        if (int(x),int(y),int(z)) not in s.d: s.set(x,y,z,col)
    def cut(s,f):
        for k in [k for k in s.d if f(*k)]: del s.d[k]
    def paint(s,f,col):
        for k in s.d:
            if f(*k): s.d[k]=col(*k) if callable(col) else col
    def ell(s,cx,cy,cz,a,b,d,col,keep=True,p=2.):
        for x in range(math.floor(cx-a)-1,math.ceil(cx+a)+2):
            for y in range(math.floor(cy-b)-1,math.ceil(cy+b)+2):
                for z in range(math.floor(cz-d)-1,math.ceil(cz+d)+2):
                    if (abs(x+.5-cx)/a)**p+(abs(y+.5-cy)/b)**p+(abs(z+.5-cz)/d)**p<=1:
                        if keep: s.d.setdefault((x,y,z),col(x,y,z) if callable(col) else col)
                        else: s.d[x,y,z]=col(x,y,z) if callable(col) else col
        return s
    # 一束由根到尖的毛髮或尖刺：二次曲線，半徑漸縮；tone(t, 隨機) 回傳顏色
    def lock(s,p0,p1,p2,r0,r1,tone,flat=1.,keep=False,n=None):
        p0,p1,p2=map(lambda q:np.array(q,float),(p0,p1,p2)); L=np.linalg.norm(p1-p0)+np.linalg.norm(p2-p1); n=n or int(L*2.5)+2; k=rr.random()
        for i in range(n+1):
            t=i/n; q=p0*(1-t)**2+2*p1*t*(1-t)+p2*t*t; r=r0*(1-t)**.8+r1*t; R=math.ceil(r)
            for dx in range(-R,R+1):
                for dy in range(-R,R+1):
                    for dz in range(-R,R+1):
                        if (dx/max(r,.4))**2+(dy/max(r,.4))**2+(dz/max(r*flat,.4))**2<=1.05:
                            key=(int(round(q[0]+dx)),int(round(q[1]+dy)),int(round(q[2]+dz)))
                            if keep and key in s.d: continue
                            s.d[key]=tone(t,k,dx,dz)
        return s
    def bounds(s):
        k=np.array(list(s.d)); return k.min(0),k.max(0)
def shade(cols,p=None):
    cs=[c(h) for h in cols]
    return lambda x=0,y=0,z=0: cs[int(rr.choice(len(cs),p=p))]
def ramp(cols):
    cs=[c(h) for h in cols]
    return lambda v: cs[int(np.clip(v,0,.999)*len(cs))]
FACES=[((1,0,0),(0,1,0),(0,0,1)),((-1,0,0),(0,0,1),(0,1,0)),((0,1,0),(0,0,1),(1,0,0)),((0,-1,0),(1,0,0),(0,0,1)),((0,0,1),(1,0,0),(0,1,0)),((0,0,-1),(0,1,0),(1,0,0))]
def _quads(d,ao,soft,edge):
    keys=np.array(list(d)); lo=keys.min(0)-4; sz=keys.max(0)-lo+5; g=np.zeros(sz,np.float32); g[tuple((keys-lo).T)]=1
    dens=ndimage.uniform_filter(g,5)          # 周圍越實心越暗、越突出越亮，做出手繪般的明暗
    pos=[];nor=[];col=[];idx=[];acc={}
    for (x,y,z),cc in d.items():
        q0=np.array([x,y,z])-lo; dn=dens[tuple(q0)]
        k0=1.0 if cc[3]<.5 else float(np.interp(dn,[.10,.42,.95],[1+edge,1.0,1-soft*.35]))
        for n,a,b in FACES:
            if (x+n[0],y+n[1],z+n[2]) in d: continue
            n_,a_,b_=map(np.array,(n,a,b)); base=np.array([x,y,z])+.5+n_*.5; i0=len(pos); out=dens[tuple(q0+n_*2)]; k1=1-soft*float(np.clip(out*1.9,0,1)) if cc[3]>.5 else 1
            for sa,sb in((-1,-1),(1,-1),(1,1),(-1,1)):
                q=base+a_*sa*.5+b_*sb*.5; m=np.array([x,y,z])+n_
                o=sum(tuple(m+t) in d for t in(a_*sa,b_*sb,a_*sa+b_*sb)); k=(1-ao*o/1.5)*k0*k1 if cc[3]>.5 else 1
                pos.append(q);nor.append(n);col.append((min(1,cc[0]*k),min(1,cc[1]*k),min(1,cc[2]*k),cc[3])); acc.setdefault(tuple(q),np.zeros(3)); acc[tuple(q)]+=n_
            idx+=[i0,i0+1,i0+2,i0,i0+2,i0+3]
    sm=[acc[tuple(q)]/max(1e-6,np.linalg.norm(acc[tuple(q)])) for q in pos]
    return np.array(pos),nor,col,sm,idx
def _pack(q,u,piv,off,k=1.):
    pos,nor,col,sm,idx=q; pos=(pos*k+np.array(off))*u-np.array(piv)
    return dict(v=np.round(pos,4).ravel().tolist(),n=np.array(nor).ravel().tolist(),c=np.round(col,3).ravel().tolist(),s=np.round(sm,3).ravel().tolist(),i=idx)
def coarse(d):                                 # 遠處用的粗版：每 2×2×2 格併成一格
    g={}
    for (x,y,z),cc in d.items(): g.setdefault((x//2,y//2,z//2),[]).append(cc)
    o={}
    for k,l in g.items():
        if len(l)<3 and len(d)>24: continue
        a=np.array(l); gl=(a[:,3]<.5).mean()>=.5; m=a[a[:,3]<.5] if gl else a[a[:,3]>.5]
        o[k]=tuple(m[:,:3].mean(0))+((0.,) if gl else (1.,))
    return o or {k:l[0] for k,l in g.items()}
def mesh(name,v,u,piv=(0,0,0),off=(0,0,0),ao=.2,soft=.34,edge=.10):
    P[name]=_pack(_quads(v.d,ao,soft,edge),u,piv,off)
    P[name]['lo']=_pack(_quads(coarse(v.d),ao*.8,soft*.7,edge),u,piv,off,2.)
def save(path): json.dump(dict(parts=P,piv=PIV,bend=BEND),open(path,'w'))
