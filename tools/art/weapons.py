# 武器與投射物。握把在原點，尖端朝 +z
from voxlib import *
from voxlib import _quads,_pack
W=.036
ST=shade([0xc8d0d8,0xb4bec9,0xdde3e8]); SD=shade([0x7b8794,0x6c7783,0x8c98a4]); LE=shade([0x3b2a24,0x4a342b]); WD=shade([0x8a6442,0x755236,0x9c7650]); BR=shade([0xc39a48,0xa8823a])
def blade(v,z0,z1,w,edge=c(0xf4f7f9),t=(0,1)):
    for z in range(z0,z1):
        ww=w if z<z1-w-1 else max(0,z1-1-z)
        for x in range(-ww,ww+1):
            v.box(x,x+1,t[0],t[1],z,z+1,edge if abs(x)==ww else (SD if x==0 else ST))
def thread(name,size,ctr,off,col):      # 弦這種比一格體素還細的東西：把一格壓扁拉長，併進既有零件或自成一個
    pos,nor,cc,sm,idx=_quads({(0,0,0):col},0,0,0); q=_pack(((pos-.5)*np.array(size)+np.array(ctr),nor,cc,sm,idx),W,(0,0,0),off)
    if name not in P: P[name]=q; q['lo']=q.copy(); return
    p=P[name]; n=len(p['v'])//3; p['i']=p['i']+[i+n for i in q['i']]
    for k in 'vncs': p[k]=p[k]+q[k]
def straight(name,g0,g1,gw,z1,w,gc,t=(0,1)):
    v=V(); v.box(0,1,0,1,g0,g1,LE); v.box(-1,2,-1,2,g0-2,g0,gc,1); v.box(-gw,gw+1,0,1,g1,g1+2,gc); blade(v,g1+2,z1,w,t=t); mesh(name,v,W,(0,0,0),(-.5,-.5,0))
straight('sword',-3,3,3,29,1,BR); straight('greatsword',-6,6,5,42,2,SD); straight('dagger',-2,2,2,12,1,SD)
v=V()                         # 打刀：微彎的單刃
for z in range(-6,4): v.box(0,1,0,1,z,z+1,c(0xd8d2c4) if z%3==0 else c(0x7c2230))
v.box(-1,2,-1,2,4,5,BR)
for z in range(5,31):
    b=int(round((z-5)**2*.0042))
    if z>28: v.set(0,b+1,z,c(0xf4f7f9)); continue
    v.set(0,b+1,z,c(0x8793a0)); v.set(0,b,z,c(0xcfd6dd)); v.set(0,b-1,z,c(0xf7fafc))
mesh('dao',v,W,(0,0,0),(-.5,-.5,0))
v=V()                         # 圓盾，面朝 +x
for y in range(-9,9):
    for z in range(-9,9):
        r=math.hypot(y+.5,z+.5)
        if r<9: v.set(1,y,z,SD(0,0,0) if r>7.6 else (c(0x5a3d2a) if z%4==0 else WD(0,0,0)))
        if r<3.2: v.set(2,y,z,ST(0,0,0))
        if r<1.6: v.set(3,y,z,ST(0,0,0))
mesh('shield',v,.031)
v=V()
for z in range(-17,18):
    y=int(round(6*(abs(z)/17)**2)); v.set(0,y,z,WD(0,0,0)); v.set(0,y-1,z,WD(0,0,0) if abs(z)<14 else LE(0,0,0))
v.box(-1,1,-1,1,-2,3,LE); mesh('bow',v,W,(0,0,0),(-.5,-.5,-.5)); thread('bowstr',(.34,.34,1/W),(0,0,.5/W),(0,0,0),c(0xcfc4a4))      # 弦長 1 公尺，遊戲裡依拉弓程度縮放
v=V(); v.box(-1,1,-1,1,-9,12,WD); v.box(-1,1,-3,-1,-9,-5,WD); v.box(-1,1,-3,-1,-1,1,BR)
for x in range(-9,10): v.box(x,x+1,0,1,12-int(abs(x)**2*.05),14-int(abs(x)**2*.05),SD)
mesh('crossbow',v,W,(0,0,0),(0,-.5,0)); thread('crossbow',(19,.4,.4),(.5,.8,8),(0,-.5,0),c(0xcfc4a4))
v=V(); v.box(-1,1,-1,1,-9,18,WD); v.box(-1,1,-4,-1,-10,-4,WD); v.box(-1,1,1,2,0,31,SD); v.box(-1,1,-1,1,2,6,BR); v.box(-1,1,2,3,6,9,c(0x6fe6ff,1)); v.box(-1,1,-1,2,14,15,BR); mesh('musket',v,W,(0,0,0),(0,-.5,0))
v=V(); v.box(0,1,0,1,-10,8,WD); v.box(-1,2,0,1,-10,-7,c(0xe9e6de)); v.box(0,1,-1,2,-10,-7,c(0xa3283a)); v.box(0,1,0,1,8,11,ST); mesh('arrow',v,W,(0,0,0),(-.5,-.5,0))
v=V(); v.box(0,1,0,1,-5,4,WD); v.box(-1,2,0,1,-5,-3,c(0x8d2033)); v.box(0,1,0,1,4,6,ST); mesh('bolt',v,W,(0,0,0),(-.5,-.5,0))
v=V()                         # 長槍：握點在後手，前手沿著槍桿滑動
v.box(0,1,0,1,-14,50,WD); v.box(-1,2,-1,2,-15,-13,SD); v.box(-1,2,-1,2,46,48,c(0xa3283a)); v.box(-1,2,-1,2,48,51,SD,1)
for i,ww in enumerate([1,2,2,2,2,1,1,1,1,0,0]):
    for x in range(-ww,ww+1): v.set(x,0,51+i,c(0xf4f7f9) if abs(x)==ww else (SD if x==0 else ST))
