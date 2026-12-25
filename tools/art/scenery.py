# 樹、岩石、草、獵場守望屋等場景模型。輸出 env.json：每個模型由數個貼圖面組成
import numpy as np, json, os, math
H=os.path.dirname(os.path.abspath(__file__)); M={}
class G:
    def __init__(s): s.s={}
    def tri(s,tex,vs,ns,uvs,cs,idx):
        a=s.s.setdefault(tex,dict(v=[],n=[],u=[],c=[],i=[])); b=len(a['v'])//3
        for v,n,u,c in zip(vs,ns,uvs,cs):
            n=np.array(n,float); n/=max(1e-6,np.linalg.norm(n)); a['v']+=[round(float(q),3) for q in v]; a['n']+=[round(float(q),3) for q in n]; a['u']+=[round(float(q),3) for q in u]; a['c']+=[round(float(q),3) for q in c]
        a['i']+=[b+i for i in idx]
    def quad(s,tex,p,uv,n=None,c=(1,1,1,1)):   # p 逆時針四點
        p=[np.array(q,float) for q in p]; n=np.cross(p[1]-p[0],p[2]-p[0]) if n is None else n
        s.tri(tex,p,[n]*4,uv,[c]*4 if not isinstance(c,list) else c,[0,1,2,0,2,3])
    def box(s,tex,lo,hi,d=1.,rot=False,skip='',c=(1,1,1,1),R=None,o=(0,0,0)):
        x0,y0,z0=lo;x1,y1,z1=hi
        for nm,p,uv in(('+z',[(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)],(x0,x1,y0,y1)),('-z',[(x1,y0,z0),(x0,y0,z0),(x0,y1,z0),(x1,y1,z0)],(x0,x1,y0,y1)),
          ('+x',[(x1,y0,z1),(x1,y0,z0),(x1,y1,z0),(x1,y1,z1)],(z0,z1,y0,y1)),('-x',[(x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0)],(z0,z1,y0,y1)),
          ('+y',[(x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)],(x0,x1,z0,z1)),('-y',[(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)],(x0,x1,z0,z1))):
            if nm in skip: continue
            a,b,e,f=[q/d for q in uv]; U=[(a,-e),(b,-e),(b,-f),(a,-f)]
            if rot: U=[(q[1],q[0]) for q in U]
            if R is not None: p=[R@np.array(q)+np.array(o) for q in p]
            s.quad(tex,p,U,c=c)
def rotm(ax,a):
    c,s=math.cos(a),math.sin(a); return np.array({'x':[[1,0,0],[0,c,-s],[0,s,c]],'y':[[c,0,s],[0,1,0],[-s,0,c]],'z':[[c,-s,0],[s,c,0],[0,0,1]]}[ax])
def cyl(g,tex,prof,N=8,per=3,vs=1.,cx=0,cz=0):
    for k in range(len(prof)-1):
        (y0,r0),(y1,r1)=prof[k:k+2]
        for j in range(N):
            a,b=2*math.pi*j/N,2*math.pi*(j+1)/N
            p=[(cx+math.cos(a)*r0,y0,cz+math.sin(a)*r0),(cx+math.cos(a)*r1,y1,cz+math.sin(a)*r1),(cx+math.cos(b)*r1,y1,cz+math.sin(b)*r1),(cx+math.cos(b)*r0,y0,cz+math.sin(b)*r0)]
            n=[(math.cos(a),.1,math.sin(a)),(math.cos(a),.1,math.sin(a)),(math.cos(b),.1,math.sin(b)),(math.cos(b),.1,math.sin(b))]
            u0,u1=per*j/N,per*(j+1)/N; g.tri(tex,p,n,[(u0,-y0/vs),(u0,-y1/vs),(u1,-y1/vs),(u1,-y0/vs)],[(1,1,1,1)]*4,[0,1,2,0,2,3])
UP=np.array([0,1.,0])
def trunk(g,h,r0,bend,n=8,seg=7,top=.97):                      # 樹幹：根部張開、往上漸細，帶一點彎
    ys=[-.4,.0,.35,1.2]+list(np.linspace(h*.25,h*top,seg-3)); prev=None
    for y in ys:
        t=max(0,y)/h; r=r0*(1.75 if y<0 else 1.35 if y<.1 else 1.08 if y<.5 else (1-t)**.75+.06); c=np.array([math.sin(t*2.2)*bend,y,math.cos(t*1.7)*bend*.6-bend*.6])
        ringp=[(c+[math.cos(2*math.pi*j/n)*r,0,math.sin(2*math.pi*j/n)*r],(math.cos(2*math.pi*j/n),.08,math.sin(2*math.pi*j/n))) for j in range(n+1)]
        if prev:
            for j in range(n):
                p=[prev[1][j],ringp[j],ringp[j+1],prev[1][j+1]]; u0,u1=16+2*j/n,16+2*(j+1)/n; e0=.62+.38*min(1,max(0,prev[0])/1.5); k0,k1=[(1-.40*max(0,(q/h-.45)/.55)) for q in(max(0,prev[0]),max(0,y))]
                g.tri('tree',[q[0] for q in p],[q[1] for q in p],[(u0,-prev[0]/1.9),(u0,-y/1.9),(u1,-y/1.9),(u1,-prev[0]/1.9)],[(e0*k0,)*3+(0,),(k1,)*3+(0,),(k1,)*3+(0,),(e0*k0,)*3+(0,)],[0,1,2,0,2,3])
        prev=(y,ringp)
    return lambda y:np.array([math.sin(y/h*2.2)*bend,y,math.cos(y/h*1.7)*bend*.6-bend*.6])
def bough(g,o,d,L,w,rise,drop,row,e0,e1,sway,tilt=0,nseg=2):   # 一根枝：沿 d 伸出，先抬後垂；row 0＝雲杉、1＝松
    sd=np.array([-d[2],0,d[0]]); sv=sd*math.cos(tilt)+UP*math.sin(tilt); vs=[];ns=[];us=[];cs=[]
    for k in range(nseg+1):
        u=k/nseg; p=o+d*(L*u)+UP*L*(rise*u-drop*u*u)
        for q in(-1,1): vs.append(p+sv*w*q); ns.append(d*(.25+.45*u)+UP*.8+sv*q*.25); us.append((u*.98+.01,(.25 if row==0 else .757)+q*.238)); e=e0+(e1-e0)*u; cs.append((e,e,e,sway*u))
    ix=sum([[2*k,2*k+1,2*k+3,2*k,2*k+3,2*k+2] for k in range(nseg)],[]); g.tri('tree',vs,ns,us,cs,ix)
def shadow(name,h,blobs,tr):                                    # 只用來投影的簡化樹
    s=G(); cyl(s,'tree',[(-.4,tr*1.2),(h*.95,.05)],4,2,1.3); s.s['tree']['u']=[u+16 if i%2==0 else u for i,u in enumerate(s.s['tree']['u'])]
    for y,L,row,a in blobs:
        d=np.array([math.cos(a),0,math.sin(a)]); sd=np.array([-d[2],0,d[0]]); w=L*.55; c=.25 if row==0 else .757
        s.tri('tree',[UP*y-sd*w,UP*(y-.12*L)+d*L-sd*w,UP*(y-.12*L)+d*L+sd*w,UP*y+sd*w],[UP]*4,[(0,c-.238),(1,c-.238),(1,c+.238),(0,c+.238)],[(1,1,1,0)]*4,[0,1,2,0,2,3])
    M[name+'_sh']=s.s
def far(name,h,w,col):                                          # 遠景面片：三種樹畫在同一張圖的三欄
    g=G(); u0,u1=col/3+.002,(col+1)/3-.002
    for a in(0,math.pi/2):
        d=np.array([math.cos(a),0,math.sin(a)]); g.tri('fartree',[-d*w-UP*.3,d*w-UP*.3,d*w+UP*h,-d*w+UP*h],[(0,1,.4)]*4,[(u0,1),(u1,1),(u1,0),(u0,0)],[(1,1,1,0)]*2+[(1,1,1,.3)]*2,[0,1,2,0,2,3])
    M[name+'_far']=g.s
