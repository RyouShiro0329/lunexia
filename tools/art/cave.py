# 產生礦坑：地形網格（光影已烘進頂點色）、地面高度與牆距離格、道具擺放。python3 cave.py
import numpy as np, ctypes, subprocess, os, json, struct, math
from skimage import measure
from scipy import ndimage
H=os.path.dirname(os.path.abspath(__file__)); so='/tmp/cave.so'
subprocess.run(['gcc','-O3','-march=native','-ffast-math','-shared','-fPIC','-o',so,H+'/cave.c','-lm'],check=True)
C=ctypes.CDLL(so); fp=ctypes.POINTER(ctypes.c_float); F=ctypes.c_float
def ar(x): return np.ascontiguousarray(np.array(x,np.float32))
def p(a): return a.ctypes.data_as(fp)
# ---- 平面配置 ----
ROOM=ar([[176,2.6,-18,12.5,6.8,10.8,0],[162.5,1.8,-13,4.6,3.6,4.4,0],[214,1.4,-6,14.6,10.5,13.6,-3],[184,5.4,38,18.5,13.5,17.0,0]])
TUN=ar([[165.5,1.7,-50,166.5,1.7,-40,2.7,0,0],[166.5,1.7,-40,172,1.8,-26,2.7,0,0],
 [186,1.5,-15,195,.6,-9,2.7,0,-1.4],[195,.6,-9,205,-1.2,-7,2.8,-1.4,-3],
 [213,4.2,7,207,4.2,16,2.7,2.5,2.4],[207,4.2,16,196,2.4,25,2.8,2.4,.5],[196,2.4,25,190,2.0,31,3.2,.5,0],
 [174,1.6,24,171,1.6,10,2.4,0,0],[171,1.6,10,174,1.6,-9,2.4,0,0]])
LEDGE=ar([[213.5,2.5,9.4,8.5,5.9,.7,0]])          # 晶洞北側的高台：中心 x、頂 y、中心 z、半寬 x、半寬 z、起伏
POOL=ar([[222,-12.5,6.0,.85]])
R=np.random.default_rng(12); PIL=[]
for x,z,r,h in ((183,-25,1.1,2.6),(168.5,-22,.9,1.9),(205.5,-16,1.3,3.2),(209,-17,.8,1.7),(226,-2,1.5,3.6),(224,2.5,1.0,2.2),(170,46,1.6,4.2),(198.5,45,1.7,4.6),(172,30.5,1.3,3.0),(196,52,1.2,2.4),(176,52.5,1.4,3.4)): PIL.append((x,z,r,h,0))
for _ in range(60):
    a=R.integers(0,4); 
    if a==1: continue
    e=ROOM[a]; th=R.uniform(0,6.28); q=math.sqrt(R.random())*.85; PIL.append((e[0]+math.cos(th)*e[3]*q,e[2]+math.sin(th)*e[5]*q,R.uniform(.35,.9),-R.uniform(1.6,4.2),e[1]+e[4]*math.sqrt(max(0,1-q*q))+.6))
