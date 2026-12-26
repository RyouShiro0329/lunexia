# 人物造型：了白 h_、麥琪 m_、村民 k_ f_ o_，約三頭身。用法：python3 chars.py（輸出 chars.json）
# 零件的名稱和順序就是關節的編號（assets/models/pivots.json 的 rig），改了動作會接錯。座標以腳底中心為原點，x 正向是角色左側，z 正向是正面
from voxlib import *
K=1.15; U=.046/K                          # K＝整隻放大多少，和 src/anim/body.gd 的 K 相同；網格與關節都先除掉，姿勢數值才對得上原本的身體
PV=dict(hips=(0,13,0),torso=(0,15,0),head=(0,23.4,0),armUL=(5.3,21.4,0),armUR=(-5.3,21.4,0),armLL=(5.5,16.6,0),armLR=(-5.5,16.6,0),handL=(5.5,12.2,0),handR=(-5.5,12.2,0),
 legUL=(2.1,13,0),legUR=(-2.1,13,0),legLL=(2.3,7.6,0),legLR=(-2.3,7.6,0),footL=(2.4,2.2,0),footR=(-2.4,2.2,0))
def part(pre,name,v,pv=None,**k):
    p=pv or PV[name]; PIV[pre+name]=[q*U for q in p]; mesh(pre+name,v,U,PIV[pre+name],**{**dict(ao=.26,soft=.22,edge=.05),**k})
def bend(pre,name,v,pv,L,**k):
    PIV[pre+name]=[q*U for q in pv]; mesh(pre+name,v,U,(0,0,0),**k); BEND[pre+name]=L*U
def C(*hs): return [c(h) for h in hs]
def side(s): return (lambda a:a) if s>0 else (lambda a:-1-a)
def span(s,a,b): X=side(s); return min(X(a),X(b)),max(X(a),X(b))+1
# 布料：直向摺痕，愈下面愈暗，邊緣一格收成深色
def drape(cols,ph=0,f=1.7,dk=0.,y0=0,y1=1):
    cs=C(*cols); n=len(cs)
    return lambda x,y,z: cs[int(np.clip(n*(.56+.24*math.sin(x*f+z*1.3+ph)+.10*math.sin(y*.9+x)-dk*(1-(y-y0)/max(1,y1-y0))),0,n-1))]
def face(pre,iris,glowR,brow,skin,lash=0x2a1f2c,blush=None,girl=False):
    """回傳 (頭, 睜眼, 閉眼)。頭 10×9×9 格"""
    S=C(*skin); hd=V()
    hd.box(-5,5,24,33,-4,5,lambda x,y,z:S[1] if (abs(x+.5)>4 or y<25) else S[0],1); hd.box(-3,3,23,24,-2,3,S[2])
    hd.cut(lambda x,y,z:y==24 and z==4 and abs(x+.5)>3)
    eo=V(); ec=V()
    for s in(-1,1):
        X=side(s); g=1 if glowR and s<0 else 0; I=[c(h,g) for h in iris]; W=c(0xe9e6ea)
        for k in(1,2,3):
            for y in(26,27,28): hd.d.pop((X(k),y,4),None); hd.set(X(k),y,3,S[1])
        px={(1,28):c(lash),(2,28):c(lash),(3,28):c(lash),(1,27):I[0],(2,27):I[1],(3,27):W,(1,26):I[1],(2,26):I[2],(3,26):S[0]} if not girl else {(1,28):c(lash),(2,28):c(lash),(3,28):c(lash),(1,27):I[1],(2,27):I[0],(3,27):W,(1,26):I[2],(2,26):I[1],(3,26):W}
        for (k,y),q in px.items(): eo.set(X(k),y,4,q)
        for k in(1,2,3): ec.set(X(k),28,4,S[1]); ec.set(X(k),27,4,S[1]); ec.set(X(k),26,4,c(lash))
        if blush: hd.set(X(3),25,4,c(blush))
    hd.set(-1,24,4,S[2]); hd.set(0,24,4,S[2])
    return hd,eo,ec
def hairmap(hv,rows,top,put,T):
    for r,row in enumerate(rows):
        for i,ch in enumerate(row):
            if ch not in '. ': put(i,top-r,T[int(ch)],int(ch))