mesh('spear',v,W,(0,0,0),(-.5,-.5,0))
v=V()                         # 拳套：掛在手腕上，-y 朝指節
v.box(-3,3,1,5,-3,3,LE,1); v.box(-3,3,4,6,-3,3,c(0x8d2033),1); v.box(-2,2,-3,1,-2,3,LE); v.box(-3,3,-2,2,1,4,SD,1)
v.box(-3,-2,-3,0,-2,3,SD); v.box(2,3,-3,0,-2,3,SD); v.box(-3,3,-5,-3,-2,3,ST,1)
for x in (-2,0,2): v.box(x-1 if x>0 else x,(x if x>0 else x+1),-6,-5,-1,2,c(0xf4f7f9))
v.box(-1,1,-1,1,4,5,BR); mesh('fist',v,.031)
v=V()                         # 法杖：握在中段，頂端的爪子抓著一塊透明魔石
for z in range(-20,24): v.set(0,0,z,WD(0,0,0)); (v.set(1,0,z,WD(0,0,0)) if z%9 in(3,4) else None)
v.box(-1,2,-1,2,-22,-19,SD,1); v.box(0,1,0,1,-4,4,LE); v.box(-1,2,-1,2,21,24,BR,1)
for a in range(4):
    dx,dy=[(1,0),(-1,0),(0,1),(0,-1)][a]
    for z,r in ((24,2),(25,3),(26,3),(27,3),(28,2)): v.box(dx*r,dx*r+1,dy*r,dy*r+1,z,z+1,BR)
for z in range(24,32):
    r=[1,1.6,2,2,1.6,1.2,.8,.4][z-24]
    for x in range(-2,3):
        for y in range(-2,3):
            if abs(x)+abs(y)<=r+.3: v.set(x,y,z,c(0xbfe6ff if abs(x)+abs(y)<1 else 0x7fc0f0,1))
mesh('staff',v,W,(0,0,0),(-.5,-.5,0))
v=V()                         # 魔導具：黃銅刻度環套著鋼環，中間架著一塊主魔石。中心在原點，正面朝 +z
def hoop(r0,r1,ax,col,skip=lambda a:False):      # 一圈體素，ax 是圓環的軸
    R=int(r1)+1
    for a in range(-R,R+1):
        for b in range(-R,R+1):
            q=math.hypot(a,b); an=math.degrees(math.atan2(b,a))%360
            if r0<=q<=r1 and not skip(an): v.set(*[(a,b,0),(0,a,b),(a,0,b)][ax],col(a,b))
hoop(6.4,7.5,0,lambda a,b:c(0xf0dca0) if round(math.degrees(math.atan2(b,a)))%45 in(0,1,44) else BR(0,0,0))
hoop(4.6,5.5,1,lambda a,b:SD(0,0,0),lambda an:75<an<105)
hoop(4.6,5.5,2,lambda a,b:ST(0,0,0),lambda an:255<an<285)
for s in (-1,1): v.box(-1,2,s*8 if s>0 else -9,s*8+2 if s>0 else -7,-1,2,BR,1); v.box(s*8 if s>0 else -8,s*8+1 if s>0 else -7,0,1,0,1,SD)
v.box(0,1,-12,-9,0,1,SD); v.set(0,-13,0,c(0x8d2033)); v.set(0,-14,0,c(0x8d2033))
for x in range(-3,4):
    for y in range(-4,5):
        for z in range(-3,4):
            k=abs(x)+abs(z)+abs(y)*.72
            if k<=3.1: v.set(x,y,z,c(0xe6d9ff if k<1.2 else (0xb89cf0 if y>0 else 0x8f74d8),1))
mesh('relic',v,.029,(0,0,0),(-.5,-.5,-.5))
for name,a,b in (('gemon',0xf2ecff,0xb59af2),('gemoff',0x55506a,0x3a3648)):      # 繞著轉的小魔石：亮的有存量，暗的還沒充好
    v=V()
    for x in range(-1,2):
        for y in range(-3,4):
            for z in range(-1,2):
                k=abs(x)+abs(z)+abs(y)*.55
                if k<=1.75: v.set(x,y,z,c(a if k<.8 or y>1 else b,1 if name=='gemon' else 0))
    mesh(name,v,.027,(0,0,0),(-.5,-.5,-.5))