FAR=dict(spruceA=(16.5,3.6,0),spruceB=(9.0,2.4,1),spruceC=(15.0,4.2,2))
# 高瘦的雲杉：下半截露出樹幹，枝層之間留空，看得到天
def tall(name,h,R,seed,tr):
    g=G(); r=np.random.default_rng(seed); at=trunk(g,h,tr,.16); bl=[]; y=h*.24; lv=0
    while y<h*.965:
        t=(y/h-.24)/.725; L=(R*(1-t)**.72*(.55+.45*min(1,t/.22))+.32); k=5 if t<.75 else 4; a0=r.uniform(0,6.28)
        for b in range(k):
            if r.random()<.12 and t<.6: continue
            a=a0+2*math.pi*b/k+r.uniform(-.35,.35); LL=L*r.uniform(.68,1.18); d=np.array([math.cos(a),0,math.sin(a)]); o=at(y+r.uniform(-.25,.25)); e=.52+.34*t
            bough(g,o,d,LL,LL*.30+.14,.10+.30*t,.40*(1-t*.55),0,e,e+.52,.7,r.uniform(.25,.55)); bough(g,o,d,LL*.94,LL*.27+.12,.10+.30*t,.46*(1-t*.55),0,e*.86,e+.34,.7,-r.uniform(.45,.85))
        if lv%2==0: bl+=[(y,L*1.05,0,a0+q*2.1) for q in range(3)]
        y+=(.92-.42*t)*h/16; lv+=1
    for _ in range(5):                                          # 下半截的枯枝
        a=r.uniform(0,6.28); yy=h*r.uniform(.10,.24); bough(g,at(yy),np.array([math.cos(a),0,math.sin(a)]),r.uniform(.5,1.0),.16,.0,.35,0,.35,.5,.3,.4,1)
    M[name]=g.s; shadow(name,h,bl,tr); far(name,*FAR[name])
# 濃密的小雲杉：填中景的暗色三角形
def dense(name,h,R,seed,tr):
    g=G(); r=np.random.default_rng(seed); at=trunk(g,h,tr,.05,6,6); bl=[]; n=15
    for l in range(n):
        t=l/(n-1); y=h*(.10+.86*t**.95); L=R*(1-t)**.80+.34; k=6 if t<.5 else 5 if t<.8 else 4; a0=l*1.1
        for b in range(k):
            a=a0+2*math.pi*b/k+r.uniform(-.2,.2); LL=L*r.uniform(.82,1.14); d=np.array([math.cos(a),0,math.sin(a)]); e=.44+.34*t
            bough(g,at(y),d,LL,LL*.36+.12,.06+.4*t,.46*(1-t*.6),0,e,e+.50,.6,.42); bough(g,at(y),d,LL*.95,LL*.32+.1,.06+.4*t,.50*(1-t*.6),0,e*.85,e+.32,.6,-.5)
        if l%2==0: bl+=[(y,L*1.05,0,a0+q*1.57) for q in range(4)]
    M[name]=g.s; shadow(name,h,bl,tr); far(name,*FAR[name])
# 松樹：樹幹光禿到一半，樹冠是幾層往上翹的針葉團；秋天會轉黃、轉紅
def pine(name,h,R,seed,tr):
    g=G(); r=np.random.default_rng(seed); at=trunk(g,h,tr,.42); bl=[]; n=8
    for l in range(n):
        t=l/(n-1); y=h*(.44+.50*t); L=R*(.62+.55*math.sin(math.pi*min(1,t*.9+.12)))*(1-.55*t*t); k=4 if t<.85 else 5; a0=l*1.35+r.uniform(-.3,.3)
        for b in range(k):
            a=a0+2*math.pi*b/k+r.uniform(-.35,.35); LL=L*r.uniform(.66,1.15); d=np.array([math.cos(a),0,math.sin(a)]); o=at(y+r.uniform(-.35,.35)); e=.56+.26*t; up=.18+.55*t
            bough(g,o,d,LL,LL*.32+.18,up,.10,1,e,e+.44,.8,r.uniform(.15,.4)); bough(g,o,d,LL,LL*.30+.16,up,.06,1,e*.9,e+.40,.8,r.uniform(1.0,1.35))
        if l%2==0: bl+=[(y,L*1.1,1,a0+q*1.57) for q in range(4)]
    M[name]=g.s; shadow(name,h,bl,tr); far(name,*FAR[name])
tall('spruceA',16,2.35,1,.27); dense('spruceB',8.7,2.1,2,.16); pine('spruceC',14.4,3.3,3,.25)
# 草叢與花：幾片交叉的寬面片，左右交錯翻面
def grass(name,n,w,h,seed,lean,spread,lo,hi):
    g=G(); r=np.random.default_rng(seed)
    for i in range(n):
        a=math.pi*i/n+r.uniform(-.25,.25); d=np.array([math.cos(a),0,math.sin(a)]); q=np.array([-d[2],0,d[0]]); o=q*r.uniform(-spread,spread); l=q*r.uniform(-lean,lean)*h; f=i%2; u=(0,1) if f else (1,0)
        g.tri(name,[o-d*w/2,o+d*w/2,o+d*w/2+l+UP*h,o-d*w/2+l+UP*h],[UP]*4,[(u[0],1),(u[1],1),(u[1],0),(u[0],0)],[(lo,)*3+(0,)]*2+[(hi,)*3+(1,)]*2,[0,1,2,0,2,3])
    M[name]=g.s
grass('tuft',3,1.45,.42,1,.25,.34,.72,1.06); grass('tuft2',3,1.45,.62,2,.25,.32,.70,1.08); grass('flower',3,1.2,.62,3,.2,.26,.8,1.05); grass('fern',3,1.3,.74,4,.3,.1,.62,1.0)
g=G(); r=np.random.default_rng(4)
for i in range(11):
    v=r.normal(size=3); v[1]=abs(v[1])*.55+.05; v/=np.linalg.norm(v); a=np.cross(v,[0,1,.1]); a/=np.linalg.norm(a); b=np.cross(a,v); o=v*np.array([.42,.26,.42])+[0,.30,0]; s=.44
    e=.62+.30*v[1]; g.tri('bush',[o-a*s-b*s,o+a*s-b*s,o+a*s+b*s,o-a*s+b*s],[v+[0,.5,0]]*4,[(0,1),(1,1),(1,0),(0,0)],[(e*.7,)*3+(.1,)]*2+[(e+.18,)*3+(.4,)]*2,[0,1,2,0,2,3])
M['bush']=g.s
def ico(sub):
    p=(1+5**.5)/2; v=[(-1,p,0),(1,p,0),(-1,-p,0),(1,-p,0),(0,-1,p),(0,1,p),(0,-1,-p),(0,1,-p),(p,0,-1),(p,0,1),(-p,0,-1),(-p,0,1)]; v=[np.array(q)/np.linalg.norm(q) for q in v]
    f=[(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)]
    for _ in range(sub):
        m={};nf=[]
        def mid(a,b):
            k=(min(a,b),max(a,b))
            if k not in m: q=v[a]+v[b]; v.append(q/np.linalg.norm(q)); m[k]=len(v)-1
            return m[k]
        for a,b,c in f: x,y,z=mid(a,b),mid(b,c),mid(c,a); nf+=[(a,x,z),(b,y,x),(c,z,y),(x,y,z)]
        f=nf
    return v,f
def fire(g,cx,y,cz,w,h,n=2):                                   # 火焰：交叉面片，形狀由著色器即時產生
    for i in range(n):
        a=math.pi*i/n+.4; d=np.array([math.cos(a),0,math.sin(a)])*w/2; o=np.array([cx,y,cz])
        g.tri('flame',[o-d,o+d,o+d+[0,h,0],o-d+[0,h,0]],[(0,1,0)]*4,[(0,1),(1,1),(1,0),(0,0)],[(1,1,1,1)]*4,[0,1,2,0,2,3])