PIL=ar(PIL)
C.setup(p(ROOM),len(ROOM),p(TUN),len(TUN),p(PIL),len(PIL),p(LEDGE),len(LEDGE),p(POOL),len(POOL))
S=.7; X0,Y0,Z0=155.,-6.,-53.; NX,NY,NZ=int(78/S),int(28/S),int(112/S)
g=np.zeros((NX,NY,NZ),np.float32); C.grid(p(g),NX,NY,NZ,F(X0),F(Y0),F(Z0),F(S))
g[0]=g[-1]=1; g[:,0]=g[:,-1]=1; g[:,:,0]=g[:,:,-1]=1
lab,_=ndimage.label(g<0); main=lab[int((176-X0)/S),int((1.5-Y0)/S),int((-18-Z0)/S)]; g[(lab!=main)&(g<0)]=.4      # 去掉封閉的小空洞
V,Fc,_,_=measure.marching_cubes(g,0.); V=(V*S+np.array([X0,Y0,Z0])).astype(np.float32); V=np.ascontiguousarray(V); N=np.zeros_like(V); C.normals(p(V),len(V),p(N))
print('verts',len(V),'tris',len(Fc))
C.setgrid(p(g),NX,NY,NZ,F(X0),F(Y0),F(Z0),F(S))
# ---- 高度、天花板、牆距離 ----
Q=.5; WX,WZ=int(76/Q),int(110/Q); fy=np.full((WX,WZ),-999.,np.float32); cy=np.full((WX,WZ),-999.,np.float32)
fine=.15; ys=np.arange(Y0+.2,Y0+NY*S-.6,fine); xs=X0+1+np.arange(WX)*Q; zs=Z0+1+np.arange(WZ)*Q
gi=ndimage.map_coordinates(g,np.array(np.meshgrid((xs-X0)/S,(ys-Y0)/S,(zs-Z0)/S,indexing='ij')).reshape(3,-1),order=1).reshape(WX,len(ys),WZ)
for i in range(WX):
    for k in range(WZ):
        c=gi[i,:,k]; j=0
        while j<len(ys):
            if c[j]<0:
                e=j
                while e<len(ys) and c[e]<0: e+=1
                if (e-j)*fine>1.75:
                    t=c[j-1]/(c[j-1]-c[j]) if j>0 else 0; fy[i,k]=ys[j]-fine*(1-t); cy[i,k]=ys[min(e,len(ys)-1)]; break
                j=e
            j+=1
ok=fy>-900
wall=(ndimage.distance_transform_edt(ok)-ndimage.distance_transform_edt(~ok))*Q
near=ndimage.distance_transform_edt(~ok,return_distances=False,return_indices=True); fy=fy[tuple(near)]; cy=cy[tuple(near)]
def hgt(x,z): return float(ndimage.map_coordinates(fy,[[(x-xs[0])/Q],[(z-zs[0])/Q]],order=1)[0])
def wd(x,z): return float(ndimage.map_coordinates(wall,[[(x-xs[0])/Q],[(z-zs[0])/Q]],order=1)[0])
# 牆上的點：從 (x,z) 沿角度走到牆，回傳位置與朝內的方向
def towall(x,z,a,h=1.8,step=.1):
    y=hgt(x,z)+h; dx,dz=math.sin(a),math.cos(a); t=0
    while t<30:
        q=ndimage.map_coordinates(g,[[(x+dx*t-X0)/S],[(y-Y0)/S],[(z+dz*t-Z0)/S]],order=1)[0]
        if q>-.12: break
        t+=step
    return x+dx*t,y,z+dz*t,-dx,-dz
# ---- 道具與光源 ----
props=[]; LI=[]
def put(n,x,z,ry=0,s=1.,dy=0.,y=None): props.append([n]+[round(float(q),3) for q in (x,(hgt(x,z) if y is None else y)+dy,z,ry,s)])
def torch(x,z,a,h=2.0):
    wx,y,wz,nx,nz=towall(x,z,a,h); wx+=nx*.12; wz+=nz*.12; put('walltorch',wx,wz,math.atan2(nx,nz),1.,y=y-.0); LI.append([wx+nx*.42,y+.42,wz+nz*.42,1.55,0,0,15.,1])
def cryst(x,z,s,a=None,power=1.,k=None):
    k=k or ('crystalA','crystalB','crystalC')[int(R.integers(3))]; put(k,x,z,R.uniform(0,6.28),s,-.12); q=.95*power*s; LI.append([x,hgt(x,z)+.9*s,z,.20*q,.80*q,.92*q,6.0+5.5*s,0])
def wcryst(x,z,a,h,s):
    wx,y,wz,nx,nz=towall(x,z,a,h); put('crystalW',wx-nx*.1,wz-nz*.1,math.atan2(nx,nz),s,y=y); LI.append([wx+nx*.7,y,wz+nz*.7,.18*s,.74*s,.88*s,7.+4*s,0])
for q in((167,-44,1.57),(170,-31,-1.5),(172,-14,-.6),(181,-26,2.6),(186,-19,1.3),(178,-10,.5),(168,-23,-2.0),(191,-11,.5),(200,-8,3.0)): torch(*q)
for q in((211,14,1.2),(201,21,-.6),(193,28.5,1.8),(172,17,1.57),(172,1,-1.57)): torch(*q)
for i in range(8):
    a=i*math.pi/4+.39; torch(184+math.sin(a)*3,38+math.cos(a)*3,a,3.0)