def finish(pre,hd,hv,eo,ec):
    for k,cc in hv.d.items():
        if k not in eo.d: hd.d[k]=cc
    for q in list(hd.d):
        if q in eo.d: del hd.d[q]
    part(pre,'head',hd)
    for nm,q in(('eyeo',eo),('eyec',ec)): PIV[pre+nm]=PIV[pre+'head']; mesh(pre+nm,q,U,PIV[pre+'head'],ao=0,soft=0,edge=0)
SKIN=(0xf0c9a8,0xdba888,0xb57f68); LEA=C(0x2e2320,0x453229,0x5d4434,0x745743); STL=C(0x39414f,0x566073,0x78849a,0xa4afc0); GLD=C(0x6b4a24,0xa07634,0xcfa651); INK=c(0x1b1622)
CR=(0x4a1220,0x74192b,0x9c2536,0xbf3a45); CRC=C(*CR)
def ring(v,cy,rx,rz,h,th,col):
    for a in np.linspace(0,2*math.pi,160):
        for r in np.arange(0,th,.5):
            for y in range(h):
                b=1-.4*abs(y-(h-1)/2)/max(1,h/2); v.set(round(math.sin(a)*(rx+r*b)-.5),cy+y,round(math.cos(a)*(rz+r*b)-.5),col(a,y,r))
