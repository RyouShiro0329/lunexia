# 快速預覽：把一組零件依關節位置擺好，畫出四個角度。python3 preview.py vox.json 前綴 輸出.png [縮放]
import json,sys,numpy as np,cv2
D=json.load(open(sys.argv[1])); pre=sys.argv[2].split(','); out=sys.argv[3]; S=float(sys.argv[4]) if len(sys.argv)>4 else 330
ang=[float(a) for a in (sys.argv[5].split(',') if len(sys.argv)>5 else '25,90,155,205'.split(','))]
skip=(sys.argv[6].split(',') if len(sys.argv)>6 else [])
Q=[]
for n,p in D['parts'].items():
    if not any(n.startswith(a) for a in pre) or any(n.endswith(s) for s in skip if s): continue
    v=np.array(p['v']).reshape(-1,3)+np.array(D['piv'].get(n,[0,0,0])); Q.append((v,np.array(p['n']).reshape(-1,3),np.array(p['c']).reshape(-1,4),np.array(p['s']).reshape(-1,3)))
lo=np.min([q[0].min(0) for q in Q],0);hi=np.max([q[0].max(0) for q in Q],0); H=int((hi[1]-lo[1])*S+60); W=int(max(hi[0]-lo[0],hi[2]-lo[2])*S*1.25+60)
R=[]
for a in ang:
    t=np.radians(a); M=np.array([[np.cos(t),0,-np.sin(t)],[0,1,0],[np.sin(t),0,np.cos(t)]]); pit=np.radians(12); M=np.array([[1,0,0],[0,np.cos(pit),-np.sin(pit)],[0,np.sin(pit),np.cos(pit)]])@M
    im=np.full((H,W,3),(140,118,92),np.uint8); L=np.array([-.45,.65,.62]);L/=np.linalg.norm(L); F=[]
    ctr=(lo+hi)/2
    for v,n,col,s in Q:
        for k,(vv,dark) in enumerate(((v+s*.016,True),(v,False))):
            x=(vv-ctr)@M.T; nn=n@M.T; px=np.stack([W/2+x[:,0]*S,H/2-x[:,1]*S],1)
            for i in range(0,len(v),4):
                f=nn[i,2]
                if dark:
                    if f>=0: continue
                    F.append((x[i:i+4,2].mean(),px[i:i+4],(26,18,20)))
                elif f>0:
                    sh=.62+.5*max(0,nn[i]@L); cc=col[i:i+4].mean(0); sh=1.05 if cc[3]<.5 else sh; F.append((x[i:i+4,2].mean(),px[i:i+4],tuple(int(min(255,cc[j]*255*sh)) for j in(2,1,0))))
    F.sort(key=lambda f:f[0])
    for _,q,cc in F: cv2.fillConvexPoly(im,np.round(q*16).astype(np.int32),cc,cv2.LINE_8,4)
    R.append(im)
cv2.imwrite(out,np.hstack(R)); print(np.hstack(R).shape, sum(len(q[0])//2 for q in Q))