for x,z,s in((206,-1.5,1.2),(208,-14.5,1.5),(220.5,1,1.0),(225.5,-6,1.7),(216,-17.5,1.4),(203.2,-11.5,.9),(212,-18,.8),(218.8,5.5,.7),(224.6,-17.0,1.1)): cryst(x,z,s)
for x,z,s in((171.5,42,1.5),(196.5,40,1.6),(174,49.5,1.3),(193,50.5,1.7),(184,53.2,1.4),(197,33.5,1.1),(170.8,34.5,1.0)): cryst(x,z,s,power=.8)
for x,z,s in((183.5,-27,.7),(160.5,-10.5,.8),(205.5,18.5,.7),(170,5.5,.5)): cryst(x,z,s)
for q in((214,-6,.9,5.,1.4),(214,-6,-1.2,4.4,1.3),(214,-6,2.4,5.4,1.5),(214,-6,-2.4,3.6,1.2),(184,38,.8,6.5,1.6),(184,38,-2.2,6.,1.5),(184,38,3.0,7.,1.6)): wcryst(*q)
LI.append([221,1.0,-14,.20,.42,.62,13.,0]); LI.append([184,13.,38,.55,.80,1.0,26.,0]); LI.append([184,5.,38,.10,.16,.20,22.,0])       # 瀑布水光、礦心天井
# 坑木、鐵軌
def along(pts,step):
    o=[]; 
    for a,b in zip(pts[:-1],pts[1:]):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(1,int(round(L/step)))
        for i in range(n): t=(i+.5)/n; o.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,math.atan2(b[0]-a[0],b[1]-a[1])))
    return o
for x,z,a in along([(165.7,-48),(166.5,-40),(171.5,-27)],3.6): put('support',x,z,a)
for x,z,a in along([(187,-14.4),(195,-9),(203,-7.4)],4.2): put('support',x,z,a)
for x,z,a in along([(174,21.5),(171.2,10),(173.6,-6.5)],4.4): put('support',x,z,a,.92)
RAIL=[(165.7,-49),(166.5,-40),(171.5,-27),(175,-19),(181,-15.8),(187,-14.4),(195,-9),(201.5,-7.6)]
for x,z,a in along(RAIL,1.5): put('rail',x,z,a,1.,.02)
put('cart',179.6,-16.4,1.25+.25); put('cart',198.2,-8.2,1.1,1.); put('cart',172.2,-28.6+3.5,.4+1.2,1.,0)
for x,z,a in((169.6,-12.4,.3),(170.6,-11.6,1.0),(169.9,-12.2,.8),(184.2,-24.0,.2),(185.2,-23.2,.9),(160.4,-15.2,.4),(161.4,-15.9,1.2),(186.6,-20.6,.5)): put('crate',x,z,a)
put('crate',170.0,-12.1,.5,.9,.74)
for x,z in((168.7,-13.6),(168.2,-12.6),(159.6,-13.6),(186.9,-21.8),(183.0,-24.8)): put('barrel',x,z,R.uniform(0,6))
put('pickaxe',178.2,-14.9,2.0); put('pickaxe',171.0,-13.4,.6)
for r,cnt in ((0,26),(2,34),(3,30)):                                       # 香菇、碎石、骨頭
    e=ROOM[r]
    for _ in range(cnt):
        th=R.uniform(0,6.28); q=math.sqrt(R.uniform(.25,1)); x=e[0]+math.cos(th)*e[3]*q; z=e[2]+math.sin(th)*e[5]*q; w=wd(x,z)
        if w<.35 or (w>3.0 and R.random()<.85): continue
        put(('shroom','shroom','pebble','pebble','rootgrass')[int(R.integers(5))],x,z,R.uniform(0,6.28),R.uniform(.7,1.4))
