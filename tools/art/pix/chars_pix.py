# 像素寫實畫風的人物：約三頭身。零件名稱和順序與 ../chars.py 相同，動作可以直接沿用。
# 用法：python3 chars_pix.py（輸出 chars_pix.json）。座標以腳底中心為原點，x 正向是角色左側，z 正向是正面
import sys,os; H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.dirname(H))
from voxlib import *
K=1.15; U=.046/K                          # K＝整隻放大多少；網格與關節都先除掉，姿勢數值才對得上原本的身體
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
if __name__=='__main__':
    ryohaku(); json.dump(dict(parts=P,piv=PIV,bend=BEND,k=dict(h_=K)),open(H+'/chars_pix.json','w')); print({k:len(a['i'])//3 for k,a in P.items()}, sum(len(a['i'])//3 for a in P.values()))
