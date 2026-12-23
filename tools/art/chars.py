# 人物造型：了白（h_）與麥琪（m_）。座標以腳底中心為原點，x 正向是角色左側，z 正向是正面
from voxlib import *
U=.045
PV=dict(hips=(0,11,0),torso=(0,13,0),head=(0,21.5,0),armUL=(6,19.6,0),armUR=(-6,19.6,0),armLL=(6.4,15.3,0),armLR=(-6.4,15.3,0),handL=(6.4,11,0),handR=(-6.4,11,0),
 legUL=(2.3,11,0),legUR=(-2.3,11,0),legLL=(2.3,6.4,0),legLR=(-2.3,6.4,0),footL=(2.3,2,0),footR=(-2.3,2,0))
def part(pre,name,v,pv=None,**k):
    p=pv or PV[name]; PIV[pre+name]=[q*U for q in p]; mesh(pre+name,v,U,PIV[pre+name],**k)
def bend(pre,name,v,pv,L,**k):      # 會隨骨鏈彎曲的布料、頭髮、尾巴：由掛點往下長 L 格
    PIV[pre+name]=[q*U for q in pv]; mesh(pre+name,v,U,(0,0,0),**k); BEND[pre+name]=L*U
SK=shade([0xf4cfae,0xf4cfae,0xeec4a1]); SKD=c(0xd9a383); LINE=c(0x33232e)
LEA=shade([0x6b4632,0x7a523b,0x5a3a2a]); LEAD=shade([0x3d2922,0x49322a,0x33211c]); GOLD=shade([0xd9ab4e,0xe9c56c,0xb98a38]); STEEL=shade([0x8b9ab4,0x9dabc3,0x7787a4]); STH=c(0xc9d3e2)
def face(pre,iris,eyebrow,glowR=False,blush=0xeeac98,lash=0x2f2230,girl=False):
    """回傳 (頭部體素, 眼睛開, 眼睛閉)。眼睛的格子從頭上挖掉，讓開閉兩種可以替換"""
    hd=V(); hd.box(-6,6,22,33,-5,5,SK,1); hd.box(-5,5,21,22,-4,4,SKD); hd.cut(lambda x,y,z:y==22 and z==4 and (x<-4 or x>3)); hd.cut(lambda x,y,z:y in(22,23) and (x in(-6,5)) and z>2)
    for x in(-6,5): hd.set(x,25,0,SKD)
    eo=V();ec=V()
    for s in(-1,1):
        X=(lambda k:-1-k) if s<0 else (lambda k:k)      # k 由內往外
        cells=[(k,y) for k in(1,2,3) for y in(24,25,26,27)]
        for k,y in cells:
            hd.d.pop((X(k),y,4),None); hd.set(X(k),y,3,SK)
        g=1 if (glowR and s<0) else 0; I=[c(h,g) for h in(iris if not g else (0xa81420,0xff2f2a,0xff9a5a))]; W=c(0xffffff,g)
        for k in(1,2,3): eo.set(X(k),27,4,c(lash))
        if girl: eo.set(X(4),27,4,c(lash)); hd.d.pop((X(4),27,4),None); ec.set(X(4),27,4,SK)
        eo.set(X(1),26,4,I[0]); eo.set(X(2),26,4,W); eo.set(X(3),26,4,c(0xf6ece8) if not girl else I[0])
        eo.set(X(1),25,4,I[1]); eo.set(X(2),25,4,I[1]); eo.set(X(3),25,4,c(0xf6ece8))
        eo.set(X(1),24,4,I[2]) if girl else eo.set(X(1),24,4,SK); eo.set(X(2),24,4,I[2] if girl else SK); eo.set(X(3),24,4,SK)
        if not girl: eo.set(X(1),25,4,I[1]); eo.set(X(2),25,4,I[2])
        for k,y in cells: ec.set(X(k),y,4,c(lash) if y==25 else (SKD if y==26 and k==2 else SK))
        hd.set(X(3),23,4,c(blush)); hd.set(X(4),23,4,c(blush)); hd.set(X(4),24,4,SK)
        for k in(1,2,3): hd.set(X(k),29,4,eyebrow)
    hd.set(-1,23,4,c(0xe3ad8f)); hd.set(0,23,4,c(0xe3ad8f)) if not girl else 0; hd.set(-1,22,4,c(0xb8645a)); hd.set(0,22,4,c(0xb8645a))
    return hd,eo,ec
def hairtone(cols,mid=.30,hi=.16):
    R=ramp([*cols])
    return lambda t,k,dx,dz: R(.50+.24*(k-.5)+.34*math.exp(-((t-mid)/hi)**2)-.13*(abs(dx)+abs(dz))*.55-.20*max(0,t-.72)/.28+rr.uniform(-.03,.03))