RK=shade([0x8a7a66,0x786a58,0x9a8a74,0x6a5d4e]); RT=shade([0xb9a88c,0xcabb9f]); RD=shade([0x5a4c3e,0x4e4236])
def spike(v,x0,z0,h,r,lean):  # 一根歪歪的石筍
    for y in range(-4,h):
        k=max(0.,1-max(0,y)/h); q=r*k**.7; cx=x0+lean[0]*y/h; cz=z0+lean[1]*y/h; R=math.ceil(q)
        for x in range(-R,R+1):
            for z in range(-R,R+1):
                if abs(x)+abs(z)*.8<=q+.35 and (rr.random()>.10 or q<1.2): v.set(round(cx+x),y,round(cz+z),RT if y>h*.72 or rr.random()<.06 else (RD if y<2 else RK))
v=V(); spike(v,0,0,18,2.9,(1.5,-1)); spike(v,-3,1,9,1.9,(-2,1)); spike(v,2,-2,7,1.7,(2,-2)); mesh('spike',v,.075)
v=V(); v.ell(0,0,0,4.7,3.9,4.3,RK,p=2.6); v.cut(lambda x,y,z:rr.random()<.07 and max(abs(x),abs(y),abs(z))>2); v.paint(lambda x,y,z:y>1,RT); mesh('rock',v,.075)
v=V()                         # 土牆的一塊，寬一公尺
for x in range(-7,7):
    top=int(19+1.8*math.sin(x*.9)+rr.integers(-1,2)); w=2 if abs(x)<6 else 1
    v.box(x,x+1,-3,top,-w,w,lambda x,y,z:RT(0,0,0) if y>=top-1 else (RD(0,0,0) if y<1 or y%5==0 and rr.random()<.7 else RK(0,0,0)))
mesh('slab',v,.075)
HO=shade([0xcdb894,0xd9c7a6,0xbda680]); HD=shade([0x4a3a2c,0x3d2f24,0x584636])
v=V()                         # 蜜鹽角：杯口朝 +z，角尖往上翹，握在中段
for i in range(60):
    k=i/59; z=5-15*k; y=7.5*k**2.1; q=2.7*(1-k)**.75+.45
    for x in range(-3,4):
        for j in range(-3,4):
            if math.hypot(x,j)<=q: v.set(x,round(y)+j,round(z),HD(0,0,0) if k>.72 or k<.07 else HO(0,0,0))
for x in range(-1,2):
    for j in range(-1,2): v.set(x,j,5,c(0xd98a2b))      # 裡面的蜂蜜鹽水
mesh('horn',v,.029,(0,0,0),(-.5,-.5,-.5))
IR=shade([0x4e5762,0x424a54,0x5b6571]); WN=c(0x8d98a4)      # 戰錘的鐵：比劍身暗，砸過的地方磨亮
v=V()                         # 戰錘：長柄，握在柄尾那一段。錘面朝 -y（打刀的刃也在這一側），背面是往下彎的尖嘴，頂端一根尖刺
v.box(0,1,0,1,-9,43,WD); v.box(-1,2,-1,2,-11,-9,IR); v.set(0,0,-12,WN)
for z in range(-9,8): v.set(0,0,z,LE(0,0,0) if z%5 else c(0x6a4a36))
for x in (-1,1): v.box(x,x+1,0,1,24,37,IR)      # 兩側的鐵條把錘頭釘在柄上，也擋得住砍過來的刀
for z in (26,30,34): v.set(-1,0,z,WN); v.set(1,0,z,WN)
v.box(-1,2,-1,2,37,44,IR); v.box(-1,2,-3,-1,39,42,IR); v.box(-2,3,-7,-3,38,43,IR,1)
for x in range(-2,3):
    for z in range(38,43): v.set(x,-7,z,c(0xa9b3bd) if (x+z)%2 else IR(0,0,0))      # 錘面磨出一格一格的齒，砸在鐵甲上才不會滑開
for i,(y,z0,z1,w) in enumerate([(2,38,43,1),(3,38,43,1),(4,38,42,1),(5,37,41,0),(6,36,40,0),(7,35,38,0),(8,34,36,0)]):
    for x in range(-w,w+1): v.box(x,x+1,y,y+1,z0,z1,c(0xb8c1ca) if i>5 else (WN if i>4 else IR))
v.box(-1,2,-1,2,44,45,BR)
for z in range(45,53):
    w=1 if z<47 else 0
    for x in range(-w,w+1): v.set(x,0,z,c(0xc3ccd4) if z>50 else (WN if z>48 else IR(0,0,0))); v.set(0,x,z,c(0xc3ccd4) if z>50 else (WN if z>48 else IR(0,0,0)))
mesh('hammer',v,.030,(0,0,0),(-.5,-.5,0))
save('weapons.json'); print(len(P))
