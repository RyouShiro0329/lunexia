# 像素寫實畫風的樹、石、草。名稱與 ../scenery.py 相同，擺放和碰撞不用改。用法：python3 scenery_pix.py（輸出 env_pix.json）
import re,os,sys,json,math,numpy as np
H=os.path.dirname(os.path.abspath(__file__)); src=open(H+'/../scenery.py').read()
exec(src[:src.index('def spruce(')].replace("os.path.abspath(__file__)","'"+H+"'"))      # 只借用畫面片的工具
i=src.index('def ico('); exec(src[i:src.index('def fire(')]); H=os.path.dirname(os.path.abspath(__file__))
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
def cards(name,n,w,h,seed,lean,spread,lo,hi):
    g=G(); r=np.random.default_rng(seed)
    for i in range(n):
        a=math.pi*i/n+r.uniform(-.25,.25); d=np.array([math.cos(a),0,math.sin(a)]); q=np.array([-d[2],0,d[0]]); o=q*r.uniform(-spread,spread); l=q*r.uniform(-lean,lean)*h; f=i%2; u=(0,1) if f else (1,0)
        g.tri(name,[o-d*w/2,o+d*w/2,o+d*w/2+l+UP*h,o-d*w/2+l+UP*h],[UP]*4,[(u[0],1),(u[1],1),(u[1],0),(u[0],0)],[(lo,)*3+(0,)]*2+[(hi,)*3+(1,)]*2,[0,1,2,0,2,3])
    M[name]=g.s
cards('tuft',3,1.45,.42,1,.25,.34,.72,1.06); cards('tuft2',3,1.45,.62,2,.25,.32,.70,1.08); cards('flower',3,1.2,.62,3,.2,.26,.8,1.05); cards('fern',3,1.3,.74,4,.3,.1,.62,1.0)
g=G(); r=np.random.default_rng(4)
for i in range(11):
    v=r.normal(size=3); v[1]=abs(v[1])*.55+.05; v/=np.linalg.norm(v); a=np.cross(v,[0,1,.1]); a/=np.linalg.norm(a); b=np.cross(a,v); o=v*np.array([.42,.26,.42])+[0,.30,0]; s=.44
    e=.62+.30*v[1]; g.tri('bush',[o-a*s-b*s,o+a*s-b*s,o+a*s+b*s,o-a*s+b*s],[v+[0,.5,0]]*4,[(0,1),(1,1),(1,0),(0,0)],[(e*.7,)*3+(.1,)]*2+[(e+.18,)*3+(.4,)]*2,[0,1,2,0,2,3])
M['bush']=g.s
# 岩石：大塊削面、邊角磨圓，底部較寬
def rock(name,r0,sc,seed,sub=2,flat=.45):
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
rock('rock1',.95,(1.35,.80,1.05),3); rock('rock2',1.7,(1.1,1.0,1.35),5); rock('rock3',.42,(1.35,.72,1.05),8,1)
if __name__=='__main__':
    json.dump(M,open(H+'/env_pix.json','w')); print({k:sum(len(t['i'])//3 for t in m.values()) for k,m in M.items()})
