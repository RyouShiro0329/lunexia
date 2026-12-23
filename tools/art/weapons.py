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
save('weapons.json'); print(len(P))