def rock(name,r0,sc,seed,sub=2):
    v,f=ico(sub); r=np.random.default_rng(seed); ax=r.normal(size=(11,3)); ax/=np.linalg.norm(ax,axis=1)[:,None]; cut=r.uniform(.62,.9,11); g=G(); q=[]
    for p in v:
        k=1.
        for a,c in zip(ax,cut):
            d=p@a
            if d>c: k=min(k,c/d)
        q.append(p*k*r0*np.array(sc)+[0,r0*sc[1]*.45,0])
    for a,b,c in f:
        p=[q[a],q[b],q[c]]; n=np.cross(p[1]-p[0],p[2]-p[0]); s=(v[a]+v[b]+v[c])*.35; n=n/np.linalg.norm(n)+s*.5; g.tri('rockmoss',p,[n]*3,[(0,0)]*3,[(1,1,1,1)]*3,[0,1,2])
    M[name]=g.s
# 岩石：大塊削面、邊角磨圓，底部較寬
def boulder(name,r0,sc,seed,sub=2,flat=.45):
    v,f=ico(sub); r=np.random.default_rng(seed); ax=r.normal(size=(9,3)); ax[:,1]=abs(ax[:,1])*.8; ax/=np.linalg.norm(ax,axis=1)[:,None]; cut=r.uniform(.58,.86,9); q=[]
    for p in v:
        k=1.
        for a,c_ in zip(ax,cut):
            d=p@a
            if d>c_: k=min(k,.25+.75*c_/d)
        q.append(p*k*(1+.05*math.sin(p[0]*7+seed)*math.cos(p[2]*6))*r0*np.array(sc)*(1+.16*max(0,-p[1]))+UP*r0*sc[1]*.40)
    nn=[np.zeros(3) for _ in v]; g=G()
    for a,b,c_ in f:
        n=np.cross(q[b]-q[a],q[c_]-q[a]); 
        for e in(a,b,c_): nn[e]+=n
    nn=[n/np.linalg.norm(n) for n in nn]
    for a,b,c_ in f:
        p=[q[a],q[b],q[c_]]; n=np.cross(p[1]-p[0],p[2]-p[0]); n/=np.linalg.norm(n); lo=min(e[1] for e in q); hi=max(e[1] for e in q)
        g.tri('rockmoss',p,[n*flat+nn[e]*(1-flat) for e in(a,b,c_)],[(0,0)]*3,[(.66+.40*(q[e][1]-lo)/(hi-lo),)*3+(1,) for e in(a,b,c_)],[0,1,2])
    M[name]=g.s
boulder('rock1',.95,(1.35,.80,1.05),3); boulder('rock2',1.7,(1.1,1.0,1.35),5); boulder('rock3',.42,(1.35,.72,1.05),8,1)
g=G(); cyl(g,'bark',[(-.3,.5),(.15,.36),(.62,.31)],9,2,1.2); g.tri('plank',[(math.cos(2*math.pi*j/9)*.31,.62,math.sin(2*math.pi*j/9)*.31) for j in range(9)],[(0,1,0)]*9,[(math.cos(2*math.pi*j/9)*.2,math.sin(2*math.pi*j/9)*.2) for j in range(9)],[(1.3,1.25,1.1,1)]*9,sum([[0,j+1,j] for j in range(1,8)],[])); M['stump']=g.s
g=G(); cyl(g,'bark',[(-.4,.36),(.3,.25),(2.4,.19),(4,.05)],8,2,1.3); M['snag']=g.s
t=G(); cyl(t,'bark',[(-1.75,.25),(1.7,.21)],9,2,1.2); g=G(); s=t.s['bark']; v=np.array(s['v']).reshape(-1,3)@rotm('x',math.pi/2).T+[0,.22,0]; n=np.array(s['n']).reshape(-1,3)@rotm('x',math.pi/2).T
M['log']={'bark':dict(v=v.round(3).ravel().tolist(),n=n.round(3).ravel().tolist(),u=s['u'],c=s['c'],i=s['i'])}
# 獵場守望屋：石砌底層、外挑的木造上層、陡屋頂。正面朝 -x
g=G(); K=1.6; W=2.6; D=3.2; h1=3.0; h2=5.7
g.box('brick',(-W,-1.5,-D),(W,h1,D),1.7)
for sx in(-1,1):
    for sz in(-1,1): g.box('brick',(sx*W-.28,-1.5,sz*D-.28),(sx*W+.28,h1,sz*D+.28),1.7,c=(.86,.88,.94,1))
o=.45
g.box('plank',(-W-o,h1,-D-o),(W+o,h2,D+o),K,skip='-y'); g.box('plank',(-W-o-.1,h1-.22,-D-o-.1),(W+o+.1,h1+.06,D+o+.1),K,rot=True,c=(.62,.6,.62,1))
dk=(.52,.48,.48,1)
for sx in(-1,1):
    for z in np.linspace(-D-o,D+o,5): g.box('plank',(sx*(W+o)-.11,h1,z-.11),(sx*(W+o)+.11,h2,z+.11),K,c=dk)
    g.box('plank',(sx*(W+o)-.1,4.25,-D-o),(sx*(W+o)+.1,4.45,D+o),K,rot=True,c=dk)
    for z in np.linspace(-D+.2,D-.2,4):
        g.box('plank',(-.09,-.55,-.09),(.09,.55,.09),K,c=dk,R=rotm('z',sx*-.8),o=(sx*(W+.2),h1-.45,z))
for sz in(-1,1):
    for x in(-W-o,-1,1,W+o): g.box('plank',(x-.11,h1,sz*(D+o)-.11),(x+.11,h2,sz*(D+o)+.11),K,c=dk)
RH=3.1; ov=.55; X=W+o+ov; Z=D+o+ov; yb=h2-.35; sl=math.hypot(X,RH)
for sx in(-1,1):
    p=[(sx*X,yb,-sx*-Z),(sx*X,yb,-sx*Z),(0,yb+RH,-sx*Z),(0,yb+RH,-sx*-Z)]; g.quad('shingle',p,[(0,0),(2*Z/1.7,0),(2*Z/1.7,-sl/1.7),(0,-sl/1.7)],n=(sx*RH,X,0))
    q=[tuple(np.array(a)-[0,.16,0]) for a in p][::-1]; g.quad('plank',q,[(0,0),(4,0),(4,3),(0,3)],n=(-sx*RH,-X,0),c=(.4,.38,.4,1))
    for sz in(-1,1):
        a=np.array([sx*X,yb-.08,sz*Z]);b=np.array([0,yb+RH-.08,sz*Z]); m=(a+b)/2; g.box('plank',(-sl/2,-.16,-.07),(sl/2,.14,.07),K,rot=True,c=(.66,.6,.58,1),R=rotm('z',-sx*math.atan2(RH,X)),o=m)
for sz in(-1,1):
    zz=sz*(D+o); p=[(-W-o,h2-.05,zz),(W+o,h2-.05,zz),(0,yb+RH-.3,zz)]; p=p if sz>0 else [p[1],p[0],p[2]]; g.tri('plank',p,[(0,0,sz)]*3,[(0,0),(3.8,0),(1.9,-1.8)],[(.85,.82,.82,1)]*3,[0,1,2])
g.box('shingle',(-.16,yb+RH-.12,-Z),(.16,yb+RH+.1,Z),1.7,c=(.8,.8,.85,1))
def window(cx,cy,cz,ax,s,w=.5,hh=.62):
    e=np.array(ax,float); a=np.array([0,0,1.]) if ax[0] else np.array([1.,0,0]); C=np.array([cx,cy,cz])
    def bx(tex,u0,u1,v0,v1,d,c):
        lo=C+a*u0+np.array([0,v0,0])-e*.05; hi=C+a*u1+np.array([0,v1,0])+e*d; g.box(tex,tuple(np.minimum(lo,hi)),tuple(np.maximum(lo,hi)),K,c=c)
    bx('glow',-w,w,-hh,hh,.02,(1,.78,.42,1)); 
    for u in(-w,w-.12): bx('plank',u,u+.12,-hh-.1,hh+.1,.12,dk)
    for v in(-hh-.1,hh): bx('plank',-w-.1,w+.1,v,v+.12,.14,dk)
    bx('plank',-.035,.035,-hh,hh,.07,dk); bx('plank',-w,w,-.035,.035,.07,dk)