for x,z,a in((214,-6,.0),(214,-6,.7),(214,-6,-.7),(214,-6,1.5),(214,-6,-1.6),(214,-6,2.6),(176,-18,.9),(176,-18,-1.0),(176,-18,2.2),(184,38,.4),(184,38,-1.4),(184,38,2.0),(184,38,3.3),(209,13,2.2),(199,22.5,2.6)):
    wx,y,wz,nx,nz=towall(x,z,a,3.6+R.uniform(0,1.6)); put('hangvine',wx+nx*.12,wz+nz*.12,math.atan2(nx,nz),R.uniform(.8,1.25),y=y)
for _ in range(16):                                                         # 晶洞與通道的垂根
    e=ROOM[2] if R.random()<.6 else ROOM[0]; th=R.uniform(0,6.28); q=math.sqrt(R.random())*.8; x=e[0]+math.cos(th)*e[3]*q; z=e[2]+math.sin(th)*e[5]*q
    c=float(ndimage.map_coordinates(cy,[[(x-xs[0])/Q],[(z-zs[0])/Q]],order=1)[0]); put('roots',x,z,R.uniform(0,6.28),R.uniform(.8,1.5),y=c+.25)
# 高台前的藤蔓牆（可以攀爬）
lz=None
for z in np.arange(1.5,6.5,.1):
    if hgt(213.5,z)>1.8: lz=float(z); break
print('ledge face z',lz,'h below',hgt(213.5,lz-1.2),'top',hgt(213.5,lz+1.5))
LI=ar(LI)
# ---- 烘光 ----
def bake(v,n,sh=1):
    o=np.zeros((len(v),8),np.float32); v=ar(v);n=ar(n); C.light(p(v),p(n),len(v),p(LI),len(LI),p(o),sh); return o
L=bake(V,N); AMB=np.array([.060,.088,.125]); up=.75+.25*N[:,1:2]
cool=(AMB*1.0*up*(.35+.65*L[:,4:5])+L[:,:3]*.85*(.4+.6*L[:,4:5])); warm=L[:,3]*.80*(.45+.55*L[:,4])
tone=lambda x:x/(1+x*.42)
col=np.concatenate([tone(cool),tone(warm)[:,None]],1); col=np.clip(col,0,1)
print('cool max',cool.max(0),'warm max',warm.max(),'mean',cool.mean(0),warm.mean())
# 動態角色用的光格（離地 1.1 公尺）
LS=1.; lx,lzN=int(76/LS),int(110/LS); P3=[]
for i in range(lx):
    for k in range(lzN): x,z=xs[0]+i*LS,zs[0]+k*LS; P3.append((x,hgt(x,z)+1.1,z))
Lg=bake(P3,np.zeros((len(P3),3)),1); cg=tone(AMB*1.15+Lg[:,:3]*.95); wg=tone(Lg[:,3]*1.0); dr=Lg[:,5:8]; dr/=np.linalg.norm(dr,axis=1)[:,None]+1e-5
inside=np.array([wd(q[0],q[2])>-.3 for q in P3]).reshape(lx,lzN); idx=ndimage.distance_transform_edt(~inside,return_distances=False,return_indices=True)
LM=np.concatenate([cg,wg[:,None],dr],1).reshape(lx,lzN,7)[tuple(idx)]
# ---- 分塊輸出 ----
CH=20.; tri=V[Fc]; cen=tri.mean(1); key=np.floor((cen[:,0]-X0)/CH).astype(int)*100+np.floor((cen[:,2]-Z0)/CH).astype(int); out=[]
for k in np.unique(key):
    f=Fc[key==k]; u,inv=np.unique(f,return_inverse=True); out.append((V[u],N[u],col[u],inv.reshape(-1,3)))
with open(H+'/cave_mesh.bin','wb') as fo:
    fo.write(struct.pack('<i',len(out)))
    for v,n,c,f in out:
        fo.write(struct.pack('<ii',len(v),len(f)*3)); fo.write(v.astype('<f4').tobytes()); fo.write(n.astype('<f4').tobytes()); fo.write(c.astype('<f4').tobytes()); fo.write(f.astype('<i4').tobytes())
