# 厚塗寫實的貼圖第二步：拿實拍版當材料，先用 Kuwahara 濾鏡把細碎雜訊併成筆觸，再把高低起伏的明暗直接畫進去，遊戲裡就不用另外算
import numpy as np, cv2
from brush import OUT, LUM, kuwa, sharp, save
I = OUT + 'photo/'
def oil(n,r,relief,cav,mean,sat=.9,tint=(1,1,1),con=1.,pre=0,down=0,calm=0):
    c=cv2.imread(I+n+'.png').astype(np.float32); h,w=c.shape[:2]; N=cv2.resize(cv2.imread(I+n+'_n.png'),(w,h),interpolation=cv2.INTER_LINEAR).astype(np.float32)
    N=kuwa(N[...,1:],max(2,r-1)); nx,ny=(N[...,1]-N[...,1].mean())/127,(N[...,0]-N[...,0].mean())/127
    if pre: f=lambda z: cv2.GaussianBlur(cv2.copyMakeBorder(z,24,24,24,24,cv2.BORDER_WRAP),(0,0),pre)[24:-24,24:-24]; c=c*.25+f(c)*.75; N=f(N)
    if down: f=lambda z: cv2.blur(cv2.copyMakeBorder(z,40,40,40,40,cv2.BORDER_WRAP),(3,down))[40:-40,40:-40]; c=c*.3+f(c)*.7; N=f(N)     # 稻草：先順著往下抹開
    c=sharp(kuwa(kuwa(c,r),max(2,r//2)),2.,.9)
    m=0
    if calm:                          # 主次：只留幾片有細節，其他抹成大塊的筆觸
        g=np.random.default_rng(len(n)); m=cv2.GaussianBlur(cv2.copyMakeBorder(g.normal(size=(h,w)).astype(np.float32),256,256,256,256,cv2.BORDER_WRAP),(0,0),62)[256:-256,256:-256]; m=np.clip((m-np.quantile(m,calm))/m.std()*1.1+.5,0,1)[...,None]
        f=lambda z: cv2.GaussianBlur(cv2.copyMakeBorder(z,64,64,64,64,cv2.BORDER_WRAP),(0,0),9)[64:-64,64:-64]; big=sharp(kuwa(c*.35+f(c)*.65,13),3.,1.6); c=c*m+big*(1-m); m=.25+.75*m[...,0]
    lit=-nx*.62+ny*.78; lit/=np.percentile(abs(lit),92)+1e-3; lit=np.tanh(lit)                     # 光從左上來
    dv=cv2.Sobel(cv2.copyMakeBorder(nx,8,8,8,8,cv2.BORDER_WRAP),-1,1,0,ksize=5)-cv2.Sobel(cv2.copyMakeBorder(ny,8,8,8,8,cv2.BORDER_WRAP),-1,0,1,ksize=5); dv=cv2.GaussianBlur(dv,(0,0),1.2)[8:-8,8:-8]; dv=np.tanh(dv/(np.percentile(abs(dv),92)+1e-3))
    k=1+(relief*lit+cav*dv)*(m if calm else 1); c=c*k[...,None]
    t=np.clip(lit*relief*1.2,-.5,.5)[...,None]; c*=1+t*np.array([-.22,.0,.16],np.float32)          # 亮處偏暖、暗處偏冷
    y=c@LUM; c=y[...,None]+(c-y[...,None])*sat; c*=np.array(tint[::-1],np.float32); m=c.reshape(-1,3).mean(0); c=(c-m)*con+m; c*=mean/(c@LUM).mean()
    save(n,c)
oil('thatch',8,.20,.06,98,.72,(1.04,1,.92),1.35,down=61)
oil('plank',8,.30,.18,82,.75,(1.07,1,.90),1.2)
oil('plaster',9,.08,.05,166,.55,(1.03,1,.93),.55)
oil('dirt',9,.20,.08,84,.70,(1.05,1,.91),1.05,pre=4,calm=.62)
oil('litter',9,.20,.08,84,.65,(1.04,1,.92),1.05,pre=3,calm=.55)
oil('grass',8,.16,.05,90,.65,(1.04,1,.92),1.,pre=2,calm=.55)
oil('rock',10,.28,.14,112,.75,(1.03,1,.95),1.2,pre=2)
oil('bark',8,.32,.18,80,.75,(1.05,1,.92),1.15)
for n in('brick','kawara','shingle'): oil(n,4,.28,.16,{'brick':108,'kawara':90,'shingle':86}[n],.85,(1.01,1,.97),1.05)
for n in('branch','bush','fern','tuft','tuft2'):          # 葉與草：明暗和色差併成一筆一筆，邊緣收圓
    t=cv2.imread(I+n+'.png',-1).astype(np.float32); a=t[...,3]; r={'branch':10,'bush':10,'fern':6}.get(n,5)
    v=sharp(kuwa(t[...,2],r),2.,1.1); v=(v-v[a>128].mean())*1.12+v[a>128].mean()+2; g=kuwa(t[...,1],r+1); a2=np.clip((cv2.GaussianBlur(a,(0,0),1.1)-128)*1.7+134,0,255)
    save(n,np.dstack([t[...,0],g,v]),a2)