window(-W-o,4.95,-1.6,(-1,0,0),1);window(-W-o,4.95,1.6,(-1,0,0),1);window(0,4.9,-D-o,(0,0,-1),1);window(0,4.9,D+o,(0,0,1),1);window(-W,1.75,1.9,(-1,0,0),1,.4,.5);window(0,1.7,-D,(0,0,-1),1,.45,.5)
g.box('plank',(-W-.1,-.2,-1.35),(-W+.05,2.25,-.05),1.3,c=(.8,.62,.5,1)); g.box('plank',(-W-.16,-.2,-1.5),(-W+.02,2.4,-1.32),K,c=dk); g.box('plank',(-W-.16,-.2,-.08),(-W+.02,2.4,.1),K,c=dk); g.box('plank',(-W-.18,2.25,-1.55),(-W+.02,2.47,.15),K,rot=True,c=dk)
for i in range(3): g.box('brick',(-W-.4*(3-i),-1,-1.6),(-W,-.55+.22*i,.2),1.7)
g.box('brick',(1.1,yb+.6,1.3),(1.95,yb+RH+1.0,2.15),1.7)
for zc in(-2.4,2.9):                                          # 藤蔓
    g.tri('vine',[(-W-.31,.4,zc-1.1),(-W-.31,.4,zc+1.1),(-W-.31,2.75,zc+1.1),(-W-.31,2.75,zc-1.1)],[(-1,.5,0)]*4,[(0,1),(1,1),(1,0),(0,0)],[(.8,.8,.8,0)]*2+[(1,1,1,0)]*2,[0,1,2,0,2,3])
M['house']=g.s
g=G()                                                         # 圍欄一節，長 2.4 沿 z
for z in(-1.2,): g.box('plank',(-.09,-.5,z-.09),(.09,1.15,z+.09),K,c=(.72,.68,.66,1))
g.box('plank',(-.04,.42,-1.2),(.04,.56,1.2),K,rot=True,c=(.8,.75,.7,1)); g.box('plank',(-.04,.82,-1.2),(.04,.96,1.2),K,rot=True,c=(.85,.8,.74,1)); M['fence']=g.s
g=G(); g.box('plank',(-.07,-.4,-.07),(.07,1.9,.07),K,c=dk); g.box('plank',(-.13,1.85,-.13),(.13,1.95,.13),K,c=(.4,.36,.36,1)); fire(g,0,1.93,0,.46,.72); M['torch']=g.s
g=G(); g.box('plank',(-.4,0,-.4),(.4,.72,.4),1.0); 
for a in(-.36,.28):
    g.box('plank',(-.42,0,a),(.42,.74,a+.08),K,c=dk)
M['crate']=g.s
dk=(.52,.48,.48,1); IR=(1,1,1,1)
# ---- 礦坑道具 ----
g=G()                                                         # 坑木支架，寬 4.6、高 3.3，面朝 z
for s_ in(-1,1):
    g.box('plank',(-.15,-.4,-.15),(.15,3.35,.15),1.3,R=rotm('z',s_*.07),o=(s_*2.15,0,0),c=(.80,.74,.72,1)); g.box('plank',(-.09,-.6,-.08),(.09,.6,.08),1.3,R=rotm('z',s_*-.85),o=(s_*1.62,2.95,0),c=(.62,.57,.57,1))
g.box('plank',(-2.55,3.25,-.17),(2.55,3.58,.17),1.3,rot=True,c=(.86,.8,.76,1)); g.box('plank',(-2.3,3.58,-.42),(2.3,3.64,.42),1.3,rot=True,c=(.5,.46,.46,1)); 
for s_ in(-1,1): g.box('iron',(s_*2.0-.2,3.2,-.19),(s_*2.0+.2,3.62,.19),.8)
M['support']=g.s
g=G()                                                         # 鐵軌一節 1.5 公尺，沿 z
for z in(-.55,-.05,.45): g.box('plank',(-.72,-.05,z-.1),(.72,.05,z+.1),1.3,rot=True,c=(.6,.55,.54,1))
for s_ in(-1,1): g.box('iron',(s_*.45-.045,.05,-.76),(s_*.45+.045,.13,.76),.8,c=(1.25,1.2,1.15,1))
M['rail']=g.s
g=G()                                                         # 礦車
for sx in(-1,1):
    p=[(sx*.62,.42,-.80),(sx*.62,.42,.80),(sx*.78,1.12,.95),(sx*.78,1.12,-.95)]; p=p if sx<0 else p[::-1]; g.quad('iron',p,[(0,1),(1.8,1),(2.1,0),(-.2,0)],n=(sx,-.2,0)); q=[tuple(np.array(a_)*[.93,1,.95]) for a_ in p][::-1]; g.quad('iron',q,[(0,1),(1.8,1),(2.1,0),(-.2,0)],n=(-sx,.3,0),c=(.5,.5,.55,1))
for sz in(-1,1):
    p=[(-.62,.42,sz*.8),(.62,.42,sz*.8),(.78,1.12,sz*.95),(-.78,1.12,sz*.95)]; g.quad('iron',p,[(0,1),(1.3,1),(1.5,0),(-.2,0)],n=(0,-.2,sz))
g.box('iron',(-.62,.36,-.8),(.62,.44,.8),.8,c=(.6,.6,.62,1)); g.box('plank',(-.5,.24,-.95),(.5,.36,.95),1.3,c=dk)
for sx in(-1,1):
    for sz in(-.5,.5): g.box('iron',(sx*.45-.05,.12,sz-.18),(sx*.45+.05,.42,sz+.18),.4,c=(.75,.72,.7,1))
    g.box('iron',(sx*.8-.04,1.08,-.98),(sx*.8+.04,1.16,.98),.8,c=(1.3,1.25,1.2,1))
for i,(x,y,z,r_) in enumerate(((-.25,1.08,-.4,.34),(.25,1.12,-.05,.38),(-.15,1.1,.4,.36),(.3,1.02,.55,.28),(-.4,1.0,.05,.26))):
    v,f=ico(1); rq=np.random.default_rng(i); q=[np.array([x,y,z])+p_*r_*rq.uniform(.75,1.1) for p_ in v]
    for a_,b_,c_ in f:
        n=np.cross(q[b_]-q[a_],q[c_]-q[a_]); g.tri('crystal' if i in(1,3) else 'rock',[q[a_],q[b_],q[c_]],[n]*3,[(q[k][0]*.8+q[k][2]*.5,-q[k][1]*.8) for k in(a_,b_,c_)],[(1,1,1,1)]*3,[0,1,2])
M['cart']=g.s
g=G(); cyl(g,'plank',[(0,.30),(.22,.37),(.52,.39),(.82,.36),(1.0,.30)],10,3,1.0)
for y in(.16,.78): cyl(g,'iron',[(y,.375),(y+.09,.385)],10,3,.4)
g.tri('plank',[(math.cos(2*math.pi*j/10)*.30,.97,math.sin(2*math.pi*j/10)*.30) for j in range(10)],[(0,1,0)]*10,[(math.cos(2*math.pi*j/10)*.25,math.sin(2*math.pi*j/10)*.25) for j in range(10)],[(.7,.66,.64,1)]*10,sum([[0,j+1,j] for j in range(1,9)],[])); M['barrel']=g.s
g=G(); g.box('plank',(-.03,0,-.03),(.03,1.0,.03),1.3,R=rotm('x',.32)); g.box('iron',(-.035,.93,-.40),(.035,1.02,.34),.6,R=rotm('x',.32),c=(1.3,1.3,1.3,1)); M['pickaxe']=g.s
g=G(); g.box('iron',(-.05,-.28,0),(.05,.10,.10),.5); g.box('plank',(-.045,-.30,.10),(.045,.30,.19),1.0,R=rotm('x',.35),o=(0,.06,.12),c=dk); g.box('iron',(-.09,.28,.20),(.09,.38,.38),.4); fire(g,0,.34,.30,.44,.70); M['walltorch']=g.s
def shard(g,p,d,L,r,seed=0,tex='crystal'):
    p=np.array(p,float);d=np.array(d,float);d/=np.linalg.norm(d);u_=np.cross(d,[.3,.1,1]);u_/=np.linalg.norm(u_);w_=np.cross(d,u_); K=5; rq=np.random.default_rng(seed); ph=rq.uniform(0,6)
    ring=lambda t,r_:[p+d*t+(u_*math.cos(ph+2*math.pi*k/K)+w_*math.sin(ph+2*math.pi*k/K))*r_ for k in range(K)]; a_,b_=ring(-.1,r*.82),ring(L*.68,r); tip=p+d*L+u_*r*.25
    for k in range(K):
        m=(k+1)%K; n=(a_[k]+a_[m])/2-p; n-=d*(n@d); u0=(k%4)*.25
        g.quad(tex,[a_[k],a_[m],b_[m],b_[k]],[(u0+.01,1),(u0+.24,1),(u0+.24,.32),(u0+.01,.32)],n=n); g.tri(tex,[b_[k],b_[m],tip],[n+d*.6]*3,[(u0+.01,.32),(u0+.24,.32),(u0+.12,0)],[(1.15,1.15,1.15,1)]*3,[0,1,2])
