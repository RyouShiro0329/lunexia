# 魔物造型：野豬 b_、狼 w_、蝙蝠 t_、巨熊 e_。腿沿 -y 做成直的，彎曲由遊戲的反向運動學決定
from functools import partial
from voxlib import *
mesh=partial(mesh,ao=.26,soft=.24,edge=.06)                       # 毛皮的明暗：角落壓暗一點，格子邊線淡一點
CR=[c(0x2f7f95),c(0x3fc4d2,1),c(0x7ff0ec,1),c(0xd2fffa,1)]
def crystal(v,p,d,L,r,seed=0):
    p=np.array(p,float);d=np.array(d,float);d/=np.linalg.norm(d); R=np.random.default_rng(seed+7); up=np.cross(d,[0,0,1.]); up=up/max(1e-6,np.linalg.norm(up)); sd=np.cross(d,up)
    for i in range(int(L*2)):
        t=i/(L*2); q=p+d*(i/2); rad=r*(1 if t<.55 else 1-(t-.55)/.45)+.25; k=math.ceil(rad)
        for a in range(-k,k+1):
            for b in range(-k,k+1):
                if abs(a)+abs(b)*.8<=rad:
                    s=q+up*a+sd*b; v.set(math.floor(s[0]),math.floor(s[1]),math.floor(s[2]),CR[3] if t>.8 or (a==0 and b>0 and t>.3) else (CR[0] if a<0 and t<.35 else CR[1] if a<=0 else CR[2]))