os.makedirs(H+'/../../assets/data',exist_ok=True)
with open(H+'/../../assets/data/cave.bin','wb') as fo:
    fo.write(struct.pack('<iiffff',WX,WZ,float(xs[0]),float(zs[0]),Q,LS)); fo.write(fy.astype('<f4').tobytes()); fo.write(cy.astype('<f4').tobytes()); fo.write(wall.astype('<f4').tobytes()); fo.write(struct.pack('<ii',lx,lzN)); fo.write(LM.astype('<f4').tobytes())
def lit(x,y,z):
    o=bake([[x,y+.9,z]],[[0,0,0]],0)[0]; c=tone(AMB*1.2+o[:3]*.95); return [round(float(min(1,q)),3) for q in (*c,tone(o[3]*.95))]
for q in props: q+=lit(q[1],q[2]-(2.0 if q[0] in('roots','hangvine') else 0),q[3])
json.dump(dict(props=props,ledge=[213.5,lz],torches=[[round(float(a),2) for a in l[:3]] for l in LI if l[7]>.5]),open(H+'/../../assets/data/cave_props.json','w'))
# 道具併成大塊，光線逐頂點烘焙：貼圖面、是否會為鏡頭讓路、所在格子相同的放在一起
ENV=json.load(open(H+'/env.json')); PC={}
for q in props:
    nm,x,y,z,ry,s=q[:6]; cr,sr=math.cos(ry),math.sin(ry); R3=np.array([[cr,0,sr],[0,1,0],[-sr,0,cr]])
    for tex,gg in ENV[nm].items():
        v=ar(gg['v']).reshape(-1,3)@R3.T*s+[x,y,z]; n=ar(gg['n']).reshape(-1,3)@R3.T
        k=(tex,int(nm=='support'),int((x-X0)//28),int((z-Z0)//28)); e=PC.setdefault(k,[[],[],[],[],[],0])
        e[0].append(v);e[1].append(n);e[2].append(ar(gg['u']).reshape(-1,2));e[3].append(ar(gg['c']).reshape(-1,4));e[4].append(np.array(gg['i'])+e[5]);e[5]+=len(v)
nvp=0
with open(H+'/cave_props.bin','wb') as fo:
    fo.write(struct.pack('<i',len(PC)))
    for k,e in PC.items():
        v,n,u,c=[np.concatenate(q).astype(np.float32) for q in e[:4]]; i=np.concatenate(e[4]).astype('<i4'); flat=k[0] in('hangvine','roots','rootgrass','shroom','flame')
        L=bake(v,np.zeros_like(n) if flat else n,0 if flat else 1); ao=np.ones(len(v)) if flat else L[:,4]; upn=.8+.2*n[:,1]
        l=np.concatenate([tone(AMB*2.0*(upn*(.4+.6*ao))[:,None]+L[:,:3]*.95*(.45+.55*ao)[:,None]),tone(L[:,3]*.95*(.5+.5*ao))[:,None]],1)
        nvp+=len(v); b=k[0].encode(); fo.write(struct.pack('<ii',len(b),k[1])+b+struct.pack('<ii',len(v),len(i)))
        for a_ in (v,n,u,c,np.clip(l,0,1)): fo.write(a_.astype('<f4').tobytes())
        fo.write(i.tobytes())
print('prop chunks',len(PC),'verts',nvp)
print('chunks',len(out),'props',len(props),'walk area',int(ok.sum()*Q*Q))
import cv2                                                                  # 俯視檢查圖
im=np.zeros((WX,WZ,3),np.float32); sh=np.clip((fy+3.5)/7,0,1); im[ok]=np.stack([sh*.5,sh*.6,sh*.7],-1)[ok]; lm=cv2.resize(LM[:,:,:4],(WZ,WX)); im+=np.stack([lm[:,:,2]+lm[:,:,3]*.25,lm[:,:,1]+lm[:,:,3]*.55,lm[:,:,0]+lm[:,:,3]],-1)*ok[:,:,None]
for q in props: 
    i,k=int((q[1]-xs[0])/Q),int((q[3]-zs[0])/Q); 
    if 0<=i<WX and 0<=k<WZ: im[i,k]=(0,0,1)
cv2.imwrite('/home/claude/cavemap.png',cv2.resize((np.clip(im,0,1)*255).astype(np.uint8),None,fx=5,fy=5,interpolation=cv2.INTER_NEAREST))