g=G(); [shard(g,p_,d_,L_,r_,i) for i,(p_,d_,L_,r_) in enumerate((((0,0,0),(.05,1,.02),1.9,.30),((.3,0,.1),(.55,1,.1),1.2,.22),((-.3,0,.05),(-.6,1,.2),1.35,.22),((.05,0,-.3),(.1,1,-.7),1.0,.18),((-.1,0,.35),(-.15,1,.7),.85,.16)))]; M['crystalA']=g.s
g=G(); [shard(g,p_,d_,L_,r_,i+9) for i,(p_,d_,L_,r_) in enumerate((((0,0,0),(-.25,1,.1),1.5,.26),((.28,0,-.05),(.45,1,-.2),1.75,.25),((-.25,0,-.2),(-.9,1,-.3),.95,.17),((.1,0,.3),(.2,1,.8),.8,.15)))]; M['crystalB']=g.s
g=G(); [shard(g,p_,d_,L_,r_,i+20) for i,(p_,d_,L_,r_) in enumerate((((0,0,0),(.12,1,-.05),2.4,.36),((-.35,0,.1),(-.4,1,.15),1.5,.25),((.38,0,.15),(.7,1,.3),1.2,.22),((0,0,-.35),(0,1,-.6),1.3,.2),((.3,0,-.3),(.8,1,-.7),.8,.15),((-.35,0,-.25),(-.9,1,-.4),.8,.14)))]; M['crystalC']=g.s
g=G(); [shard(g,p_,d_,L_,r_,i+30) for i,(p_,d_,L_,r_) in enumerate((((0,0,0),(0,.35,1),1.3,.24),((.3,.1,0),(.7,.3,1),1.0,.19),((-.3,-.05,0),(-.7,.1,1),1.1,.2),((.05,-.3,0),(.15,-.6,1),.8,.16),((-.1,.35,0),(-.2,1,.9),.85,.16)))]; M['crystalW']=g.s
g=G(); [shard(g,p_,d_,L_,r_,i+40) for i,(p_,d_,L_,r_) in enumerate((((0,-.3,0),(.04,1,0),2.3,.30),((.22,-.3,.12),(.35,1,.2),1.5,.20),((-.2,-.3,-.1),(-.4,1,-.15),1.6,.20)))]; M['spike']=g.s
rock('pebble',.20,(1.3,.7,1),11,1)
def hangcard(name,tex,w,h,n=2,c0=.55):
    g=G()
    for i in range(n):
        a_=math.pi*i/n if n>1 else 0; d=np.array([math.cos(a_),0,math.sin(a_)]); g.tri(tex,[-d*w/2+[0,-h,0],d*w/2+[0,-h,0],d*w/2,-d*w/2],[(0,-.4,.6)]*4,[(0,1),(1,1),(1,0),(0,0)],[(1,1,1,.6)]*2+[(c0,)*3+(0,)]*2,[0,1,2,0,2,3])
    M[name]=g.s
hangcard('roots','roots',1.7,2.0); hangcard('hangvine','hangvine',2.6,4.2,1,.7)
def cards(name,tex,n,w,h,seed,lean=.15,spread=0,shade=(.55,1.05)):
    g=G(); r=np.random.default_rng(seed)
    for i in range(n):
        a=math.pi*i/n+r.uniform(-.2,.2); d=np.array([math.cos(a),0,math.sin(a)]); q=np.array([-d[2],0,d[0]]); o=q*r.uniform(-spread,spread); l=q*r.uniform(-lean,lean)*h
        g.tri(tex,[o-d*w/2,o+d*w/2,o+d*w/2+l+[0,h,0],o-d*w/2+l+[0,h,0]],[(0,1,0)]*4,[(0,1),(1,1),(1,0),(0,0)],[(shade[0],)*3+(0,)]*2+[(shade[1],)*3+(1,)]*2,[0,1,2,0,2,3])
    M[name]=g.s
cards('shroom','shroom',2,.75,.62,6,.05,.05,(.9,1.1)); cards('rootgrass','rootgrass',3,.8,.5,7,.2,.15)
g=G()                                                         # 寶箱：箱身與箱蓋分開（箱蓋的轉軸在後緣）
g.box('plank',(-.5,0,-.33),(.5,.42,.33),1.0,rot=True); 
for x in(-.44,0,.44): g.box('iron',(x-.05,-.01,-.35),(x+.05,.44,.35),.6,c=(1.2,1.0,.6,1))
M['chest']=g.s; g=G(); g.box('plank',(-.5,0,0),(.5,.16,.66),1.0,rot=True); g.box('plank',(-.46,.16,.06),(.46,.26,.60),1.0,rot=True,c=(1.1,1.05,1,1))
for x in(-.44,0,.44): g.box('iron',(x-.05,-.01,-.02),(x+.05,.28,.68),.6,c=(1.2,1.0,.6,1))
g.box('iron',(-.08,-.12,.66),(.08,.08,.72),.3,c=(1.6,1.35,.7,1)); M['lid']=g.s
g=G()                                                         # 鐵柵門
for x in np.linspace(-1.9,1.9,9): g.box('iron',(x-.05,-.3,-.05),(x+.05,3.3,.05),.8)
for y in(.5,1.7,2.9): g.box('iron',(-2.1,y,-.07),(2.1,y+.12,.07),.8,c=(1.2,1.15,1.1,1))
M['gate']=g.s
g=G()                                                         # 礦坑口：粗木框、黑洞、告示板。面朝 -z
for s_ in(-1,1): g.box('plank',(s_*2.1-.28,-.6,-.3),(s_*2.1+.28,3.6,.5),1.4,c=(.8,.74,.72,1)); g.box('brick',(s_*2.75-.45,-.8,-.1),(s_*2.75+.45,3.3,1.2),1.7)
g.box('plank',(-2.75,3.5,-.42),(2.75,4.05,.6),1.4,rot=True,c=(.88,.82,.78,1)); g.box('plank',(-2.2,4.05,-.25),(2.2,4.35,.6),1.4,rot=True,c=(.65,.6,.58,1)); g.box('brick',(-3.2,3.3,.1),(3.2,5.0,1.4),1.7); g.quad('dark',[(1.9,-.6,.45),(-1.9,-.6,.45),(-1.9,3.6,.45),(1.9,3.6,.45)],[(0,0)]*4,n=(0,0,-1))
g.box('plank',(-1.0,3.62,-.52),(1.0,3.95,-.42),1.3,rot=True,c=(1.25,1.15,1.0,1)); 
for s_ in(-1,1): g.box('iron',(s_*2.1-.33,3.35,-.35),(s_*2.1+.33,3.75,.55),.8)
M['portal']=g.s
g=G()                                                         # 木橋：沿 z 長 9，微拱；高度公式要跟 Forest.bridge 一致
nb=26
for i in range(nb):
    z=-4.5+9*(i+.5)/nb; y=.52*(1-(z/4.5)**2); g.box('plank',(-1.35,y-.10,z-.165),(1.35,y,z+.165),1.3,rot=True,c=((.95,.9,.86,1) if i%3 else (.78,.73,.7,1)))