def cloth(cols,fx=1.15,amp=.20,seed=0):
    R=ramp(cols)
    return lambda x,y,z: R(.52+amp*math.sin(x*fx+z*.8+seed+y*.18)+rr.uniform(-.05,.05)-.0*y)
def ring(v,cy,rx,rz,h,th,col,z0=0):
    for a in np.linspace(0,2*math.pi,150):
        for r in np.arange(0,th,.5):
            for y in range(h):
                bul=1.0-.35*abs(y-(h-1)/2)/max(1,h/2)
                x=math.sin(a)*(rx+r*bul); z=math.cos(a)*(rz+r*bul)+z0; Y=cy+y+(.9*math.sin(a*3) if h>1 else 0)*.35
                v.set(round(x-.5),round(Y),round(z-.5),col(a,y,r))
# ============================================================ 了白
def ryohaku(pre='h_'):
    NAVY=[0x1c2547,0x263359,0x31416f,0x3e5287,0x5068a0]; HAO=cloth(NAVY); CR=[0x6e1426,0x8f1d31,0xb3283d,0xcf3a4c,0xe45c64]; CRIM=cloth(CR,.9,.26); PANT=cloth([0x23273a,0x2d3249,0x383f5a,0x454d6c],1.5,.22); WHITE=cloth([0xb9bfcd,0xd6dae3,0xeceef3,0xffffff],1.4,.2); TRIM=shade([0xc9d0e0,0xdde2ec])
    # 腿：袴、脛甲、足具
    for s,n in((1,'L'),(-1,'R')):
        X=(lambda a:a) if s>0 else (lambda a:-1-a)
        v=V(); 
        for y in range(6,13):
            w=5 if y>7 else 6; 
            for x in range(0,min(5,w)):
                for z in range(-3 if y<9 else -2,3 if y>7 else 4):
                    if (x in(0,4)) and z in(-3,3): continue
                    v.set(X(x),y,z,PANT)
        part(pre,'legU'+n,v)
        v=V(); 
        for y in range(2,7):
            for x in range(0,4):
                for z in range(-2,2):
                    if x in(0,3) and z in(-2,1) and y<5: continue
                    v.set(X(x),y,z,LEA if y>2 else LEAD)
        for y in range(2,7):
            for x in range(0,4): 
                if not(x in(0,3) and y in(2,6)): v.set(X(x),y,2,STH if x==1 else STEEL)
        for x in range(0,4): v.set(X(x),4,2,CRIM); v.set(X(x),4,-3 if x in(1,2) else -2,c(CR[2]))
        part(pre,'legL'+n,v)
        v=V(); v.box(min(X(0),X(3)),max(X(0),X(3))+1,0,3,-3,3,LEAD,1); v.box(min(X(0),X(3)),max(X(0),X(3))+1,0,2,2,5,LEAD,1)
        for x in range(0,4): v.set(X(x),0,4 if x in(1,2) else 3,c(0x231713)); v.set(X(x),2,1,c(CR[2]))
        part(pre,'foot'+n,v)
    # 腰：袴腰、鞘、腰包
    v=V(); v.box(-5,5,10,13,-3,3,PANT,1); v.box(-4,4,9,10,-2,2,PANT)
    v.box(-5,-2,10,13,-6,-3,LEA,1); v.box(-5,-2,12,13,-6,-3,LEAD); v.set(-4,11,-6,GOLD)           # 腰包
    for x in(-2,-1,0,1): v.set(x,9,3,CRIM); v.set(x,10,3,CRIM); v.set(x,11,3,CRIM)
    for k in range(4): v.set(1,8-k,3,CRIM if k<3 else TRIM); 
    for k in range(3): v.set(-1,8-k,3,CRIM if k<2 else TRIM)
    part(pre,'hips',v)
    v=V()                                                                                            # 刀鞘：沿 +z 做，由遊戲擺角度
    for z in range(0,30):
        b_=int(round((z)**2*.0042)); 
        for dx in(-1,0,1):
            for dy in(-1,0,1,2):
                if dx and dy in(-1,2): continue
                col=GOLD if z in(0,1,28,29) else ((c(CR[3]) if (z+dy)%2 else c(CR[2])) if 5<=z<=9 else shade([0x3a1a2c,0x46213a,0x31152a]))
                v.set(dx,b_+dy,z,col)
    v.set(2,1,6,c(CR[3])); v.set(2,0,6,c(CR[3])); v.set(2,-1,6,c(CR[3])); v.set(2,-2,7,c(CR[2])); v.set(2,-3,7,c(CR[3]))
    PIV[pre+'saya']=[0,0,0]; mesh(pre+'saya',v,.036,(0,0,0),(-.5,-.5,0))
    # 軀幹：羽織、內襯、腰帶、背上的弦月家紋
    v=V(); v.box(-4,4,13,16,-3,3,HAO,1); v.box(-5,5,15,21,-3,3,HAO,1); v.box(-4,4,21,22,-2,2,SKD)
    v.box(-5,5,13,15,-4,4,CRIM,2); v.box(-5,5,14,15,-4,4,c(CR[3]),2)
    for y in range(13,15): v.set(-5,y,0,CRIM); v.set(4,y,0,CRIM)
    for y in range(15,21):
        w=(y-14)*.62
        for x in range(-5,5):
            a=abs(x+.5)
            if a<w-.6: v.set(x,y,2,WHITE if a>.6 or y%2 else c(0xb9bfcd))
            elif a<w+.5: v.set(x,y,2,TRIM); 
    for y in range(15,21): 
        for x in(-5,4): v.d.pop((x,y,-4),None)
    part(pre,'torso',v)
    # 圍巾：頸上一圈加兩條長尾
    v=V(); R=ramp(CR); ring(v,19,5.4,4.2,4,1.9,lambda a,y,r:R(.45+.32*math.sin(a*5+y*1.7)+.12*(y-1.5)+rr.uniform(-.05,.05)))
    PIV[pre+'scarf']=[0,13*U,0]; mesh(pre+'scarf',v,U,PIV[pre+'scarf'])
    for nm,L,x0,w in(('scA',14,-1,4),('scB',11,-3,3)):
        v=V()
        for y in range(L):
            for x in range(w):
                if y>L-2 and x in(0,w-1): continue
                t=y/L; col=R(.55+.25*math.sin(x*2.1+y*.5)+rr.uniform(-.05,.05)-.1*t) if not (L-5<=y<L-3) else c(0xf0dcc0)
                v.set(x-w//2,-1-y,0,col)
        bend(pre,nm,v,(4.2 if nm=='scA' else 1.6,21.4,-5.6),L)
    # 羽織下襬：左右兩片，外層深藍、內裡暗紅
    for s,nm in((1,'skL'),(-1,'skR')):
        X=(lambda a:a) if s>0 else (lambda a:-1-a); v=V(); L=10
        for y in range(L):
            for x in range(0,6):
                e=(y==L-1); 
                if y>=L-1 and x in(0,5): continue
                v.set(X(x),-1-y,-1,(TRIM if e or y==L-2 and False else HAO)); v.set(X(x),-1-y,0,c(CR[1]) if not e else TRIM)
            if s<0 and (y,0) and 2<=y<=6:                                                            # 弦月紋
                for k in {2:(2,3),3:(1,2),4:(1,),5:(1,2),6:(2,3)}[y]: v.set(X(k),-1-y,-1,c(0xf4f6fa))
            for z in range(0,5): v.set(X(5),-1-y,z,HAO if y<L-1 else TRIM) if y<L-1-(z>2) else 0
        bend(pre,nm,v,(0,13.6,-3.4),L)
    # 手臂
    for s,n in((1,'L'),(-1,'R')):
        X=(lambda a:a) if s>0 else (lambda a:-1-a); B=lambda a,b:(min(X(a),X(b)),max(X(a),X(b))+1)
        v=V(); a,b=B(5,8); v.box(a,b,15,22,-2,2,HAO,1); v.box(a,b,14,16,-3,3,HAO,2)
        if s>0:                                                                                      # 左肩甲：三層甲片
            for i,(y0,o) in enumerate(((20,0),(18,1),(16,1))):
                a,b=B(5,9 if o else 8)
                for x in range(a,b):
                    for y in(y0,y0+1):
                        for z in range(-3-o+1,3+o-1):
                            edge=(x==b-1) or z in(-3-o+1,2+o-1) or i==0 and y==21
                            if edge: v.set(x,y,z,(c(CR[3]) if (x+z)%3==0 and y==y0 else (STH if y==y0+1 else STEEL)))
            a,b=B(5,8); v.box(a,b,22,23,-2,2,STEEL)
        part(pre,'armU'+n,v)
        v=V(); a,b=B(5,8); v.box(a,b,13,16,-3,2,HAO,1); v.box(a,b,13,14,-3,2,TRIM,1)
        a,b=(5,8) if s>0 else (-8,-5)
        if s>0: v.box(a,b,10,14,-2,2,STEEL,1); v.box(a,b,12,13,-2,2,CRIM,1); v.set(b,11,0,STH);v.set(b,13,0,STH);v.set(b,11,-1,STH);v.set(b,13,-1,STH)
        else: v.box(a,b,10,14,-2,2,lambda x,y,z:(c(0xe9e4d8) if (y*2+x+z)%4 else c(0xb9b2a4)),1); v.box(a,b,10,11,-2,2,LEA,1)
        part(pre,'armL'+n,v)
        v=V(); v.box(a,b,9,12,-2,2,LEAD if s>0 else SK,1); v.box(a,b,8,9,-1,2,SK); v.box(a,b,10,11,-2,2,LEAD,1); v.set(a if s>0 else b-1,9,2,SK)
        part(pre,'hand'+n,v)
    # 頭與髮：前、側、後各畫一張像素圖，數字是明暗（0 最暗）
    HC=[0x68728f,0x929db9,0xbbc4d6,0xdce1eb,0xf1f3f8,0xffffff]; T=[c(h) for h in HC]; tn=lambda ch:T[int(ch)]
    hd,eo,ec=face(pre,(0x7d1622,0xd22b33,0xf0685e),c(HC[1]),glowR=True)
    for s in(-1,1):                                                                                  # 壓低的眉，眼神銳利些
        X=(lambda k:-1-k) if s<0 else (lambda k:k); 
        for k in(1,2,3): hd.set(X(k),29,4,SK)
    FR=["...3344332....",".2344554343 2.".replace(' ',''),"23455543245431","24455442355442","23445431454432","13434421443431","133243213423.1".replace('.','3'),"1321332.231321","122...2....221","12....1....121","11.........121",".1..........1.",".1..........1."]
    SI=["..23333322..",".23444333 2..".replace(' ',''),"23455443332.","234555443332","234454434332","234443434432","133432433432","133321342342","1232..331332","122...231232",".22...13.231",".11....2.131","..1....1..21","..........1."]
    BK=["...2333322....",".234443333 2..".replace(' ',''),"2334554443332.","23455554543332","23455455544332","23445345445432","23344245345432","23244234244432","24234134234342","24134134134242","14133.34134142","13.23.24.24131","13.23.23.23.31",".2.13.13.13.2.",".2..2..2..2.2.",".1..1..2..1.1.",".......1......"]
    hv=V()
    for r,row in enumerate(FR):
        y=35-r; row=(row+'.'*14)[:14]
        for i,ch in enumerate(row):
            if ch=='.': continue
            x=i-7
            for z in range(2 if y>29 else 5,6): hv.set(x,y,z,tn(ch))
            if ch in '345' and 28<=y<=34 and 1<=i<=12: hv.set(x,y,6,tn(ch))
    for s in(-1,1):
        for r,row in enumerate(SI):
            y=34-r; row=(row+'.'*12)[:12]
            for i,ch in enumerate(row):
                if ch=='.': continue
                z=5-i; x=6 if s>0 else -7
                hv.set(x,y,z,tn(ch)); hv.add(x-s,y,z,tn(max('0',chr(ord(ch)-1))))
                if ch in '45' and y<33: hv.set(x+s,y,z,tn(ch))
                if y<24 and z<-3: hv.set(x+s,y,z,tn(ch))
    for r,row in enumerate(BK):
        y=35-r; row=(row+'.'*14)[:14]
        for i,ch in enumerate(row):
            if ch=='.': continue
            x=i-7; out=(1 if ch in '45' else 0)+(1 if y<25 and ch in '345' else 0)+(1 if y<22 else 0)
            for z in range(-7-out,-4 if y>23 else -5): hv.set(x,y,z,tn(ch))
    for y,w,dz in((34,6,6),(35,5,5),(36,4,3)):                                                       # 頭頂
        for x in range(-w,w):
            for z in range(-dz-1,dz-1):
                if (abs(x+.5)/w)**2.6+(abs(z+1.5)/dz)**2.6<=1: hv.add(x,y,z,T[int(np.clip(3.2+1.3*math.sin((x-1)*1.1+z*.35)+rr.uniform(-.3,.3),1,5))])
    ht=hairtone(HC,.25,.3)
    for p0,p1,p2,r0 in(((-2.6,34.6,-2),(-4.2,36.8,-4.4),(-6.4,35.8,-8),1.8),((2.2,34.8,-2),(3.4,37.2,-4.6),(5.6,36.6,-8.4),1.8),((0,35.4,-1),(-.8,37.4,-1),(-3.2,37.4,1),1.0),((-5.4,31.5,-5),(-7.8,31,-7.2),(-9.2,28.4,-9.4),1.6),((5.4,31.5,-5),(7.8,31,-7.2),(9.4,28.8,-9.2),1.6),((0,34,-5),(.4,34.8,-8.6),(1.2,32,-11),1.8)):
        hv.lock(p0,p1,p2,r0,.5,ht)
    for k,cc in hv.d.items():
        if k in eo.d: continue
        hd.d[k]=cc
    for q in list(hd.d):
        if q in eo.d: del hd.d[q]
    part(pre,'head',hd); PIV[pre+'eyeo']=PIV[pre+'head']; mesh(pre+'eyeo',eo,U,PIV[pre+'head'],ao=0,soft=0,edge=0); PIV[pre+'eyec']=PIV[pre+'head']; mesh(pre+'eyec',ec,U,PIV[pre+'head'],ao=0,soft=0,edge=0)
# ============================================================ 麥琪
def maggie(pre='m_'):
    CREAM=cloth([0xc9b59a,0xe2d2b8,0xf3e8d2,0xfff8ea],1.4,.2); VEST=cloth([0x4a2c20,0x5f3a29,0x774a33,0x8f5d40],1.3,.2); TEAL=[0x15403f,0x1d5450,0x286b63,0x378678,0x54a48f]; TE=cloth(TEAL); SHORT=cloth([0x2a2430,0x383040,0x463c50],1.3,.2); SOCK=cloth([0x2b2a3a,0x37364a,0x44435b],1.3,.15); BOOT=cloth([0x55331f,0x6d442a,0x865638,0xa06b46],1.3,.2)
    for s,n in((1,'L'),(-1,'R')):
        X=(lambda a:a) if s>0 else (lambda a:-1-a)
        v=V()
        for y in range(6,13):
            for x in range(0,4):
                for z in range(-2,2):
                    if x in(0,3) and z in(-2,1) and y<9: continue
                    v.set(X(x),y,z,SHORT if y>9 else (SK if y>7 else SOCK))
        for x in range(0,5): 
            for z in range(-3,3):
                if y and (x in(0,4) and z in(-3,2)): continue
                v.set(X(x),10,z,SHORT); v.set(X(x),11,z,SHORT)
        if s<0:
            for x in range(0,5):
                for z in range(-3,3):
                    if (x in(0,4)) != (z in(-3,2)): v.set(X(x),8,z,LEAD)
            v.box(-7,-4,6,10,-2,1,LEA,1); v.set(-7,8,-1,GOLD)
        part(pre,'legU'+n,v)
        v=V()
        for y in range(2,7):
            for x in range(0,4):
                for z in range(-2,2):
                    if x in(0,3) and z in(-2,1): continue
                    v.set(X(x),y,z,SOCK if y>5 else BOOT)
        for y in range(3,6): v.set(X(1),y,2,c(0xe8d9b8) if y%2 else BOOT); v.set(X(2),y,2,BOOT)
        for x in(0,3):
            for z in(-1,0): v.set(X(x)+(0),5,z,c(0xe2cfa6))
        part(pre,'legL'+n,v)
        v=V(); a,b=min(X(0),X(3)),max(X(0),X(3))+1; v.box(a,b,0,3,-3,2,BOOT,1); v.box(a,b,0,2,1,4,BOOT,1); v.box(a,b,0,1,-3,4,c(0x2c1c14),1); part(pre,'foot'+n,v)
    v=V(); v.box(-4,4,10,14,-3,3,SHORT,1); v.box(-5,5,12,13,-3,3,LEA,1); v.set(-1,12,3,GOLD);v.set(0,12,3,GOLD); v.box(2,5,10,13,-5,-3,LEA,1); v.box(2,5,12,13,-5,-3,LEAD)
    part(pre,'hips',v)
    v=V(); v.box(-4,4,13,17,-2,2,VEST,1); v.box(-4,4,16,21,-3,2,CREAM,1); v.box(-4,4,21,22,-2,2,SKD)
    v.box(-4,4,15,18,-3,3,VEST,1)
    for y in range(13,18): v.set(-1,y,2 if y<15 else 3,c(0xe8d9b8) if y%2 else VEST); v.set(0,y,2 if y<15 else 3,VEST if y%2 else c(0xe8d9b8))
    for y in range(18,21):
        for x in(-1,0): v.set(x,y,2,SK)
    v.set(-1,18,2,CREAM); 
    part(pre,'torso',v)
    v=V(); R=ramp(TEAL)                                                                               # 短斗篷的領圈
    ring(v,19,4.9,3.9,3,1.6,lambda a,y,r:R(.5+.28*math.sin(a*6+y)+rr.uniform(-.05,.05)))
    for x,y in((-1,19),(0,19),(-1,18),(0,18)): v.set(x,y,6,GOLD if y==19 else c(0x8a5fb0))
    PIV[pre+'scarf']=[0,13*U,0]; mesh(pre+'scarf',v,U,PIV[pre+'scarf'])
    v=V(); L=9
    for y in range(L):
        w=5+min(3,y//2)
        for x in range(-w,w):
            if y==L-1 and (x%4==0): continue
            v.set(x,-1-y,-1 if abs(x+.5)<w-1.5 else 0,TE if y<L-2 else (c(0xe3cf9a) if y==L-2 else TE))
    bend(pre,'cape',v,(0,20.6,-3.6),L)
    for s,n in((1,'L'),(-1,'R')):
        X=(lambda a:a) if s>0 else (lambda a:-1-a); a,b=min(X(5),X(7)),max(X(5),X(7))+1
        v=V(); v.box(a,b,15,21,-2,2,CREAM,1); v.box(a-(s<0),b+(s>0),17,21,-3,3,CREAM,2); part(pre,'armU'+n,v)
        v=V(); v.box(a,b,11,16,-2,1,SK,1); v.box(a,b,10,14,-2,2,LEA,1); v.box(a,b,13,14,-2,2,GOLD,1); part(pre,'armL'+n,v)
        v=V(); v.box(a,b,9,12,-2,1,LEAD,1); v.box(a,b,8,9,-1,1,SK); part(pre,'hand'+n,v)
    HC=[0x7d4d2b,0xa56d3b,0xc78f50,0xe2b36f,0xf3d296,0xfde9bd]; ht=hairtone(HC,.32,.18); hb=hairtone(HC,.35,.6); HB=ramp(HC)
    BLUE=(0x1c4a8c,0x2f86dc,0x8fd2ff); hd,eo,ec=face(pre,BLUE,c(HC[1]),blush=0xf2a296,girl=True)      # 正典：平時湛藍，戰鬥狀態轉紫
    hv=V(); hv.ell(0,28.6,-.9,7.0,6.4,6.4,lambda x,y,z:HB(.42+.2*math.sin(x*1.7+z)+.05*(y-28)),p=2.3); hv.cut(lambda x,y,z:(z>=2 and y<31) or (z>=-1 and y<24) or y<22)
    for i,x in enumerate((-6.2,-4.2,-2.1,0,2.1,4.2,6.2)): hv.lock((x*.5,34,-1),(x*1.12,32,-8.6),(x*1.1,22.5-(i%2),-6.6),2.3,1.3,hb)
    for _ in range(2):                                                                               # 髮束之間的小缺口補平，否則頭頂每一階都是一排鋸齒
        for (x,y,z),cc in list(hv.d.items()):
            if y<27 or z>1: continue
            for g in(2,3):
                if (x+g,y,z) in hv.d:
                    for q in range(1,g): hv.d.setdefault((x+q,y,z),cc if q*2<=g else hv.d[x+g,y,z])
    for s in(-1,1):
        hv.lock((s*2,34.5,1),(s*7.6,33.5,4),(s*6.9,20.3,3.4),1.8,.6,ht); hv.lock((s*4,34,-2),(s*8.8,31,-2.5),(s*7.8,20.5,-3.6),2.0,.9,ht)
    for x0,x1,x2,y2,r in((-.6,-3.4,-4.6,27.2,1.6),(-.4,-1.8,-2.4,28.4,1.4),(.8,2.6,3.4,28.2,1.5),(1,4.6,5.8,26.4,1.6),(-1,-5.4,-6.2,25.6,1.5)): hv.lock((x0,34.6,0),(x1,35,6.2),(x2,y2,5.9),r,.4,ht)
    for k in range(9): hv.set(7,30-k,3,HB(.75 if k%2 else .4)); hv.set(7,30-k,2,HB(.6 if k%2 else .3))      # 左側小辮子
    hv.set(7,21,3,c(0x54a48f)); hv.set(7,21,2,c(0x54a48f))
    hv.cut(lambda x,y,z:(z>=4 and y<=27 and x in(-4,-3,-2,1,2,3)))
    for k,cc in hv.d.items():
        if k in eo.d: continue
        hd.d[k]=cc
    for q in list(hd.d):
        if q in eo.d: del hd.d[q]
    part(pre,'head',hd); PIV[pre+'eyeo']=PIV[pre+'head']; mesh(pre+'eyeo',eo,U,PIV[pre+'head'],ao=0,soft=0,edge=0); PIV[pre+'eyec']=PIV[pre+'head']; mesh(pre+'eyec',ec,U,PIV[pre+'head'],ao=0,soft=0,edge=0)
    v=V(); L=15                                                                                      # 後腦長髮
    for y in range(L):
        w=6.4-max(0,y-8)*.42; 
        for x in range(-8,8):
            if abs(x+.5)>w: continue
            for z in range(-3,1):
                if abs(x+.5)>w-1 and z in(-3,): continue
                st=int((x+20)//2.5); 
                if y>L-4 and (st%2==0) and y>L-1-(st%3): continue
                v.set(x,-1-y,z,HB(.46+.22*math.sin(x*1.35+.25*math.sin(y*.6))+.22*math.exp(-((y-3)/2.2)**2)-.012*y+rr.uniform(-.04,.04)))
    bend(pre,'hairB',v,(0,25.5,-5.8),L)
    for s,n in((1,'L'),(-1,'R')):                                                                   # 貓耳
        v=V()
        for y in range(0,7):
            w=3.2-y*.46
            for x in range(-4,4):
                if abs(x+.5+s*-.0-(s*y*.18))>w: continue
                v.set(x,y,-1,HB(.42+.05*y if y<5 else .12)); v.set(x,y,0,(c(0xe9a79c) if abs(x+.5-(s*y*.18))<w-1.1 and y<5 else HB(.6 if y<5 else .15)))
        p=(s*4.6,33.2,-.5); PIV[pre+'ear'+n]=[q*U for q in p]; mesh(pre+'ear'+n,v,U,(0,0,0))
    v=V(); L=17                                                                                      # 尾巴
    for y in range(L):
        r=1.0 if y<2 else (1.55 if y<L-3 else 1.2 if y<L-1 else .7)
        for x in range(-2,2):
            for z in range(-2,2):
                if math.hypot(x+.5,z+.5)<=r+.25: v.set(x,-1-y,z,HB(.10 if y in(5,6,10,11) else (.92 if y>L-4 else .5+.1*math.sin(x+z))))
    bend(pre,'tail',v,(0,12.2,-3.2),L)
    TO={tuple(c(a)):c(b,g) for a,b,g in zip(BLUE,(0x4a1f86,0x9440ea,0xd9a2ff),(0,1,1))}                # 戰鬥狀態：紫瞳（CHR-10-3-5）。遊戲在拿起武器時換上
    eb=V(); eb.d={k:TO.get(tuple(cc),cc) for k,cc in eo.d.items()}
    PIV[pre+'eyeb']=PIV[pre+'head']; mesh(pre+'eyeb',eb,U,PIV[pre+'head'],ao=0,soft=0,edge=0)
# ============================================================ 村民：同一副骨架換髮型、衣服與配件
def villager(pre,shirt,over,legs,hair,style,iris,apron=None,skirt=False,wide=0,brow=None):
    """style：beard 絡腮鬍短髮、bun 挽髻、hat 草帽白鬍"""
    SH=cloth(shirt,1.4,.2); OV=cloth(over,1.3,.2); LG=cloth(legs,1.4,.2); BT=cloth([0x3d2a1e,0x513727,0x684832],1.3,.2); HB=ramp(hair); hb=hairtone(hair,.35,.5); AP=cloth(apron,1.2,.18) if apron else None
    for s,n in((1,'L'),(-1,'R')):
        X=(lambda a:a) if s>0 else (lambda a:-1-a); a0,b0=min(X(0),X(3)),max(X(0),X(3))+1
        v=V(); v.box(a0,b0,6,13,-2,2,LG,1)
        if skirt: v.box(min(X(0),X(4)),max(X(0),X(4))+1,5,12,-3,3,OV,1); v.box(min(X(0),X(4)),max(X(0),X(4))+1,5,6,-3,3,c(shirt[-1]))
        part(pre,'legU'+n,v)
        v=V(); v.box(a0,b0,2,7,-2,2,BT if not skirt else LG,1); part(pre,'legL'+n,v)
        v=V(); v.box(a0,b0,0,3,-3,2,BT,1); v.box(a0,b0,0,2,1,4,BT,1); v.box(a0,b0,0,1,-3,4,c(0x2c1c14),1); part(pre,'foot'+n,v)
    w=4+wide
    v=V(); v.box(-w,w,10,14,-3,3,OV if skirt else LG,1); v.box(-w-1,w+1,12,13,-3,3,LEA,1); v.set(-1,12,3,GOLD); v.set(0,12,3,GOLD)
    if AP: v.box(-3,3,8,13,3,4,AP)
    part(pre,'hips',v)
    v=V(); v.box(-w,w,13,21,-3,3,SH,1); v.box(-4,4,21,22,-2,2,SKD)
    for y in range(13,21):
        for x in range(-w,w):
            for z in(-3,2):
                if (abs(x+.5)>1.6+(y-13)*.12 or z<0) and not (abs(x+.5)>w-1): v.set(x,y,z,OV)
    if AP:
        v.box(-3,3,13,18,3,4,AP)
        for y in(18,19,20): v.set(-3,y,3,AP); v.set(2,y,3,AP)
    part(pre,'torso',v)
    v=V(); R=ramp(over); ring(v,20,4.3,3.4,2,1.2,lambda a,y,r:R(.6+.2*math.sin(a*6+y)+rr.uniform(-.05,.05))); PIV[pre+'scarf']=[0,13*U,0]; mesh(pre+'scarf',v,U,PIV[pre+'scarf'])
    for s,n in((1,'L'),(-1,'R')):
        X=(lambda a:a) if s>0 else (lambda a:-1-a); a,b=min(X(5),X(7)),max(X(5),X(7))+1
        v=V(); v.box(a,b,15,21,-2,2,SH,1); v.box(a-(s<0),b+(s>0),18,21,-3,3,SH,2); part(pre,'armU'+n,v)
        v=V(); v.box(a,b,11,16,-2,1,SK,1); v.box(a,b,13,16,-2,2,SH,1); part(pre,'armL'+n,v)
        v=V(); v.box(a,b,8,12,-1,1,SK); part(pre,'hand'+n,v)
    hd,eo,ec=face(pre,iris,c(brow or hair[1]),girl=skirt)
    hv=V(); hv.ell(0,28.8,-.9,6.9,6.0,6.2,lambda x,y,z:HB(.45+.2*math.sin(x*1.7+z)+.05*(y-28)),p=2.4); hv.cut(lambda x,y,z:(z>=2 and y<31) or (z>=-1 and y<25) or y<(23 if style!='bun' else 22))
    if style=='beard':
        for x,y2 in((-4,29.5),(-1.5,30.4),(1.5,30.0),(4,29.2)): hv.lock((x*.5,34,0),(x,34.8,5),(x*1.15,y2,5.6),1.5,.5,hb)
        for x in range(-6,6):
            for y in range(20,24):
                if (y==23 and abs(x+.5)<4) or (y==20 and abs(x+.5)>3): continue
                hv.set(x,y,4 if abs(x+.5)<5.5 else 3,HB(.35+.25*math.sin(x*1.3+y)+rr.uniform(-.05,.05)))
                if y<23 and abs(x+.5)<4: hv.set(x,y,5,HB(.5+.25*math.sin(x*1.9+y)))
        for x in(-3,-2,1,2): hv.set(x,24,5,HB(.55))
        for s in(-1,1):
            for y in range(23,29): hv.set(5 if s>0 else -6,y,3,HB(.4)); hv.set(6 if s>0 else -7,y,1,HB(.35))
    elif style=='bun':
        for s in(-1,1): hv.lock((s*.6,34.4,1),(s*5.6,34,5.6),(s*6.6,25,4.4),1.6,.8,hb); hv.lock((s*3,34,-2),(s*8,31,-2),(s*6.8,23,-3),1.9,1.0,hb)
        hv.ell(0,34.5,-5.4,3.0,2.8,2.8,lambda x,y,z:HB(.55+.25*math.sin((x+y)*1.5)),keep=False,p=2.2); 
        for x in range(-2,2): hv.set(x,33,-3,c(0xb4433c)); hv.set(x,34,-3,c(0xd0584c))
    else:
        ST=cloth([0xa8864a,0xc4a25e,0xdcbd78,0xecd598],2.2,.25)
        for x in range(-11,11):
            for z in range(-11,11):
                r=math.hypot(x+.5,z+.5)
                if r<10.4: hv.set(x,33 if r<8.6 else 32,z,ST)
                if r<6.2: hv.set(x,34,z,ST); hv.set(x,35,z,c(0x7c3a30) if r>4.9 else ST)
                if r<5.6: hv.set(x,36,z,ST)
                if r<4.6: hv.set(x,37,z,ST)
        for x in range(-4,4):
            for y in range(18,23):
                if abs(x+.5)<(y-17)*1.0+.6: hv.set(x,y,4,HB(.6+.25*math.sin(x*1.6+y))); 
        for x in(-3,-2,1,2): hv.set(x,23,5,HB(.75))
    for k,cc in hv.d.items():
        if k in eo.d: continue
        hd.d[k]=cc
    for q in list(hd.d):
        if q in eo.d: del hd.d[q]
    part(pre,'head',hd)
    for nm,q in(('eyeo',eo),('eyec',ec)): PIV[pre+nm]=PIV[pre+'head']; mesh(pre+nm,q,U,PIV[pre+'head'],ao=0,soft=0,edge=0)
def villagers():
    villager('k_',[0xb9ad94,0xd0c5ab,0xe4dac2],[0x2f4233,0x3d5542,0x4d6b52,0x628466],[0x3a332d,0x4a4139,0x5c5147],[0x3b2418,0x55341f,0x704629,0x8c5c38,0xa87448],'beard',(0x3c4a3a,0x5a6e52,0x8aa078),apron=[0x5a3d28,0x6f4c32,0x875f40],wide=1)
    villager('f_',[0xcfc3b4,0xe2d8ca,0xf2eadd],[0x6b2f34,0x843c40,0x9c4c4c,0xb5625c],[0x4a4038,0x5b5047],[0x2a1a18,0x3f2823,0x573930,0x704d3f,0x8a6350],'bun',(0x5a3a26,0x7d5434,0xa87a4e),apron=[0xd8cfbf,0xe9e1d2,0xf7f1e4],skirt=True)
    villager('o_',[0x8d8370,0xa0967f,0xb5aa92],[0x4a4d5c,0x5b5f70,0x6f7486],[0x4d4436,0x5e5443,0x706552],[0x9a9a9a,0xb4b4b2,0xcccbc6,0xe2e0da,0xf2f0ea],'hat',(0x3e5262,0x5c788c,0x8aa8ba),brow=0xc4c2bc)
if __name__=='__main__':
    ryohaku(); maggie(); villagers(); save('chars.json'); print({k:len(a['i'])//3 for k,a in P.items()}); print(sum(len(a['i'])//3 for k,a in P.items() if k[0]=='h'),sum(len(a['i'])//3 for k,a in P.items() if k[0]=='m'))