class Fur:
    def __init__(s,cols,seed): s.R=ramp(cols); r=np.random.default_rng(seed); s.g=r.random((24,24,24))
    def n(s,x,y,z,f):
        x,y,z=x*f,y*f,z*f; i,j,k=int(x//1),int(y//1),int(z//1); u,v,w=x-i,y-j,z-k; g=lambda a,b,c_:s.g[(i+a)%24,(j+b)%24,(k+c_)%24]
        L=lambda a,b,t:a+(b-a)*t; return L(L(L(g(0,0,0),g(1,0,0),u),L(g(0,1,0),g(1,1,0),u),v),L(L(g(0,0,1),g(1,0,1),u),L(g(0,1,1),g(1,1,1),u),v),w)
    def __call__(s,bias=lambda x,y,z:0.): return lambda x,y,z: s.R(.21+.50*s.n(x*.8,y*.42,z*.42,.50)+.09*s.n(x,y,z,1.3)+bias(x,y,z))      # 毛色收成大塊明暗，不要雜點
def tufts(v,fur,p=.048,seed=0,down=True,cond=lambda x,y,z:True):     # 表面零星突起一格，讓毛皮有層次
    r=np.random.default_rng(seed); K=list(v.d.items())
    for (x,y,z),cc in K:
        if cc[3]<.5 or not cond(x,y,z): continue
        for n in((1,0,0),(-1,0,0),(0,0,1),(0,0,-1),(0,-1,0) if down else (0,1,0)):
            q=(x+n[0],y+n[1],z+n[2])
            if q not in v.d and r.random()<p*fur.n(x*1.3,y*.4,z*1.3,1.1)*1.6:
                v.d[q]=cc
                if n[1]==0 and r.random()<.6: v.d.setdefault((q[0],q[1]-1,q[2]),mixc(cc,(0,0,0,1),.18))
def reg(name,v,u,p,**k): PIV[name]=[round(float(q),4) for q in p]; mesh(name,v,u,PIV[name],**k)
def bendp(name,v,u,p,L,**k): PIV[name]=[round(float(q),4) for q in p]; mesh(name,v,u,(0,0,0),**k); BEND[name]=L*u
def leg(pre,nm,u,piv,La,Lb,wa,wb,da,db,fu,dark,paw,claw,taper=1.):       # 上段 La、下段 Lb、腳掌
    for s,sn in((1,'L'),(-1,'R')):
        px=piv[0]*s; v=V(); cx=0
        for y in range(-La-1,3):
            t=np.clip(-y/La,0,1); w=wa*(1-t)+wb*1.15*t; d=da*(1-t)+db*1.15*t
            for x in range(-8,8):
                for z in range(-9,9):
                    if (abs(x+.5)/w)**2.4+(abs(z+.5)/d)**2.4<=1: v.set(x,y,z,fu(x+px,y+piv[1],z+piv[2]))
        PIV[pre+nm+'U'+sn]=[px*u,piv[1]*u,piv[2]*u]; mesh(pre+nm+'U'+sn,v,u,(0,0,0))
        v=V()
        for y in range(-Lb,2):
            t=np.clip(-y/Lb,0,1); w=wb*(1-t)+wb*.82*t; d=db*(1-t)+db*.8*t
            for x in range(-7,7):
                for z in range(-7,7):
                    if (abs(x+.5)/w)**2.4+(abs(z+.5)/d)**2.4<=1: v.set(x,y,z,dark(x,y,z) if t>.45 else fu(x+px,y+piv[1]-La,z+piv[2]))
        PIV[pre+nm+'L'+sn]=[px*u,(piv[1]-La)*u,piv[2]*u]; mesh(pre+nm+'L'+sn,v,u,(0,0,0))
        v=V(); paw(v,s); PIV[pre+nm+'F'+sn]=[px*u,(piv[1]-La-Lb)*u,piv[2]*u]; mesh(pre+nm+'F'+sn,v,u,(0,0,0))
def eye(v,x,y,z,s,col=0xff6a3a): v.set(x,y,z,c(col,1)); v.set(x,y,z+1,c(0xffd890,1)); v.set(x,y+1,z,c(0x17110f)); v.set(x,y+1,z+1,c(0x17110f)); v.set(x,y+1,z+2,c(0x17110f)); v.set(x,y,z-1,c(0x17110f))
# ---------------------------------------------------------------- 野豬
def boar():
    u=.05; F=Fur([0x2c2024,0x3d2d2c,0x523b33,0x6a4d3e,0x83634d,0x9c7c60],1); D=shade([0x241b1e,0x2e2326,0x1c1518]); pre='b_'
    B=lambda x,y,z:-.30*np.clip((y-15)/7,0,1)+.24*np.clip((9.5-y)/4,0,1)
    fu=F(B)
    v=V(); v.ell(0,14.3,5,6.4,7.0,8.6,fu,p=2.3); v.ell(0,16,9,5.2,5.6,5.0,fu)
    tufts(v,F,.09,1)
    for z in range(-3,13):                                                                          # 鬃毛
        top=max([y for (x,y,q) in v.d if q==z and x in(-1,0)],default=0)
        if top:
            h=2+int(3.2*math.sin(np.clip((z+4)/16,0,1)*math.pi))+(z%2)
            for k in range(1,h+1):
                for x in((-1,0) if k<h else (-1 if z%2 else 0,)): v.set(x,top+k,z-(k>2),D())
    for i,(p,d,L,r) in enumerate((((4,18,5),(.65,1,-.1),8,1.5),((5,16,2),(1,.75,-.4),6,1.2),((-4,18.5,3),(-.6,1,-.25),9,1.6),((-5.2,16,6),(-1,.7,.2),5,1.1),((3.4,18.5,8),(.4,1,.4),5,1.1),((-3,19,-1),(-.45,1,-.6),6,1.2))): crystal(v,p,d,L,r,i)
    reg(pre+'chest',v,u,(0,14*u,4*u))
    v=V(); v.ell(0,13.4,-8,5.6,6.0,8.2,fu,p=2.3); tufts(v,F,.084,2)
    for z in range(-15,0):
        top=max([y for (x,y,q) in v.d if q==z and x in(-1,0)],default=0)
        if top:
            for k in range(1,2+(z%2)+(1 if z>-7 else 0)): v.set(-1,top+k,z,D()); v.set(0,top+k-(z%2),z,D())
    crystal(v,(3.6,17,-5),(.6,1,-.4),5,1.1,8); crystal(v,(-3.4,17,-8),(-.7,1,-.3),4,1.,9)
    reg(pre+'rear',v,u,(0,14*u,-2*u))
    v=V(); hf=F(lambda x,y,z:-.18*np.clip((y-15)/4,0,1)+.05-.12*np.clip((z-20)/5,0,1))
    v.ell(0,14,14,4.9,5.4,5.4,hf); 
    for z in range(15,26):
        t=(z-15)/10; w=4.2*(1-t)+2.5*t; hi=17.2*(1-t)+13.2*t; lo=10.4*(1-t)+9.4*t
        for x in range(-5,5):
            for y in range(7,19):
                if abs(x+.5)<=w and lo<=y+.5<=hi and not(abs(x+.5)>w-1 and (y+.5>hi-1 or y+.5<lo+1)): v.set(x,y,z,hf(x,y,z))
    tufts(v,F,.06,3,cond=lambda x,y,z:z<19)
    v.box(-3,3,9,14,25,27,shade([0xa9716a,0x98625d,0xb98079]),1)
    for x in(-2,1): v.set(x,12,27,c(0x2d191b)); v.set(x,12,26,c(0x2d191b)); v.set(x,11,27,c(0x2d191b)) 
    IV=shade([0xf2ead2,0xe4d8ba]); IVD=c(0xb9a986)
    for s in(1,-1):
        X=(lambda a:a) if s>0 else (lambda a:-1-a)
        for k,(x,y,z) in enumerate(((3,9,21),(4,9,22),(4,10,23),(5,11,24),(5,12,24),(5,13,24),(5,14,23),(4,15,23))):
            for q in((0,0,0),(0,0,-1),(0,-1,0)): 
                if k>5 and q!=(0,0,0): continue
                v.set(X(x),y+q[1],z+q[2],IV() if k>1 else IVD)
        for x,y,z in((3,8,19),(4,8,19),(4,9,19),(4,10,20)): v.set(X(x),y,z,IVD)
        eye(v,X(4),14,17,s); v.set(X(4),15,17,D()); v.set(X(4),15,18,D()); v.set(X(4),15,19,D())
        for k in range(5):                                                                            # 耳
            for w in range(0,3-(k>2)): v.set(X(3+w+k//3),18+k,12+k//2,D() if w!=1 else c(0x8a5a55)); v.set(X(3+w+k//3),18+k,11+k//2,D())
    crystal(v,(1.6,17.5,14),(.35,1,.1),4,1.0,11)
    reg(pre+'head',v,u,(0,15*u,12*u))
    v=V(); v.box(-2,2,7,10,16,24,lambda x,y,z:hf(x,y-3,z),1); v.box(-2,2,9,10,17,23,c(0x6b2f33)); reg(pre+'jaw',v,u,(0,9.6*u,15*u))
    def hoof(v,s): v.box(-2,2,0,3,-2,2,D,1); v.box(-2,2,0,2,-2,3,lambda x,y,z:c(0x15100f) if x in(-1,0) and z>0 and False else c(0x1f1817),1); v.set(-1 if s>0 else 0,0,2,c(0x3a2c28))
    leg(pre,'f',u,(3.6,10.5,8),6,5,2.7,1.9,3.2,2.1,fu,D,hoof,0); leg(pre,'h',u,(3.2,11.5,-11),6,6,2.8,1.8,3.9,2.0,fu,D,hoof,0)
    v=V()
    for y in range(8):
        v.set(0,-1-y,0,fu(0,14,0)); 
        if y>4: 
            for q in((1,0),(-1,0),(0,1),(0,-1)): v.set(q[0],-1-y,q[1],D())
    bendp(pre+'tail',v,u,(0,15*u,-15.4*u),8)
# ---------------------------------------------------------------- 狼
def wolf():
    u=.045; pre='w_'; F=Fur([0x20242f,0x313847,0x475164,0x616d81,0x8390a2,0xb4bdc9,0xdce1e6],3); D=shade([0x1b1f29,0x262b37,0x20242f]); 
    B=lambda x,y,z:-.22*np.clip((y-17)/4,0,1)+.40*np.clip((13-y)/4,0,1); fu=F(B)
    v=V(); v.ell(0,15,3,4.0,5.0,7.0,fu,p=2.2); v.ell(0,16.6,7.5,4.2,4.8,4.4,fu); tufts(v,F,.126,1)
    for z in range(-4,9,1):
        top=max([y for (x,y,q) in v.d if q==z and x in(-1,0)],default=0)
        for k in range(1,2+(z%3==0)+(z>2)): v.set(-1+(z%2),top+k,z-k//2,D())
    crystal(v,(2.4,18.6,3),(.55,1,-.35),6,1.1,1); crystal(v,(-2.2,18.8,0),(-.5,1,-.5),5,1.,2); crystal(v,(-1.6,19.2,6),(-.35,1,.1),4,.9,3)
    reg(pre+'chest',v,u,(0,15.5*u,3*u))
    v=V(); v.ell(0,15,-6.5,3.4,4.0,6.6,fu,p=2.2); tufts(v,F,.108,2); crystal(v,(1.6,18,-5),(.5,1,-.5),4,.9,4)
    reg(pre+'rear',v,u,(0,15.5*u,-2*u))
    v=V(); hf=F(lambda x,y,z:.36*np.clip((17.5-y)/4,0,1)-.10*np.clip((y-20)/3,0,1))
    v.ell(0,18.6,11,4.4,4.8,4.0,hf); v.ell(0,20,13,3.8,3.8,3.8,hf); tufts(v,F,.12,3,cond=lambda x,y,z:z<13)
    for z in range(15,23):
        t=(z-15)/7; w=2.8*(1-t)+1.6*t; hi=21.6*(1-t)+19.4*t; lo=17.8
        for x in range(-4,4):
            for y in range(16,24):
                if abs(x+.5)<=w and lo<=y+.5<=hi: v.set(x,y,z,hf(x,y,z))
    v.box(-1,1,18,20,22,24,c(0x15161c)); v.set(-1,20,21,c(0x20242f)); v.set(0,20,21,c(0x20242f))
    IV=c(0xf4efe2)
    for s in(1,-1):
        X=(lambda a:a) if s>0 else (lambda a:-1-a)
        eye(v,X(3),20,14,s,0x5fe8f0); v.set(X(2),20,16,D()); v.set(X(2),17,20,IV); v.set(X(2),16,20,IV); v.set(X(1),17,21,IV); v.set(X(2),17,17,IV)
        for k in range(6):
            w=2.6-k*.42
            for x in range(-3,3):
                if abs(x+.5-(.25*k))<=w: v.set(X(3)+(x if s>0 else -x),23+k,11,D() if k>3 or abs(x+.5)>w-1 else hf(0,22,9)); v.set(X(3)+(x if s>0 else -x),23+k,12,c(0x9a6f72) if abs(x+.5-(.25*k))<=w-1 and k<4 else D())
        for k in range(4): v.set(X(4),18-k,12-k//2,hf(3,14,9)); v.set(X(5),17-k,11,hf(3,14,9)) if k<3 else 0
    reg(pre+'head',v,u,(0,18*u,9*u))
    v=V(); v.box(-2,2,16,18,14,21,lambda x,y,z:hf(x,14,z),1); v.box(-1,1,17,18,15,20,c(0xa8474c))
    for x in(-2,1): v.set(x,18,19,IV); v.set(x,18,16,IV)
    reg(pre+'jaw',v,u,(0,17.6*u,13.5*u))
    def paw(v,s): v.box(-2,2,0,2,-2,3,lambda x,y,z:hf(x,13,z),1); v.set(-2,0,3,c(0x1a1c22)); v.set(0,0,3,c(0x1a1c22)); v.set(1,0,3,c(0x1a1c22)); v.box(-2,2,1,3,-2,1,lambda x,y,z:hf(x,14,z),1)
    leg(pre,'f',u,(2.2,12.5,5),6,6,1.9,1.4,2.3,1.5,fu,lambda x,y,z:hf(x,15.5,z),paw,0); leg(pre,'h',u,(2.0,13.5,-9),6,7,2.1,1.3,3.1,1.5,fu,lambda x,y,z:hf(x,15.5,z),paw,0)
    v=V(); L=14
    for y in range(L):
        r=1.0+1.5*math.sin(np.clip((y+1)/L,0,1)**.8*math.pi)
        for x in range(-4,4):
            for z in range(-4,4):
                if math.hypot(x+.5,z+.5)<=r+.2: v.set(x,-1-y,z,D() if y>L-4 else fu(x,17-(z>0)*4,z-y))
    bendp(pre+'tail',v,u,(0,16.4*u,-12.4*u),L)
# ---------------------------------------------------------------- 蝙蝠
def bat():
    u=.042; pre='t_'; F=Fur([0x221a28,0x34283a,0x4a3a4e,0x655166,0x87708a],5); fu=F(); D=shade([0x1e1722,0x2a2030]); MB=cloth_=ramp([0x3a1f36,0x55304c,0x734463,0x93607e])
    v=V(); v.ell(0,0,0,3.6,4.4,3.4,fu,p=2.2); v.ell(0,4,1.5,3.4,3.0,3.0,fu); tufts(v,F,.15,1)
    for s in(1,-1):
        X=(lambda a:a) if s>0 else (lambda a:-1-a); eye(v,X(2),4,4,s,0xc58bff); v.d.pop((X(2),4,5),None)
        for k in range(6):
            for w in range(0,3-k//2): v.set(X(2+w+k//3),7+k,1,D()); v.set(X(2+w+k//3),7+k,2,c(0x9a6a80) if w==1 else D())
        v.set(X(0),1,4,c(0xf5efe0)); v.set(X(0),2,4,c(0xf5efe0)); v.set(X(1),-5,0,D()); v.set(X(1),-6,1,D())
    v.box(-1,1,3,4,5,6,c(0x8a5a6a)); crystal(v,(0,0,3),(0,.3,1),2,1.1,1); crystal(v,(1.5,3,-2.5),(.3,.8,-1),4,1.,2); crystal(v,(-1.5,1,-3),(-.4,.6,-1),4,1.,3)
    reg(pre+'body',v,u,(0,0,0))
    for s,sn in((1,'L'),(-1,'R')):
        X=(lambda a:a) if s>0 else (lambda a:-1-a)
        v=V()
        for x in range(0,11):
            v.set(X(x),0,1,D()); v.set(X(x),0,0,D())
            for z in range(-1,-9+int(1.6*abs(math.sin(x*.62))),-1): v.set(X(x),0,z,MB(.35+.35*math.sin(x*.62)+.03*z+.2)) 
        PIV[pre+'w1'+sn]=[s*2.4*u,2*u,0]; mesh(pre+'w1'+sn,v,u,(0,0,0))
        v=V()
        for x in range(0,14):
            v.set(X(x),0,1-x//7,D()); 
            for z in range(-1,-9+x//2+int(1.8*abs(math.sin(x*.62))),-1): v.set(X(x),0,z,MB(.45+.35*math.sin(x*.62+1)+.03*z+.1)) 
        v.set(X(0),0,2,c(0xe8dcc4)); v.set(X(0),1,2,c(0xe8dcc4))
        PIV[pre+'w2'+sn]=[s*13*u,2*u,0]; mesh(pre+'w2'+sn,v,u,(0,0,0))
# ---------------------------------------------------------------- 晶背巨熊
def bear():
    u=.064; pre='e_'; F=Fur([0x171318,0x251d20,0x382a28,0x4e3a31,0x68503f,0x866a52],7); D=shade([0x171316,0x211a1d,0x120f12]); 
    B=lambda x,y,z:-.20*np.clip((y-24)/6,0,1)+.12*np.clip((14-y)/5,0,1); fu=F(B)
    v=V(); v.ell(0,21,5,9.6,10.0,11,fu,p=2.3); v.ell(0,26,3,7.6,7.6,8.4,fu); tufts(v,F,.126,1)
    for i,(p,d,L,r) in enumerate((((3,30,3),(.35,1,-.12),15,2.6),((-4,29.5,1),(-.5,1,-.3),13,2.3),((7,27,5),(1,.85,.05),10,2.0),((-7.5,26.5,6),(-1,.8,.15),9,1.9),((0,31,-3),(.05,1,-.55),12,2.1),((5,28.5,-4),(.6,1,-.6),8,1.6),((-5.5,28,-5),(-.7,1,-.55),8,1.6),((-1.5,31,8),(-.15,1,.35),8,1.6),((4.6,29,9),(.5,1,.45),6,1.3),((9,22,2),(1,.25,-.2),6,1.5),((-9,21,0),(-1,.3,-.2),6,1.4))): crystal(v,p,d,L,r,i)
    reg(pre+'chest',v,u,(0,22*u,4*u))
    v=V(); v.ell(0,19.6,-10,8.8,9.2,10.4,fu,p=2.3); tufts(v,F,.12,2)
    for i,(p,d,L,r) in enumerate((((2,27,-8),(.3,1,-.5),8,1.7),((-4,26.5,-11),(-.5,1,-.5),7,1.5),((5,25,-13),(.7,1,-.6),5,1.2))): crystal(v,p,d,L,r,20+i)
    v.ell(0,22,-20,2.2,2.2,2.2,fu)
    reg(pre+'rear',v,u,(0,21*u,-3*u))
    v=V(); hf=F(lambda x,y,z:-.10*np.clip((y-27)/3,0,1)+.16*np.clip((z-24)/4,0,1)); v.ell(0,23,15,7.0,7.4,6.0,hf); v.ell(0,24.5,20,6.4,6.0,5.6,hf); tufts(v,F,.132,3,cond=lambda x,y,z:z<21)
    for z in range(24,32):
        t=(z-24)/7; w=4.4*(1-t)+3.2*t; hi=27*(1-t)+24.4*t
        for x in range(-6,6):
            for y in range(19,29):
                if abs(x+.5)<=w and 20.6<=y+.5<=hi and not(abs(x+.5)>w-1 and y+.5>hi-1): v.set(x,y,z,hf(x,y-4,z))
    v.box(-2,2,22,25,31,33,c(0x15110f),1); IV=shade([0xf2ead2,0xdfd2b2])
    for s in(1,-1):
        X=(lambda a:a) if s>0 else (lambda a:-1-a)
        for q in range(3): v.set(X(3),20-q,30-q//2,IV); v.set(X(2),20-q,30-q//2,IV) if q<2 else 0
        v.set(X(3),20,27,IV); v.set(X(3),19,27,IV)
        for dx in(0,1):
            for dy in(0,1): v.set(X(3+dx),25+dy,25,c(0xffb24a if s>0 else 0x9ffcf4,1)); v.set(X(4+dx),25+dy,24,c(0xff6a2a if s>0 else 0x3fc4d2,1))
        v.set(X(3),27,25,D()); v.set(X(4),27,25,D()); v.set(X(5),27,24,D()); v.set(X(5),25,23,D()); v.set(X(2),25,25,D()); v.set(X(2),26,25,D())
        for k in range(4):
            for w in range(0,4-(k>2)*2): v.set(X(4+w),29+k,17,D()); v.set(X(4+w),29+k,18,c(0x6b4a44) if w in(1,2) and k<3 else D())
    crystal(v,(-4,27,22),(-.6,1,.4),7,1.5,31); crystal(v,(-5.6,25,20),(-1,.6,.2),5,1.2,32); crystal(v,(-2,29,19),(-.2,1,.1),6,1.3,33)
    reg(pre+'head',v,u,(0,24*u,12*u))
    v=V(); v.box(-4,4,17,20,20,30,lambda x,y,z:hf(x,y-2,z),1); v.box(-3,3,19,20,21,29,c(0x7a2f34)); 
    for s in(-1,1):
        X=(lambda a:a) if s>0 else (lambda a:-1-a)
        v.set(X(2),20,28,IV);v.set(X(2),21,28,IV);v.set(X(3),20,25,IV);v.set(X(3),20,23,IV)
    reg(pre+'jaw',v,u,(0,20*u,19*u))
    def paw(v,s):
        v.box(-4,4,0,4,-4,5,D,2); v.box(-3,3,3,5,-3,3,D,1)
        for x in(-4,-2,1,3):
            for k in range(3): v.set(x,1-(k>1),5+k,c(0xe9dfc6) if k<2 else c(0x8ff4ee,1))
    leg(pre,'f',u,(6.6,18,8),9,8,4.6,3.6,5.4,3.8,fu,D,paw,0); leg(pre,'h',u,(5.8,17.5,-14),8,8,4.8,3.5,6.0,3.8,fu,D,paw,0)
if __name__=='__main__':
    boar(); wolf(); bat(); bear(); save('beasts.json'); print({q:sum(len(a['i'])//3 for k,a in P.items() if k.startswith(q)) for q in('b_','w_','t_','e_')})