for s_ in(-1,1):
    for z in(-4.3,-2.15,0,2.15,4.3): y=.52*(1-(z/4.5)**2); g.box('plank',(s_*1.3-.08,y-.5,z-.08),(s_*1.3+.08,y+1.0,z+.08),1.3,c=dk)
    for k in range(4):
        z0,z1=-4.3+2.15*k,-4.3+2.15*(k+1); y0,y1=[.52*(1-(z/4.5)**2) for z in(z0,z1)]; an=-math.atan2(y1-y0,z1-z0); L_=math.hypot(y1-y0,z1-z0)/2
        for hh in(.86,.46): g.box('plank',(-.05,-.055,-L_),(.05,.055,L_),1.3,rot=False,R=rotm('x',an),o=(s_*1.3,(y0+y1)/2+hh,(z0+z1)/2),c=(.72,.66,.64,1))
    for z in(-2.2,2.2): g.box('plank',(s_*1.0-.12,-2.4,z-.12),(s_*1.0+.12,.45,z+.12),1.3,c=dk)
M['bridge']=g.s
g=G()                                                         # 營火
for k in range(7): a_=k*.9; g.box('rock',(-.13,-.05,-.1),(.13,.14,.1),1.6,R=rotm('y',a_),o=(math.cos(a_)*.55,0,math.sin(a_)*.55))
for k in range(4): g.box('bark',(-.06,-.45,-.06),(.06,.45,.06),.8,R=rotm('y',k*.8+.3)@rotm('z',1.15),o=(0,.16,0),c=(.7,.66,.64,1))
fire(g,0,.10,0,1.05,1.35,3); M['campfire']=g.s
g=G(); g.box('plank',(-.07,-.4,-.07),(.07,1.7,.07),1.3,c=dk)
g.box('plank',(-.62,1.18,-.12),(.52,1.5,-.05),1.3,rot=True,c=(1.1,1.02,.92,1)); g.box('plank',(-.42,.78,-.12),(.66,1.06,-.05),1.3,rot=True,c=(.98,.9,.82,1)); M['signpost']=g.s
g=G()                                                         # 板凳
g.box('plank',(-.8,.4,-.2),(.8,.5,.2),1.3,rot=True); 
for x in(-.6,.6): g.box('plank',(x-.07,-.1,-.16),(x+.07,.4,.16),1.3,c=dk)
M['bench']=g.s
def climbwall(name,w,h,seed,back=.5):                          # 爬滿常春藤的岩壁，面朝 -z，底部中心在原點
    g=G(); r_=np.random.default_rng(seed); nx,ny=int(w/.55),int(h/.55); gr=r_.random((40,40))
    def nz_(a_,b_): i,j=int(a_)%40,int(b_)%40; u,v=a_%1,b_%1; return (gr[i,j]*(1-u)+gr[(i+1)%40,j]*u)*(1-v)+(gr[i,(j+1)%40]*(1-u)+gr[(i+1)%40,(j+1)%40]*u)*v
    def P_(i,j):
        x=-w/2+w*i/nx; y=-.8+(h+.8)*j/ny; e=min(1,(w/2-abs(x))/.9+.0); d=-(.30*nz_(x*.8+20,y*.8+20)+.42*nz_(x*.35+9,y*.35+9)+.16*abs((y*.5+nz_(x*.3+3,y*.1+3)*1.2)%1-.5)*2)*max(.0,e)-.05; k=max(0,(y-h+.7)/.7); return np.array([x,y-(.25*k*k),d*(1-k*k)+back*k*k-(1-max(0,e))*0+ (1-e)*1.1*(e<1)])
    for i in range(nx):
        for j in range(ny):
            q=[P_(i,j),P_(i+1,j),P_(i+1,j+1),P_(i,j+1)]; n=np.cross(q[1]-q[0],q[2]-q[0]); n=-n if n[2]>0 else n; g.quad('rock',q[::-1],[(p_[0]/6.4,-p_[1]/6.4) for p_ in q[::-1]],n=n)
    for _ in range(int(w*h*3.6)):                              # 葉叢：中間密、邊緣稀
        x=r_.uniform(-w/2,w/2); y=r_.uniform(0,h+.1); ed=min(1,(w/2-abs(x))/1.4)
        if r_.random()>ed*.95+.05*(nz_(x+5,y+5)>.5): continue
        i=(x+w/2)/w*nx; j=(y+.8)/(h+.8)*ny; b_=P_(i,j)+np.array([0,0,-.10-r_.uniform(0,.22)]); s_=r_.uniform(.34,.62); a_=r_.uniform(0,6.28); tl=r_.uniform(-.45,.45); ax=np.array([math.cos(a_),math.sin(a_),0]); ay=np.array([-math.sin(a_),math.cos(a_),0]); nn=np.array([tl,.25+r_.uniform(-.2,.3),-1.]); nn/=np.linalg.norm(nn); ax=ax-nn*(ax@nn); ay=ay-nn*(ay@nn); l_=r_.uniform(.62,1.12)
        g.tri('ivy',[b_-ax*s_-ay*s_,b_+ax*s_-ay*s_,b_+ax*s_+ay*s_,b_-ax*s_+ay*s_],[nn+[0,.35,0]]*4,[(0,1),(1,1),(1,0),(0,0)],[(l_*.8,l_*.8,l_*.8,.12)]*2+[(l_,l_,l_,.12)]*2,[0,1,2,0,2,3])
    for x in np.arange(-w/2+.8,w/2-.6,1.5):                    # 頂緣垂下的藤
        y=h+.05; n=(0,.3,-1); ww=.95; hh=r_.uniform(1.6,3.0); z=-.62; g.tri('hangvine',[(x-ww,y-hh,z),(x+ww,y-hh,z),(x+ww,y,z+.35),(x-ww,y,z+.35)],[n]*4,[(0,1),(1,1),(1,0),(0,0)],[(1,1,1,.3)]*2+[(.85,.85,.85,0)]*2,[0,1,2,0,2,3])
    M[name]=g.s
climbwall('ivywall',9.6,7.6,3); climbwall('ivycave',7.8,6.1,8)
# ============================================================ 村莊
WT=(.92,.86,.80,1)
def cottage(name,W,D,h,RH,wall,seed):                          # 農舍：石基、木牆、陡屋頂。正面朝 -x
    g=G(); r_=np.random.default_rng(seed); K=1.6; o=.12
    g.box('brick',(-W,-1.4,-D),(W,.85,D),1.7); g.box('plank',(-W-o,.85,-D-o),(W+o,h,D+o),K,skip='-y',c=wall); g.box('plank',(-W-o-.06,.78,-D-o-.06),(W+o+.06,.95,D+o+.06),K,rot=True,c=dk)
    for sx in(-1,1):
        for z in(-D-o,-D*.36,D*.36,D+o): g.box('plank',(sx*(W+o)-.10,.9,z-.10),(sx*(W+o)+.10,h,z+.10),K,c=dk)
        g.box('plank',(sx*(W+o)-.09,h-.2,-D-o),(sx*(W+o)+.09,h,D+o),K,rot=True,c=dk)
    ov=.5; X=W+o+ov; Z=D+o+ov; yb=h-.28; sl=math.hypot(X,RH)
    for sx in(-1,1):
        p=[(sx*X,yb,sx*Z),(sx*X,yb,-sx*Z),(0,yb+RH,-sx*Z),(0,yb+RH,sx*Z)]; g.quad('shingle',p,[(0,0),(2*Z/1.7,0),(2*Z/1.7,-sl/1.7),(0,-sl/1.7)],n=(sx*RH,X,0),c=(1.02,.94,.88,1))
        q=[tuple(np.array(a)-[0,.15,0]) for a in p][::-1]; g.quad('plank',q,[(0,0),(4,0),(4,3),(0,3)],n=(-sx*RH,-X,0),c=(.4,.38,.4,1))
        for sz in(-1,1):
            a=np.array([sx*X,yb-.08,sz*Z]);b=np.array([0,yb+RH-.08,sz*Z]); g.box('plank',(-sl/2,-.15,-.07),(sl/2,.12,.07),K,rot=True,c=(.66,.6,.58,1),R=rotm('z',-sx*math.atan2(RH,X)),o=(a+b)/2)
    for sz in(-1,1):
        zz=sz*(D+o); p=[(-W-o,h-.05,zz),(W+o,h-.05,zz),(0,yb+RH-.25,zz)]; p=p if sz>0 else [p[1],p[0],p[2]]; g.tri('plank',p,[(0,0,sz)]*3,[(0,0),(3,0),(1.5,-1.6)],[tuple(np.array(wall)*[.9,.9,.9,1])]*3,[0,1,2])
    g.box('shingle',(-.15,yb+RH-.1,-Z),(.15,yb+RH+.08,Z),1.7,c=(.8,.8,.85,1))
    def win(c_,ax,s=.42):
        e=np.array(ax,float); a=np.array([0,0,1.]) if ax[0] else np.array([1.,0,0]); C=np.array(c_,float)
        def bx(tex,u0,u1,v0,v1,d,c):
            lo=C+a*u0+np.array([0,v0,0])-e*.05; hi=C+a*u1+np.array([0,v1,0])+e*d; g.box(tex,tuple(np.minimum(lo,hi)),tuple(np.maximum(lo,hi)),K,c=c)
        bx('glow',-s,s,-s,s,.02,(1,.78,.42,1)); bx('plank',-.035,.035,-s,s,.07,dk); bx('plank',-s,s,-.035,.035,.07,dk)
        for u in(-s-.04,s-.06): bx('plank',u,u+.1,-s-.08,s+.08,.12,dk)
        bx('plank',-s-.12,s+.12,-s-.14,-s-.02,.2,dk); bx('plank',-s-.1,s+.1,s,s+.1,.14,dk)
    win((-W-o,1.75,D*.62),(-1,0,0)); win((0,1.8,-D-o),(0,0,-1)); win((0,1.8,D+o),(0,0,1)); win((0,h+.45,-D-o),(0,0,-1),.28); win((0,h+.45,D+o),(0,0,1),.28)
    z0=-D*.36+.55
    g.box('plank',(-W-o-.06,-.1,z0-.6),(-W-o+.05,2.05,z0+.6),1.3,c=(.8,.62,.5,1))
    for z in(z0-.72,z0+.6): g.box('plank',(-W-o-.12,-.1,z),(-W-o+.02,2.2,z+.12),K,c=dk)
    g.box('plank',(-W-o-.14,2.08,z0-.78),(-W-o+.02,2.26,z0+.78),K,rot=True,c=dk); g.box('iron',(-W-o-.10,.95,z0+.36),(-W-o-.05,1.06,z0+.46),.3,c=(1.6,1.3,.6,1))
    g.box('brick',(-W-o-.75,-1,z0-.8),(-W,-.02,z0+.8),1.7); g.box('brick',(W*.35,yb+.4,-D*.55-.36),(W*.35+.72,yb+RH+.8,-D*.55+.36),1.7)
    M[name]=g.s