# ============================================================ 了白
def ryohaku(pre='h_'):
    NAVY=(0x161b33,0x202a4c,0x2c3a65,0x3d4f80); HAO=drape(NAVY,0,1.9,.22,13,22); PANT=drape((0x17161f,0x21212e,0x2d2e3e,0x3b3d50),1,2.1,.25,6,13); TRIM=c(0x9aa3b8); TR2=c(0x6f7a94); WH=C(0x8f95a6,0xb9bdc8,0xd9dbe0)
    for s,n in((1,'L'),(-1,'R')):
        X=side(s); v=V(); a,b=span(s,0,3); v.box(a,b,8,14,-2,2,PANT)
        for y in range(7,11):
            for z in(-3,2):
                for x in range(1,3): v.set(X(x),y,z,PANT)
            if y<10: v.set(X(4),y,-1,PANT); v.set(X(4),y,0,PANT)
        part(pre,'legU'+n,v)
        v=V(); a,b=span(s,1,3); v.box(a,b,2,8,-2,2,lambda x,y,z:LEA[1] if (y+x)%4 else LEA[0])
        for y in range(3,8):
            for x in range(1,4): v.set(X(x),y,2,(STL[3] if x==2 else STL[2] if x==1 else STL[1]) if y!=3 else STL[0])
        for x in range(1,4): v.set(X(x),5,2,CRC[2]); v.set(X(x),5,-2,CRC[1])
        for z in(-1,0,1): v.set(X(3),5,z,CRC[1]); v.set(X(1),5,z,CRC[1])
        part(pre,'legL'+n,v)
        v=V(); a,b=span(s,1,3); v.box(a,b,0,3,-2,2,lambda x,y,z:LEA[1] if y else INK); v.box(a,b,0,2,2,4,lambda x,y,z:LEA[2] if y and x not in(a,b-1) else (LEA[1] if y else INK)); part(pre,'foot'+n,v)
    # 腰：褲腰、腰包、垂帶
    v=V(); v.box(-4,4,11,15,-2,2,PANT); v.box(-4,4,13,15,-3,3,lambda x,y,z:CRC[2 if y==14 else 1],2)
    v.box(-5,-2,11,14,-5,-2,lambda x,y,z:LEA[2] if y<13 else LEA[1],1); v.set(-4,12,-5,GLD[2]); v.set(-3,12,-5,GLD[1])
    for k in range(6): v.set(1,13-k,3,CRC[2] if k<5 else TRIM); v.set(2,13-k,3,CRC[1]) if k<4 else 0
    part(pre,'hips',v)
    # 軀幹：羽織、白內襯、腰帶、肩線
    v=V(); v.box(-4,4,15,23,-2,2,HAO); v.box(-3,3,22,24,-2,2,c(SKIN[2]))
    for y in range(16,23):
        for x in range(-4,4):
            a=abs(x+.5); w=(y-15)*.52
            if a<w: v.set(x,y,1,WH[2 if x<0 else 1])
            elif a<w+1: v.set(x,y,2,TRIM if y>17 else TR2)
            elif a<4.1 and y<22: v.set(x,y,2,HAO)
    for y in range(15,22):                                                                            # 背面加厚一格，中間一道縫線、上方弦月紋
        for x in range(-4,4): v.set(x,y,-3,C(*NAVY)[0] if x==-1 and y<18 else HAO(x,y,-3))
    for x,y in((-4,21),(-3,21),(-2,20),(-2,19),(-2,18),(-3,17),(-4,17)): v.set(x,y,-3,c(0xc7cedb))
    v.box(-4,4,15,17,-3,3,lambda x,y,z:CRC[2] if y==16 else CRC[1],2); part(pre,'torso',v)
    # 圍巾：繞頸一圈，兩條長尾
    R=lambda q:CRC[int(np.clip(q*4,0,3))]; v=V(); ring(v,21,3.6,2.9,3,1.8,lambda a,y,r:R(.44+.30*math.sin(a*4+y*1.9)+.14*(y-1)))
    PIV[pre+'scarf']=[0,15*U,0]; mesh(pre+'scarf',v,U,PIV[pre+'scarf'],ao=.26,soft=.2,edge=.05)
    for nm,L,w in(('scA',15,4),('scB',11,3)):
        v=V()
        for y in range(L):
            for x in range(w):
                if (y>L-2 and x in(0,w-1)) or (y==L-3 and x==w-1 and 0): continue
                v.set(x-w//2,-1-y,0,c(0xb9a888) if y==L-3 else (CRC[0] if x==w-1 else R(.62-.16*(y/L)+.2*math.sin(y*.8+x*1.5))))
        bend(pre,nm,v,(3.2 if nm=='scA' else 1.2,23,-4.2 if nm=='scA' else -4.9),L)
    # 羽織下襬：左右兩片
    for s,nm in((1,'skL'),(-1,'skR')):
        X=side(s); v=V(); L=9; hm=drape(NAVY,2,2.0,.2,-9,0)
        for y in range(L):
            for x in range(0,5):
                if y==L-1 and x==(4 if s>0 else 0): continue
                v.set(X(x),-1-y,-1,TRIM if y==L-2 else (C(*NAVY)[0] if y==L-1 else hm)); 
            for z in range(0,4):
                if y<L-1-(z>1)*2: v.set(X(4),-1-y,z,TR2 if y==L-2-(z>1)*2 else hm)
            for x in range(0,4): v.set(X(x),-1-y,0,CRC[0])
        bend(pre,nm,v,(0,15,-2.2),L)
    # 手臂：左肩甲片與手甲、右臂繃帶
    for s,n in((1,'L'),(-1,'R')):
        X=side(s); a,b=span(s,4,6); v=V(); v.box(a,b,16,23,-2,2,HAO,1)
        if s>0:
            for i,y0 in enumerate((21,19,17)):
                for x in range(4,8):
                    for z in range(-3,3):
                        if x==7 or z in(-3,2) or i==0:
                            if x==4 and i: continue
                            v.set(x,y0,z,CRC[2] if z in(-1,0) or x==5 else STL[0]); v.set(x,y0+1,z,STL[2] if z<2 else STL[1])
        else: v.box(a,b,16,18,-2,2,TR2)
        part(pre,'armU'+n,v)
        v=V()
        if s>0:
            v.box(a,b,11,17,-2,2,lambda x,y,z:STL[2] if y%3 else CRC[1],1)
            for y in(12,13,15): v.set(6,y,0,STL[3]); v.set(6,y,-1,STL[3])
        else: v.box(a,b,11,17,-2,2,lambda x,y,z:WH[0] if (y*2+x+z)%5==0 else (WH[1] if z<0 else WH[2]),1)
        v.box(a,b,16,18,-2,2,HAO if s>0 else TR2,1); part(pre,'armL'+n,v)
        v=V(); v.box(a,b,10,13,-2,2,LEA[1] if s>0 else c(SKIN[0]),1); v.box(a,b,10,11,-1,2,c(SKIN[1] if s<0 else SKIN[0])); v.box(a,b,12,13,-2,2,LEA[0] if s>0 else WH[0],1); part(pre,'hand'+n,v)
    # 頭髮：銀白，一格厚的殼加上幾撮翹起的髮束。數字是明暗
    T=C(0x434b66,0x626c88,0x848ea6,0xa3acbf,0xbcc3d1,0xd0d6e0); hd,eo,ec=face(pre,(0x5a0f1a,0xc22531,0xef6a5a),True,0x727c97,SKIN); hv=V()
    FR=["....3443....","..34455443..",".3445544443.","344554345543","234453434543","233442433432","1333.233.322","12........22","12.........2","11.........1",".1.........1",".1.........."]
    SD=["...........",".34455443..","3445544443.","34454344432","23443434432","23342433332","13332423322","1.232323221","...21222121","....1211121",".....1.11.1","........1.1"]
    BK=["...344443...","..34554443..",".3445554443.","344555544443","344545454443","234445444432","233443443432","233432433432","123332433322","122322323322","112232232221","1112212221.1",".11.21.11.1.",".1..1...1..."]
    hairmap(hv,FR,35,lambda i,y,cc,q:[hv.set(i-6,y,z,cc) for z in range(4 if y<33 else 1,6 if q>1 or y<33 else 5)],T)
    for s in(-1,1): hairmap(hv,SD,35,lambda i,y,cc,q:(hv.set(5 if s>0 else -6,y,5-i,cc),hv.set((5 if s>0 else -6)+s,y,5-i,cc) if q>=4 and y<34 else 0),T)
    hairmap(hv,BK,35,lambda i,y,cc,q:[hv.set(i-6,y,z,cc) for z in range(-6-(q>=4),-3)],T)
    for y,w,d0,d1 in((33,6,-5,5),(34,5,-6,5),(35,4,-5,4)):
        for x in range(-w,w):
            for z in range(d0,d1): hv.add(x,y,z,T[int(np.clip(3.4+1.2*math.sin(x*1.3+z*.5),2,5))])
    for p0,p1,p2,r0 in(((-2,34,-3),(-3,35,-5),(-4,34,-7),1.4),((2,34,-4),(3,34.6,-6),(4,33,-8),1.5),((-4,29,-4),(-6,28.6,-6),(-6.4,26,-7),1.4),((4,30,-5),(5.6,29,-6),(6.2,26.6,-7),1.4),((0,33,-5),(0,33,-7),(1,29,-8),1.6),((2,28,-6),(3,27,-7),(4,24,-7),1.4),((-3,28,-6),(-3,27,-7),(-4,24,-7),1.4)):
        hv.lock(p0,p1,p2,r0,.6,lambda t,k,dx,dz:T[int(np.clip(4.4-2.2*t-.6*(abs(dx)+abs(dz)),1,5))])
    for q in [q for q in hv.d if q[1]>35]: del hv.d[q]
    finish(pre,hd,hv,eo,ec)
# ============================================================ 麥琪
def maggie(pre='m_'):
    CREAM=drape((0xb8a58c,0xcfbea3,0xe0d2b8),0,1.8,.2,15,23); VEST=drape((0x4a2c20,0x5f3a29,0x774a33),0,1.6,.2,15,20); TL=(0x15403f,0x1d5450,0x286b63,0x378678); TE=drape(TL,1,1.9,.2,-9,0); SHORT=drape((0x2a2430,0x383040,0x463c50),1,1.8,.2,8,13); SOCK=C(0x2b2a3a,0x37364a); BT=C(0x4a2c1c,0x65402a,0x7e5337); LACE=c(0xd8c9a6)
    for s,n in((1,'L'),(-1,'R')):
        X=side(s); a,b=span(s,0,3); v=V(); v.box(a,b,8,14,-2,2,lambda x,y,z:SHORT(x,y,z) if y>9 else c(SKIN[0 if z>=0 else 1]))
        for z in(-3,2):
            for x in range(1,3): v.set(X(x),10,z,SHORT); v.set(X(x),11,z,SHORT)
        if s<0: v.box(-6,-4,8,12,-1,1,LEA[2]); v.set(-6,10,0,GLD[2])
        part(pre,'legU'+n,v)
        v=V(); a,b=span(s,1,3); v.box(a,b,2,8,-2,2,lambda x,y,z:SOCK[1 if z>=0 else 0] if y>6 else BT[1 if (x+y)%4 else 0])
        for x in range(1,4): v.set(X(x),6,2,LEA[3]); v.set(X(x),6,-2,LEA[2])
        for y in(3,5): v.set(X(2),y,2,LACE)
        part(pre,'legL'+n,v)
        v=V(); v.box(a,b,0,3,-2,2,lambda x,y,z:BT[1] if y else INK); v.box(a,b,0,2,2,4,lambda x,y,z:BT[2] if y and x not in(a,b-1) else (BT[1] if y else INK)); part(pre,'foot'+n,v)
    v=V(); v.box(-4,4,11,15,-2,2,SHORT); v.box(-4,4,13,15,-3,3,lambda x,y,z:LEA[3 if y==14 else 2],2); v.set(-1,14,3,GLD[2]); v.set(0,14,3,GLD[1]); v.box(2,5,11,14,-5,-2,lambda x,y,z:LEA[2 if y<13 else 1],1); part(pre,'hips',v)
    v=V(); v.box(-4,4,18,23,-2,2,CREAM); v.box(-4,4,15,20,-3,3,VEST,1); v.box(-3,3,22,24,-2,2,c(SKIN[2]))
    for y in range(20,23):
        for x in range(-4,4): v.set(x,y,2,c(SKIN[1]) if abs(x+.5)<y-19.4 else CREAM); v.set(x,y,-3,CREAM)
    for y in range(15,20): v.set(-1 if y%2 else 0,y,3,LACE)
    part(pre,'torso',v)
    R=lambda q:C(*TL)[int(np.clip(q*4,0,3))]; v=V(); ring(v,21,3.7,2.9,2,1.6,lambda a,y,r:R(.5+.26*math.sin(a*5+y*1.7)+.12*(y-1))); v.set(-1,21,5,GLD[2]); v.set(0,21,5,GLD[1])
    PIV[pre+'scarf']=[0,15*U,0]; mesh(pre+'scarf',v,U,PIV[pre+'scarf'],ao=.26,soft=.2,edge=.05)
    v=V(); L=8                                                                                       # 短斗篷
    for y in range(L):
        w=4+min(2,y//2)
        for x in range(-w,w):
            if y==L-1 and x%3==0: continue
            v.set(x,-1-y,0 if abs(x+.5)>w-1 else -1,GLD[1] if y==L-2 else TE)
    bend(pre,'cape',v,(0,23,-3.0),L)
    for s,n in((1,'L'),(-1,'R')):
        a,b=span(s,4,6); v=V(); v.box(a,b,17,23,-2,2,CREAM); v.box(a-(s<0),b+(s>0),18,22,-3,3,CREAM,2); part(pre,'armU'+n,v)
        v=V(); v.box(a,b,11,18,-2,2,lambda x,y,z:c(SKIN[0 if z>=0 else 1]) if y>14 else LEA[2 if y%3 else 1]); v.box(a,b,14,15,-2,2,GLD[1]); part(pre,'armL'+n,v)
        v=V(); v.box(a,b,10,13,-2,2,LEA[1],1); v.box(a,b,10,11,-1,2,c(SKIN[0])); part(pre,'hand'+n,v)
    T=C(0x6e4529,0x946238,0xb3814b,0xcb9f63,0xdcbb84,0xe9d1a2); BLUE=(0x1c4a8c,0x2f86dc,0x8fd2ff)
    hd,eo,ec=face(pre,BLUE,False,0x946238,SKIN,blush=0xe89a86,girl=True); hv=V()
    FR=["...344443...","..34455443..",".3445555443.","344555554443","344545445443","334434434433","33443.344.33","33...43...33","33........33","33........33","32........23","32........23","22........22",".2........2.",".1........1."]
    SD=["...........","..344433...",".34455443..","3445554443.","34455544443","34454454443","33443443443","33433433433","33433433433","3.233432433","3.223432333","3..22332323","2..12232222","2...2122122","1....1.2112",".......1.11"]
    BK=["...344443...","..34554443..",".3455554443.","344555454443","344545454443","334545344433","334434344433","333434334333","333433334333","323433334323","323323323323","322323323323","222322323222","212222322212",".1.212.12.1."]
    hairmap(hv,FR,35,lambda i,y,cc,q:[hv.set(i-6,y,z,cc) for z in range(4 if y<33 else 1,6 if y<33 else 5)],T)
    for s in(-1,1): hairmap(hv,SD,35,lambda i,y,cc,q:(hv.set(5 if s>0 else -6,y,5-i,cc),hv.set((5 if s>0 else -6)+s,y,5-i,cc) if q>=4 and y<33 else 0),T)
    hairmap(hv,BK,35,lambda i,y,cc,q:[hv.set(i-6,y,z,cc) for z in range(-6,-3)],T)
    for y,w,d0,d1 in((33,6,-5,5),(34,5,-6,5),(35,4,-5,4)):
        for x in range(-w,w):
            for z in range(d0,d1): hv.add(x,y,z,T[int(np.clip(3.4+1.2*math.sin(x*1.3+z*.5),2,5))])
    for y in range(20,26): hv.set(5,y,5,T[3 if y%2 else 1])                                          # 左側小辮子
    hv.set(5,20,5,c(0x378678)); finish(pre,hd,hv,eo,ec)
    v=V(); L=14                                                                                      # 後腦長髮
    for y in range(L):
        w=5.6-max(0,y-8)*.45
        for x in range(-6,6):
            if abs(x+.5)>w or (y>L-3 and (x//2)%2): continue
            for z in range(-2,1):
                if abs(x+.5)>w-1 and z==-2: continue
                v.set(x,-1-y,z,T[int(np.clip(2.8+1.3*math.sin(x*1.4)+.9*math.exp(-((y-3)/2.)**2)-.10*y,0,5))])
    bend(pre,'hairB',v,(0,27,-5.0),L)
    for s,n in((1,'L'),(-1,'R')):                                                                    # 貓耳
        v=V()
        for y in range(0,5):
            w=2.6-y*.5
            for x in range(-4,4):
                q=abs(x+.5-s*y*.15)
                if q<=w: v.set(x,y,-1,T[2 if y<4 else 1]); v.set(x,y,0,c(0xc98a80) if q<w-1 and y<3 else T[3 if y<4 else 1])
        PIV[pre+'ear'+n]=[s*3.8*U,34.2*U,-.5*U]; mesh(pre+'ear'+n,v,U,(0,0,0))
    v=V(); L=15                                                                                      # 尾巴
    for y in range(L):
        r=1.0 if y<2 or y>L-2 else 1.45
        for x in range(-2,2):
            for z in range(-2,2):
                if math.hypot(x+.5,z+.5)<=r+.25: v.set(x,-1-y,z,T[1 if y in(5,6,10) else 5 if y>L-4 else 3 if (x+z)%2 else 2])
    bend(pre,'tail',v,(0,13.2,-2.4),L)
    TO={c(a):c(b,g) for a,b,g in zip(BLUE,(0x4a1f86,0x9440ea,0xd9a2ff),(0,1,1))}                      # 戰鬥狀態：紫瞳，遊戲在拿起武器時換上
    eb=V(); eb.d={k:TO.get(tuple(cc),cc) for k,cc in eo.d.items()}; PIV[pre+'eyeb']=PIV[pre+'head']; mesh(pre+'eyeb',eb,U,PIV[pre+'head'],ao=0,soft=0,edge=0)
# 短髮與挽髻的前、側、後：字元是髮色的深淺，由上往下一列一列
FR0=["...234432...","..23444332..",".2344443332.","233443443322","22.3433.3422","2..........2"]
SD=["...........","..233322...",".23344332..","2334443332.","23344433332","22334333322","2.223333222","...22332222","...12232212","....1222111",".....1.1.1."]
BK=["...233332...","..23443332..",".2344443332.","233444443332","233434433332","223343343322","222333332322","122323323221","112222222211",".1112122111.","..11.1.11..."]
FRB=["...233332...","..23443332..",".2344443332.","234443344432","2343....3432","233......332","22........22","22........22",".2........2.",".1........1."]
# ============================================================ 村民：同一副骨架換髮型、衣服與配件
def villager(pre,shirt,over,legs,hair,style,iris,apron=None,skirt=False,wide=0):
    """style：beard 絡腮鬍短髮、bun 挽髻、hat 草帽白鬍"""
    SH=drape(shirt,0,1.8,.2,15,23); OV=drape(over,0,1.7,.2,8,23); LG=drape(legs,1,1.9,.2,6,13); BT=C(0x3d2a1e,0x513727,0x684832); AP=drape(apron,2,1.5,.2,6,20) if apron else None; T=C(*hair)
    for s,n in((1,'L'),(-1,'R')):
        X=side(s); a,b=span(s,0,3); v=V(); v.box(a,b,7,14,-2,2,LG)
        if skirt: a,b=span(s,0,4); v.box(a,b,6,14,-3,3,lambda x,y,z:c(shirt[1]) if y==6 else OV(x,y,z))
        part(pre,'legU'+n,v)
        v=V(); a,b=span(s,1,3); v.box(a,b,2,8,-2,2,LG if skirt else lambda x,y,z:BT[2 if y==7 else 1 if (x+y)%4 else 0]); part(pre,'legL'+n,v)
        v=V(); v.box(a,b,0,3,-2,2,lambda x,y,z:BT[1] if y else INK); v.box(a,b,0,2,2,4,lambda x,y,z:BT[2] if y and x not in(a,b-1) else (BT[1] if y else INK)); part(pre,'foot'+n,v)
    w=4+wide
    v=V(); v.box(-w,w,11,15,-2-(wide>0),2+(wide>0),OV if skirt else LG); v.box(-w,w,13,15,-3,3,lambda x,y,z:LEA[2 if y==14 else 1],1); v.set(-1,14,3,GLD[2]); v.set(0,14,3,GLD[1])
    if AP: v.box(-3,3,7,13,3,4,AP)
    part(pre,'hips',v)
    v=V(); v.box(-w,w,15,23,-2-(wide>0),2+(wide>0),SH); v.box(-3,3,22,24,-2,2,c(SKIN[2])); f=2+(wide>0)
    for y in range(15,23):
        for x in range(-w,w):
            v.set(x,y,-3,OV)
            if abs(x+.5)>1.4+(y-15)*.12: v.set(x,y,f,OV)
    if AP:
        v.box(-3,3,14,19,f+(wide==0),f+1+(wide==0),AP)
        for y in range(19,23): v.set(-3,y,f,AP); v.set(2,y,f,AP)
    part(pre,'torso',v)
    v=V(); ring(v,22,3.4,2.8,2,1.0,lambda a,y,r:C(*over)[int(np.clip(2+1.2*math.sin(a*5+y),0,3))]); PIV[pre+'scarf']=[0,15*U,0]; mesh(pre+'scarf',v,U,PIV[pre+'scarf'],ao=.26,soft=.2,edge=.05)
    for s,n in((1,'L'),(-1,'R')):
        a,b=span(s,4+(wide>0),6+(wide>0)); v=V(); v.box(a,b,17,23,-2,2,SH); v.box(a,b,19,23,-3,3,SH,1) if skirt or wide else 0; part(pre,'armU'+n,v)
        v=V(); v.box(a,b,11,18,-2,2,lambda x,y,z:SH(x,y,z) if y>14 else (c(shirt[-1]) if y==14 else c(SKIN[0 if z>=0 else 1]))); part(pre,'armL'+n,v)
        v=V(); v.box(a,b,10,13,-2,2,c(SKIN[1]),1); part(pre,'hand'+n,v)
    hd,eo,ec=face(pre,iris,False,hair[1],SKIN,girl=skirt); hv=V()
    FR=FRB if style=='bun' else FR0
    if style!='hat': hairmap(hv,FR,35,lambda i,y,cc,q:[hv.set(i-6,y,z,cc) for z in range(4 if y<33 else 1,6 if y<33 else 5)],T)
    for s in(-1,1): hairmap(hv,SD,35,lambda i,y,cc,q:hv.set(5 if s>0 else -6,y,5-i,cc),T)
    hairmap(hv,BK,35,lambda i,y,cc,q:[hv.set(i-6,y,z,cc) for z in range(-6,-3)],T)
    for y,ww,d0,d1 in((33,6,-5,5),(34,5,-6,5),(35,4,-5,4)):
        for x in range(-ww,ww):
            for z in range(d0,d1): hv.add(x,y,z,T[int(np.clip(2.6+1.1*math.sin(x*1.3+z*.5),1,4))])
    if style=='beard':
        for x in range(-5,5):
            for y in range(22,26):
                if (y==25 and abs(x+.5)<4) or (y==22 and abs(x+.5)>3): continue
                hv.set(x,y,5 if abs(x+.5)<4 else 4,T[int(np.clip(2+1.2*math.sin(x*1.5+y*1.1),1,3))])
        for x in(-3,-2,1,2): hv.set(x,25,5,T[3])
    elif style=='bun':
        hv.ell(0,32.5,-8,2.8,2.8,2.6,lambda x,y,z:T[int(np.clip(2.6+1.3*math.sin((x+y)*1.5),1,4))],keep=False,p=2.4)
        for x in range(-3,3):
            for y in range(30,36): hv.set(x,y,-7,c(0xa03a34)) if 2.<math.hypot(x+.5,y+.5-32.5)<3.2 else 0
    else:
        hv.cut(lambda x,y,z:y>31)
        ST=C(0x92733f,0xad8d50,0xc4a464,0xd4b87a)
        for x in range(-9,9):
            for z in range(-9,9):
                r=math.hypot(x+.5,z+.5); q=ST[int(np.clip(1.8+1.3*math.sin(x*1.9)*math.cos(z*1.9),0,3))]
                if r<8.8: hv.set(x,33 if r<7.4 else 32,z,q)
                if r<6.2: hv.set(x,34,z,c(0x6e3229) if r>5.0 else q)
                if r<5.8: hv.set(x,35,z,q)
                if r<4.8: hv.set(x,36,z,q)
        for x in range(-4,4):
            for y in range(20,26):
                if abs(x+.5)<(y-19)*.8 and not(y==25 and abs(x+.5)<1): hv.set(x,y,5,T[int(np.clip(3+1.2*math.sin(x*1.6+y),1,4))])
    fin=finish
    if style=='hat':
        for k,cc in hv.d.items():
            if k not in eo.d: hd.d[k]=cc
        hv=V()
    fin(pre,hd,hv,eo,ec)
def villagers():
    villager('k_',(0x9b907a,0xb5aa92,0xcbc0a8),(0x28382c,0x354a3a,0x445e4a,0x567259),(0x3a332d,0x4a4139,0x5c5147),(0x3b2418,0x55341f,0x704629,0x8c5c38,0xa07044),'beard',(0x3c4a3a,0x5a6e52,0x8aa078),apron=(0x4e3422,0x62432c,0x785238),wide=1)
    villager('f_',(0xb4a898,0xcabfae,0xdcd2c2),(0x5c282d,0x733438,0x8a4242,0xa0544f),(0x4a4038,0x5b5047),(0x2a1a18,0x3f2823,0x573930,0x704d3f,0x8a6350),'bun',(0x5a3a26,0x7d5434,0xa87a4e),apron=(0xb9b0a0,0xcfc6b5,0xe0d8c8),skirt=True)
    villager('o_',(0x7a7160,0x90866f,0xa59a83),(0x3e4150,0x4e5264,0x606578,0x73788a),(0x4d4436,0x5e5443,0x706552),(0x82827f,0x9d9d9a,0xb5b4ae,0xcac8c0,0xd9d6cd),'hat',(0x3e5262,0x5c788c,0x8aa8ba))
def saya(pre='h_'):                                                  # 刀鞘：沿 +z 做，由遊戲擺角度
    v=V(); red=[c(0xcf3a4c),c(0xb3283d)]; gold=shade([0xd9ab4e,0xe9c56c,0xb98a38]); lacq=shade([0x3a1a2c,0x46213a,0x31152a])
    for z in range(30):
        b_=int(round(z**2*.0042))
        for dx in(-1,0,1):
            for dy in(-1,0,1,2):
                if dx and dy in(-1,2): continue
                v.set(dx,b_+dy,z,gold() if z in(0,1,28,29) else red[1-(z+dy)%2] if 5<=z<=9 else lacq())
    for y,z,k in((1,6,0),(0,6,0),(-1,6,0),(-2,7,1),(-3,7,0)): v.set(2,y,z,red[k])
    PIV[pre+'saya']=[0,0,0]; mesh(pre+'saya',v,.036,(0,0,0),(-.5,-.5,0))
if __name__=='__main__':
    ryohaku(); maggie(); villagers(); saya(); save('chars.json'); print({q:sum(len(a['i'])//3 for k,a in P.items() if k.startswith(q)) for q in('h_','m_','k_','f_','o_')})
