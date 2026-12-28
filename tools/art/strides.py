#!/usr/bin/env python3
"""量人形骨架走路、慢跑、衝刺時腳的軌跡，寫成 src/anim/stride_data.gd。

動作來源：Quaternius 的 Universal Animation Library [Standard]，CC0（公眾領域），下載頁
https://opengameart.org/content/universal-animation-library
解開之後把裡面的 AnimationLibrary_Godot_Standard.glb 給這支腳本：
    python3 -I tools/art/strides.py AnimationLibrary_Godot_Standard.glb
需要 numpy。遊戲裡不放原本的檔案，只放量出來的數字。
"""
import json, struct, sys
import numpy as np

f = sys.argv[1]
b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); BUF=b[20+n+8:]
N=g['nodes']; par={c:i for i,x in enumerate(N) for c in x.get('children',[])}
ix={x.get('name'):i for i,x in enumerate(N)}
CT={5126:np.float32,5123:np.uint16,5120:np.int8,5121:np.uint8,5122:np.int16}
NC={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); c=NC[a['type']]
    r=np.frombuffer(BUF,CT[a['componentType']],a['count']*c,o).reshape(-1,c).astype(float)
    return r
def qm(q):
    x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def slerp(a,b,u):
    d=a@b
    if d<0:b=-b;d=-d
    if d>.9995: r=a+(b-a)*u; return r/np.linalg.norm(r)
    t=np.arccos(d); return (np.sin((1-u)*t)*a+np.sin(u*t)*b)/np.sin(t)
class Clip:
    def __init__(s,name):
        a=[a for a in g['animations'] if a['name']==name][0]; s.ch={}
        for c in a['channels']:
            sm=a['samplers'][c['sampler']]; s.ch[(c['target']['node'],c['target']['path'])]=(acc(sm['input'])[:,0],acc(sm['output']),sm.get('interpolation','LINEAR'))
        s.dur=max(v[0][-1] for v in s.ch.values())
    def val(s,i,p,t):
        k=s.ch.get((i,p))
        if k is None:
            d={'translation':[0,0,0],'rotation':[0,0,0,1],'scale':[1,1,1]}[p]; return np.array(N[i].get(p,d),float)
        T,V,_=k; t=min(max(t,T[0]),T[-1]); j=min(max(np.searchsorted(T,t)-1,0),len(T)-2) if len(T)>1 else 0
        if len(T)==1: return V[0]
        u=(t-T[j])/(T[j+1]-T[j]); return slerp(V[j],V[j+1],u) if p=='rotation' else V[j]*(1-u)+V[j+1]*u
    def pose(s,t):
        W={}
        def w(i):
            if i in W: return W[i]
            M=np.eye(4); M[:3,:3]=qm(s.val(i,'rotation',t))*s.val(i,'scale',t); M[:3,3]=s.val(i,'translation',t)
            W[i]=w(par[i])@M if i in par else M; return W[i]
        return {k:w(i) for k,i in ix.items() if k}

LEG=.829; H=.10; TOE=.15
p0=Clip('A_TPose').pose(0)
def P(p,n): return p['DEF-'+n][:3,3]
F0=P(p0,'toe.L')-P(p0,'foot.L'); A0=np.arctan2(-F0[1],F0[2])
def foot(p,s):
    a=P(p,'foot.'+s); f=P(p,'toe.'+s)-a; pit=(np.arctan2(-f[1],f[2])-A0+np.pi)%(2*np.pi)-np.pi
    if pit<-2: pit+=2*np.pi
    pv=TOE if pit>0 else -TOE*.45; c,sn=np.cos(pit),np.sin(pit)
    # R_x(pit)*(0,H,-pv)
    y=c*H+sn*pv; z=sn*H-c*pv
    return np.array([a[2]-pv-z - P(p0,'foot.L')[2], a[1]-y, pit])
# 踩地與離地的時刻（一個循環的比例）：左腳踩、左腳離、右腳踩、右腳離
EV={'Walk_Loop':(0,54/96,48/96,102/96),'Jog_Fwd_Loop':(3/96,18.3/96,51/96,66.3/96),'Sprint_Loop':(4/96,20/96,57/96,71/96)}
NS=8; NW=16
def get(nm):
    """左右腳平均之後，踩地與離地各一條線"""
    c=Clip(nm); lc,ll,rc,rl=EV[nm]; at=lambda q:c.pose((q%1.)*c.dur)
    st=np.array([(foot(at(lc+(ll-lc)*i/(NS-1)),'L')+foot(at(rc+(rl-rc)*i/(NS-1)),'R'))/2 for i in range(NS)])
    sw=np.array([(foot(at(ll+(lc+1-ll)*i/(NW-1)),'L')+foot(at(rl+(rc+1-rl)*i/(NW-1)),'R'))/2 for i in range(NW)])
    return st,sw

def f(x):
    s='%.3f'%x; s=s.rstrip('0').rstrip('.'); return '0' if s in('-0','') else s
out=['class_name StrideData','## 人形骨架走路、慢跑、衝刺時腳的軌跡。由 tools/art/strides.py 從 Quaternius 的 Universal Animation Library（CC0）量出來，不要手改。',
'## 每一格三個數：腳的前後、離地、腳跟抬起（弧度）。長度除以腿長。','',
'const DOWN := %d                   ## 踩地取幾格'%NS,'const AIR := %d                   ## 離地取幾格'%NW,'']
def arr(n,rows):
    out.append('const %s: Array[float] = ['%n)
    for r in rows: out.append('\t'+', '.join(f(v) for v in r)+',')
    out.append(']')
for nm,k in (('Walk_Loop','WALK'),('Jog_Fwd_Loop','JOG'),('Sprint_Loop','SPRINT')):
    st,sw=get(nm)
    arr(k+'_DOWN',st); arr(k+'_AIR',sw)
open(sys.argv[2] if len(sys.argv) > 2 else 'src/anim/stride_data.gd','w').write('\n'.join(out)+'\n')