cottage('cottageA',2.0,2.5,2.75,2.5,WT,1); cottage('cottageB',1.8,2.0,2.55,2.2,(1.08,.98,.84,1),2)
def sack(g,x,y,z,s=1.,c=(.86,.76,.60,1)):
    a=[(0,.24),(.10,.33),(.30,.34),(.46,.24),(.54,.10),(.60,.16)]; b=G(); cyl(b,'cloth',[(q[0]*s,q[1]*s) for q in a],8,3,.5); q=b.s['cloth']; v=np.array(q['v']).reshape(-1,3)+[x,y,z]
    for i in range(0,len(v),4): g.tri('cloth',[tuple(p) for p in v[i:i+4]],[q['n'][3*k:3*k+3] for k in range(i,i+4)],[q['u'][2*k:2*k+2] for k in range(i,i+4)],[c]*4,[0,1,2,0,2,3])
g=G(); sack(g,0,0,0); sack(g,.52,0,.22,.9); sack(g,.2,.02,.6,.8,(.74,.70,.60,1)); M['sacks']=g.s
g=G()                                                         # 補給處：櫃台、條紋布棚、後方貨架。正面朝 -x，長 4 沿 z
for z in(-2.0,2.0): g.box('plank',(-.98,-.4,z-.08),(-.82,2.35,z+.08),1.3,c=dk); g.box('plank',(1.12,-.4,z-.08),(1.28,3.05,z+.08),1.3,c=dk)
g.box('plank',(-.95,0,-1.9),(-.72,.98,1.9),1.3,rot=True); g.box('plank',(-1.12,.98,-2.05),(-.45,1.09,2.05),1.3,rot=True,c=(1.15,1.05,.95,1))
for z in(-1.9,-.62,.62,1.9): g.box('plank',(-1.0,0,z-.07),(-.90,.98,z+.07),1.3,c=dk)
A=np.array([-1.55,2.18]);B=np.array([1.35,3.08])
for k in range(10):
    z0,z1=-2.3+.46*k,-2.3+.46*(k+1); cc=(1.05,.30,.26,1) if k%2 else (1.15,1.08,.95,1)
    p=[(A[0],A[1],z0),(A[0],A[1],z1),(B[0],B[1],z1),(B[0],B[1],z0)]; u=[(0,0),(.46,0),(.46,-3),(0,-3)]; g.quad('cloth',p,u,n=(-.3,1,0),c=cc); g.quad('cloth',[tuple(np.array(q)-[0,.03,0]) for q in p][::-1],u,n=(.3,-1,0),c=tuple(np.array(cc)*[.5,.5,.5,1])); 
    d_=.26 if k%2 else .34; g.quad('cloth',[(A[0],A[1]-d_,z0),(A[0],A[1]-d_,z1),(A[0],A[1],z1),(A[0],A[1],z0)],u,n=(-1,.2,0),c=cc); g.quad('cloth',[(A[0]+.01,A[1]-d_,z1),(A[0]+.01,A[1]-d_,z0),(A[0]+.01,A[1],z0),(A[0]+.01,A[1],z1)],u,n=(1,.2,0),c=tuple(np.array(cc)*[.6,.6,.6,1]))
for y in(.25,1.05,1.85): g.box('plank',(.86,y,-1.95),(1.26,y+.07,1.95),1.3,rot=True,c=(.95,.88,.82,1))
g.box('plank',(1.24,0,-1.95),(1.30,2.7,1.95),1.3,c=(.7,.65,.62,1))
r_=np.random.default_rng(5)
for y in(.32,1.12,1.92):
    z=-1.8
    while z<1.7:
        w_=r_.uniform(.18,.42); h_=r_.uniform(.18,.5); k=r_.integers(4)
        if k==0: g.box('cloth',(.92,y,z),(1.2,y+h_*.6,z+w_),.5,c=(1.2,1.15,1.05,1))
        elif k==1: g.box('plank',(.92,y,z),(1.2,y+h_,z+w_),.8,c=(1.1,.95,.8,1))
        elif k==2: g.box('cloth',(.92,y,z),(1.2,y+h_*.7,z+w_),.5,c=(.55,.62,.50,1))
        else: g.box('iron',(.95,y,z),(1.18,y+h_*.8,z+w_*.7),.5,c=(1.3,1.0,.62,1))
        z+=w_+r_.uniform(.05,.2)
