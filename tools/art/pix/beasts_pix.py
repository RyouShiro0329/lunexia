# 像素寫實畫風的魔物：造型、骨架、配色都沿用 ../beasts.py，只把毛皮的雜點收成大塊明暗，和新的人物同一種質感
# 用法：python3 beasts_pix.py（輸出 beasts_pix.json）
import sys,os; H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.dirname(H))
import beasts as B
from voxlib import *
def fur(s,bias=lambda x,y,z:0.): return lambda x,y,z: s.R(.21+.50*s.n(x*.8,y*.42,z*.42,.50)+.09*s.n(x,y,z,1.3)+bias(x,y,z))
B.Fur.__call__=fur
_tufts=B.tufts; B.tufts=lambda v,f,p=.16,*a,**k:_tufts(v,f,p*.30,*a,**k)
_mesh=B.mesh; B.mesh=lambda *a,**k:_mesh(*a,**{**dict(ao=.26,soft=.24,edge=.06),**k})
if __name__=='__main__':
    B.boar(); B.wolf(); B.bat(); B.bear(); json.dump(dict(parts=P,piv=PIV,bend=BEND),open(H+'/beasts_pix.json','w')); print({q:sum(len(a['i'])//3 for k,a in P.items() if k.startswith(q)) for q in('b_','w_','t_','e_')})