for i in range(4): g.box('cloth',(-.98,1.09,-1.55+i*.2),(-.72,1.23,-1.40+i*.2),.4,c=(1.25,1.2,1.12,1))        # 櫃台上的繃帶卷
for i in range(7): g.box('plank',(-.95+.04*(i%3),1.10+.035*(i//3),.15+.05*(i%3)),(-.92+.04*(i%3),1.13+.035*(i//3),1.05+.05*(i%3)),.6,c=(1.2,1.1,.9,1))      # 一捆箭
g.box('cloth',(-.98,1.10,1.0),(-.80,1.26,1.16),.4,c=(1.1,.3,.3,1)); g.box('plank',(-.98,1.09,1.35),(-.62,1.30,1.75),.8,c=(.9,.75,.62,1))
g.box('plank',(-1.62,1.55,-.55),(-1.56,1.92,.55),1.3,rot=True,c=(1.2,1.1,.95,1)); 
for z in(-.42,.42): g.box('iron',(-1.6,1.9,z-.015),(-1.57,2.2,z+.015),.4)
M['stall']=g.s
g=G()                                                         # 水井
cyl(g,'brick',[(-.6,.92),(.72,.92)],12,4,1.7); cyl(g,'brick',[(.80,.62),(-.3,.62)],12,3,1.7)
for j in range(12):
    a,b=2*math.pi*j/12,2*math.pi*(j+1)/12; q=lambda a,r,y:(math.cos(a)*r,y,math.sin(a)*r)
    g.quad('brick',[q(a,1.0,.80),q(a,.60,.80),q(b,.60,.80),q(b,1.0,.80)],[(0,0),(0,.3),(.3,.3),(.3,0)],n=(0,1,0),c=(1.1,1.1,1.12,1)); g.quad('brick',[q(a,1.0,.66),q(a,1.0,.80),q(b,1.0,.80),q(b,1.0,.66)],[(0,0),(0,-.1),(.3,-.1),(.3,0)],n=(math.cos(a),0,math.sin(a)))
for s_ in(-1,1): g.box('plank',(-.09,.3,s_*.86-.09),(.09,2.35,s_*.86+.09),1.3,c=dk)
g.box('plank',(-.06,1.62,-.9),(.06,1.74,.9),1.3,rot=True,c=(.8,.74,.7,1)); g.box('cloth',(-.015,1.0,-.015),(.015,1.66,.015),.4); g.box('plank',(-.15,.88,-.15),(.15,1.14,.15),.7,c=(.95,.85,.75,1))
for s_ in(-1,1): p=[(s_*.95,2.10,s_*1.2),(s_*.95,2.10,-s_*1.2),(0,2.85,-s_*1.2),(0,2.85,s_*1.2)]; g.quad('shingle',p,[(0,0),(1.4,0),(1.4,-.75),(0,-.75)],n=(s_*.75,.95,0)); g.quad('plank',[tuple(np.array(a)-[0,.08,0]) for a in p][::-1],[(0,0),(2,0),(2,1),(0,1)],n=(-s_*.75,-.95,0),c=(.45,.42,.42,1))
M['well']=g.s
def pole(g,x,z,r,h,seed,c=(1,1,1,1)):
    b=G(); cyl(b,'bark',[(-.7,r),(h,r*.95),(h+.42,.02)],6,2,1.2); q=b.s['bark']; g.tri('bark',[tuple(p) for p in np.array(q['v']).reshape(-1,3)+[x,0,z]],np.array(q['n']).reshape(-1,3).tolist(),np.array(q['u']).reshape(-1,2).tolist(),[c]*(len(q['v'])//3),q['i'])
for nm,sd in(('palisadeA',1),('palisadeB',2)):               # 木樁圍牆一節，長 2.4 沿 z
    g=G(); r_=np.random.default_rng(sd)
    for k in range(7): u=r_.uniform(.95,1.3); pole(g,r_.uniform(-.04,.04),-1.2+.343*(k+.5),.185,2.15+r_.uniform(-.18,.22),k,(u,u*.97,u*.94,1))
    for y in(.75,1.65): g.box('plank',(.15,y,-1.2),(.25,y+.14,1.2),1.3,rot=True,c=dk)
    M[nm]=g.s
g=G()                                                         # 村口大門：寬 4.4 沿 x，門扇向外敞開（面朝 +z 是村外）
for s_ in(-1,1):
    pole(g,s_*2.5,0,.30,3.9,1,(1.1,1.05,1.0,1)); pole(g,s_*3.05,.05,.24,2.9,2); g.box('plank',(-.10,-1.3,-.09),(.10,1.3,.09),1.3,R=rotm('z',s_*.8),o=(s_*1.75,3.0,0),c=dk)
    for k in range(5): g.box('plank',(-.05,.12,.1+k*.37),(.05,2.35-.05*(k%2),.1+k*.37+.35),1.3,R=rotm('y',s_*.35),o=(s_*2.25,0,.1),c=(.92,.85,.8,1))
    for y in(.5,1.8): g.box('iron',(-.075,y,.05),(.075,y+.12,1.95),.8,R=rotm('y',s_*.35),o=(s_*2.25,0,.1))
g.box('plank',(-3.1,3.55,-.2),(3.1,3.9,.2),1.4,rot=True,c=(.88,.82,.78,1)); g.box('shingle',(-3.0,3.95,-.5),(3.0,4.05,.5),1.2)
g.box('plank',(-1.1,2.85,-.06),(1.1,3.4,.06),1.3,rot=True,c=(1.2,1.1,.98,1))
for s_ in(-1,1): g.box('iron',(s_*.8-.02,3.35,-.02),(s_*.8+.02,3.6,.02),.4)
for s_ in(-1,1):
    for f_ in(-1,1): g.quad('cloth',[(s_*1.75-.32,1.75,.24*f_),(s_*1.75+.32,1.75,.24*f_),(s_*1.75+.32,3.5,.24*f_),(s_*1.75-.32,3.5,.24*f_)][::f_],[(0,0),(.64,0),(.64,-1.7),(0,-1.7)][::f_],n=(0,0,f_),c=(.36,.52,.72,1))
M['villagegate']=g.s
g=G(); r_=np.random.default_rng(3)                            # 柴堆
for j in range(4):
    for k in range(7-j):
        b=G(); cyl(b,'bark',[(-.45,.13),(.45,.13)],6,1,1.); q=b.s['bark']; v=np.array(q['v']).reshape(-1,3)@rotm('z',math.pi/2).T+[0,.13+j*.225,(k-(6-j)/2)*.27]; n=np.array(q['n']).reshape(-1,3)@rotm('z',math.pi/2).T; g.tri('bark',[tuple(p) for p in v],n.tolist(),np.array(q['u']).reshape(-1,2).tolist(),[(1.1,1.05,1,1)]*len(v),q['i'])
        for s_ in(-1,1): g.quad('plank',[(s_*.46,.13+j*.225-.10,(k-(6-j)/2)*.27-s_*.10*-1),(s_*.46,.13+j*.225-.10,(k-(6-j)/2)*.27+s_*.10*-1),(s_*.46,.13+j*.225+.10,(k-(6-j)/2)*.27+s_*.10*-1),(s_*.46,.13+j*.225+.10,(k-(6-j)/2)*.27-s_*.10*-1)],[(0,0),(.1,0),(.1,.1),(0,.1)],n=(s_,0,0),c=(1.3,1.15,.9,1))
M['woodpile']=g.s
g=G()                                                         # 菜圃：三條壟，種子長成的菜用蕨葉貼圖
for k in range(3): g.box('dirt',(-.35+k*1.0-1.0,-.2,-1.9),(.35+k*1.0-1.0,.16,1.9),2.,c=(.72,.66,.62,1)); 
for x in(-1.7,1.7): g.box('plank',(x-.05,-.2,-2.1),(x+.05,.26,2.1),1.3,rot=True,c=dk)
for z in(-2.1,2.1): g.box('plank',(-1.7,-.2,z-.05),(1.7,.26,z+.05),1.3,rot=True,c=dk)
r_=np.random.default_rng(8)
for k in range(3):
    for i in range(7):
        x,z=k-1.0+r_.uniform(-.06,.06),-1.65+i*.55; s_=r_.uniform(.26,.36)
        for a_ in(.4,1.97): dx,dz=math.cos(a_)*s_,math.sin(a_)*s_; g.tri('tuft',[(x-dx,.12,z-dz),(x+dx,.12,z+dz),(x+dx,.12+s_*1.3,z+dz),(x-dx,.12+s_*1.3,z-dz)],[(0,1,0)]*4,[(0,1),(1,1),(1,0),(0,0)],[(.8,.85,.8,0)]*2+[((1.1,1.2,.9,.4) if k!=1 else (1.35,1.0,.7,.4))]*2,[0,1,2,0,2,3])
M['garden']=g.s
g=G()                                                         # 告示牌：貼著委託
for z in(-.85,.85): g.box('plank',(-.07,-.4,z-.07),(.07,2.05,z+.07),1.3,c=dk)
g.box('plank',(-.05,.85,-.95),(.05,1.85,.95),1.3,rot=True,c=(1.0,.92,.84,1)); g.box('shingle',(-.28,2.02,-1.1),(.28,2.12,1.1),1.2)
for i,(z,y,w_,h_) in enumerate(((-.68,1.15,.36,.5),(-.2,1.0,.4,.42),(.28,1.2,.32,.46),(-.15,1.5,.3,.26),(.64,1.0,.24,.34))): g.box('cloth',(-.08,y,z),(-.05,y+h_,z+w_),.5,c=(1.25,1.15,.92,1))
M['board']=g.s
json.dump(M,open(H+'/env.json','w')); print({k:sum(len(s['i'])//3 for s in a.values()) for k,a in M.items()})
