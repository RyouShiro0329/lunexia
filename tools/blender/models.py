import blib,json,math,random
from blib import *
KEYS_='skin cloth hood hose leather leatherdk steel steeldk brass roll fur furdk furlt tusk snout eye bark barkdk wood leaf leafdk leaflt rock fern'.split()
KIND_=dict(skin=0,cloth=12,hood=6,hose=0,leather=0,leatherdk=0,steel=2,steeldk=2,brass=2,roll=6,fur=11,furdk=11,furlt=11,tusk=0,snout=0,eye=3,bark=9,barkdk=9,wood=5,leaf=8,leafdk=8,leaflt=8,rock=10,fern=8)
blib.KEYS[:]=KEYS_;blib.KIND.clear();blib.KIND.update(KIND_)
R=random.Random(11)
def part(n):cur[0]=n
def limb(prof,cx=0,cz=0,N=12,n=2.6):   # prof: (y, half width, half depth[, dz])
    rings=[]
    for q in prof:
        y,w,d=q[:3];dz=q[3] if len(q)>3 else 0;r=[]
        for j in range(N):
            a=2*pi*(j+.5)/N;s,c=math.sin(a),math.cos(a)
            r.append((cx+math.copysign(abs(c)**(2/n),c)*w,y,cz+dz+math.copysign(abs(s)**(2/n),s)*d))
        rings.append(r)
    return loft('limb',rings)
def zl(prof,N=16,n=2.8):return loft('body',[sect(z,w,t,b,n,0,N) for z,w,t,b in prof])
def blade(pts):   # (z, half width, half thickness) diamond section along z
    return loft('blade',[[(w,0,z),(0,t,z),(-w,0,z),(0,-t,z)] for z,w,t in pts])

# ---------------- swordsman (faces +z, right hand at -x) ----------------
part('hips')
reg(limb([(.74,.215,.15),(.86,.2,.135),(1.0,.18,.118)]),'cloth')
reg(limb([(.955,.192,.13),(1.03,.192,.13)],N=14),'leather',id=31)
reg(box('buckle',.07,.07,.03,(0,.99,.13),b=.008),'brass')
reg(box('pouch',.12,.13,.07,(-.16,.9,-.11),rot=(.1,.5,0),b=.02),'leatherdk')
reg(poly('scab',[(.2,.97,.04),(.27,.6,-.42)],.034,n=6),'leatherdk')
ico((.275,.57,-.45),.04,'brass')
part('torso')
reg(limb([(.99,.178,.116),(1.12,.195,.128),(1.28,.222,.138),(1.38,.2,.12),(1.44,.1,.08)]),'cloth')
reg(limb([(1.37,.135,.115),(1.43,.15,.125),(1.47,.11,.1)],N=10),'hood')
reg(lathe('roll',[(-.22,.0),(-.215,.085),(.215,.09),(.22,.0)],c=(0,1.2,-.19),ax='x',n=9),'roll')
for x in(-.11,.12):reg(lathe('strap',[(-.02,.098),(.02,.098)],c=(x,1.2,-.19),ax='x',n=9),'leatherdk',id=77)
reg(box('strap',.05,.5,.02,(.02,1.22,.125),rot=(.08,0,.55),b=.006),'leather',id=78)
ico((.255,1.4,0),.105,'steel',sub=2,sc=(1.05,.8,1.15))
part('head')
ico((0,1.585,.045),.14,'skin',sub=2,sc=(.95,1.08,1))
ico((0,1.575,-.06),.15,'hood',sub=2,sc=(1.04,1.1,1))
reg(lathe('helm',[(1.63,.235),(1.648,.24),(1.668,.17),(1.73,.148),(1.785,.09),(1.8,.02)],ax='y',n=12),'steel')
ico((0,1.495,.14),.045,'leatherdk',sc=(1.5,.8,.7))      # beard
for s,n_ in((1,'L'),(-1,'R')):
    part('armU'+n_)
    reg(limb([(1.4,.075,.08),(1.26,.07,.074),(1.08,.058,.06)],cx=s*.255),'cloth')
    part('armL'+n_)
    reg(limb([(1.1,.058,.06),(.9,.05,.052)],cx=s*.265),'cloth' if s<0 else 'steeldk')
    reg(limb([(.92,.062,.064),(.83,.058,.06)],cx=s*.265,N=8),'leather')
    ico((s*.265,.79,.01),.062,'leather')
    part('legU'+n_)
    reg(limb([(.93,.098,.11),(.7,.088,.098),(.45,.07,.078)],cx=s*.105),'hose')
    part('legL'+n_)
    reg(limb([(.47,.072,.08),(.4,.07,.076)],cx=s*.105),'hose')
    reg(limb([(.42,.08,.088),(.25,.07,.078),(.1,.068,.08)],cx=s*.105),'leather')
    reg(box('foot',.14,.1,.3,(s*.105,.05,.05),b=.03,seg=2),'leather')
    if s<0:ico((s*.105,.46,.07),.06,'steel',sc=(1,1.1,.7))
part('sword')
reg(poly('grip',[(0,0,-.1),(0,0,.1)],.02,n=6),'leatherdk')
ico((0,0,-.13),.036,'brass')
reg(box('guard',.24,.036,.04,(0,0,.115),b=.01),'brass')
reg(blade([(.13,.038,.012),(.8,.03,.011),(1.0,.018,.008),(1.07,.002,.002)]),'steel',smooth=10)

# ---------------- other weapons (grip at origin, pointing +z) ----------------
def flat(pts,name='blade'):   # (z, y centre, half height y, half thickness x): single-edged blade
    return loft(name,[[(0,yc+w,z),(t,yc,z),(0,yc-w,z),(-t,yc,z)] for z,yc,w,t in pts])
part('greatsword')
reg(poly('grip',[(0,0,-.2),(0,0,.2)],.022,n=6),'leatherdk');ico((0,0,-.24),.045,'steeldk')
reg(box('guard',.34,.04,.05,(0,0,.22),b=.012),'steeldk')
reg(blade([(.24,.05,.014),(.5,.046,.014),(1.25,.04,.012),(1.42,.022,.008),(1.5,.002,.002)]),'steel',smooth=10)
reg(box('ricasso',.05,.03,.14,(0,0,.31),b=.006),'leather')
part('dagger')
reg(poly('grip',[(0,0,-.07),(0,0,.06)],.019,n=6),'leatherdk');ico((0,0,-.09),.028,'steeldk')
reg(box('guard',.13,.03,.035,(0,0,.07),b=.008),'steeldk')
reg(blade([(.085,.03,.011),(.3,.022,.009),(.4,.002,.002)]),'steel',smooth=10)
part('dao')
reg(poly('grip',[(0,0,-.11),(0,0,.1)],.021,n=6),'hood');ico((0,-.01,-.135),.034,'brass',sc=(1,1.2,1))
reg(lathe('guard',[(.1,.0),(.105,.07),(.125,.07),(.13,.0)],ax='z',n=10),'brass')
reg(flat([(.13,0,.028,.011),(.4,.012,.034,.011),(.7,.05,.045,.01),(.86,.1,.05,.009),(.97,.17,.012,.004)]),'steel',smooth=10)
part('shield')        # disc in the y-z plane, face toward +x, grip at origin
reg(lathe('board',[(.02,.0),(.03,.33),(.06,.34),(.075,.3),(.085,.0)],ax='x',n=14),'wood',smooth=30)
reg(lathe('rim',[(.025,.33),(.03,.355),(.07,.355),(.075,.33)],ax='x',n=14),'steeldk',smooth=30)
reg(lathe('boss',[(.08,.11),(.1,.1),(.14,.05),(.15,.0)],ax='x',n=10),'steel')
for a in range(4):reg(box('band',.012,.05,.26,(.088,math.sin(a*pi/2+.5)*.2,math.cos(a*pi/2+.5)*.2),rot=(a*pi/2+.5,0,0),b=0),'steeldk',id=91)
part('bow')           # limbs along z, tips bend toward +y, held at origin
reg(tube('limb',[(0,.2,-.62),(0,.04,-.32),(0,0,0),(0,.04,.32),(0,.2,.62)],.02,n=6),'wood')
reg(poly('grip',[(0,0,-.07),(0,0,.07)],.027,n=6),'leatherdk')
reg(poly('string',[(0,.2,-.62),(0,.2,.62)],.007,n=4),'tusk')
part('crossbow')
reg(box('stock',.055,.075,.62,(0,-.01,.12),b=.015),'wood');reg(box('butt',.05,.11,.16,(0,-.03,-.24),rot=(.12,0,0),b=.015),'wood')
reg(tube('prod',[(-.3,.02,.3),(-.14,.02,.4),(0,.02,.43),(.14,.02,.4),(.3,.02,.3)],.018,n=6),'steeldk')
reg(poly('string',[(-.3,.03,.3),(.3,.03,.3)],.007,n=4),'tusk');reg(lathe('stirrup',[(.44,.045),(.47,.045)],c=(0,.02,0),ax='z',n=6),'steeldk')
reg(box('lever',.02,.03,.12,(0,-.065,.0),rot=(.3,0,0),b=0),'brass')
part('musket')
reg(box('stock',.05,.07,.6,(0,-.015,.3),b=.015),'wood');reg(box('butt',.05,.13,.3,(0,-.05,-.2),rot=(.16,0,0),b=.02,taper=.8),'wood')
reg(poly('barrel',[(0,.03,.02),(0,.03,1.05)],.02,n=6),'steeldk');reg(lathe('muzzle',[(1.03,.027),(1.07,.027)],c=(0,.03,0),ax='z',n=6),'steel')
reg(box('lock',.03,.05,.1,(-.035,.02,.08),b=.008),'brass');reg(poly('cock',[(-.04,.03,.05),(-.04,.09,.1)],.01,n=4),'steel')
for z in(.35,.7):reg(lathe('band',[(z,.036),(z+.03,.036)],c=(0,.012,0),ax='z',n=6),'brass',id=92)
part('arrow')         # tip at +z, origin at the middle
reg(poly('shaft',[(0,0,-.36),(0,0,.3)],.012,n=4),'wood');reg(blade([(.3,.03,.012),(.4,.002,.002)]),'steel',smooth=10)
for r in(0,2.1,4.2):reg(box('fl',.004,.05,.12,(math.sin(r)*.025,math.cos(r)*.025,-.3),rot=(0,0,-r),b=0),'tusk',id=93)
part('bolt')
reg(poly('shaft',[(0,0,-.18),(0,0,.14)],.014,n=4),'wood');reg(blade([(.14,.028,.014),(.22,.002,.002)]),'steeldk',smooth=10)
for r in(0,3.14):reg(box('fl',.004,.045,.09,(math.sin(r)*.022,math.cos(r)*.022,-.14),rot=(0,0,-r),b=0),'leather',id=93)

# ---------------- boar (faces +z) ----------------
part('b_body')
reg(zl([(-.82,.1,.74,.52),(-.72,.25,.88,.4),(-.4,.31,.97,.36),(0,.34,1.07,.36),(.35,.35,1.15,.38),(.6,.31,1.1,.44),(.76,.23,1.0,.5)]),'fur')
z=-.62
while z<.74:                                  # bristle ridge
    t=(z+.62)/1.36;top=.9+.26*math.sin(min(1,t*1.25)*pi*.62);h=.13+.12*math.sin(t*pi)+R.uniform(-.03,.03)
    reg(box('mane',.06,h,.14,(R.uniform(-.015,.015),top+h*.3,z),rot=(R.uniform(-.5,-.2),0,0),b=0,taper=.25),'furdk',smooth=10);z+=.115
reg(poly('tail',[(0,.8,-.8),(0,.66,-.93),(0,.5,-.9)],.022,n=5),'furdk');ico((0,.47,-.89),.045,'furdk')
ico((.3,.8,.1),.13,'furlt',sub=2,sc=(.35,1.1,1.6))
part('b_head')
reg(zl([(.6,.25,1.04,.5),(.84,.22,.97,.5),(1.08,.15,.82,.5),(1.3,.105,.71,.5),(1.4,.09,.68,.52)],N=14),'furdk')
ico((0,.6,1.405),.085,'snout',sc=(1,.95,.45))
for s in(1,-1):
    reg(tube('tusk',[(s*.1,.55,1.22),(s*.175,.6,1.3),(s*.17,.73,1.29)],.026,n=6),'tusk')
    reg(box('ear',.1,.17,.04,(s*.19,1.02,.7),rot=(-.3,0,-s*.5),b=0,taper=.2),'fur')
    ico((s*.165,.86,.97),.03,'eye')
for s,sn in((1,'L'),(-1,'R')):
    part('b_fU'+sn);reg(limb([(.66,.1,.13),(.48,.085,.1),(.3,.058,.065)],cx=s*.2,cz=.45,N=10),'fur')
    part('b_fL'+sn);reg(limb([(.32,.056,.062),(.1,.045,.05)],cx=s*.2,cz=.45,N=8),'furdk');reg(box('hoof',.1,.1,.13,(s*.2,.05,.47),b=.02),'leatherdk')
    part('b_hU'+sn);reg(limb([(.7,.11,.17),(.5,.09,.12,-.04),(.3,.06,.068,.03)],cx=s*.2,cz=-.5,N=10),'fur')
    part('b_hL'+sn);reg(limb([(.32,.056,.062,.03),(.1,.045,.05)],cx=s*.2,cz=-.5,N=8),'furdk');reg(box('hoof',.1,.1,.13,(s*.2,.05,-.48),b=.02),'leatherdk')

# ---------------- forest props ----------------
def tier(y,r,h,droop,N,rot,ox,oz,jag=.6):
    rings=[]
    for k,(yy,rr) in enumerate(((y-droop,r),(y+h*.22,r*.6),(y+h,r*.08))):
        ring=[]
        for j in range(N):
            a=rot+2*pi*j/N;q=rr*((1 if j%2==0 else jag)+R.uniform(-.14,.14)) if k==0 else rr*(1 if j%2==0 else .86)
            ring.append((ox+math.cos(a)*q,yy+(R.uniform(-.12,.12)*r-(0 if j%2 else droop*.5) if k==0 else 0),oz+math.sin(a)*q))
        rings.append(ring)
    return loft('tier',rings)
def spruce(name,h,r,nt,tr=.17):
    part(name)
    reg(lathe('trunk',[(0,tr*1.6),(.3,tr),(h*.5,tr*.7),(h*.93,tr*.15)],ax='y',n=7),'bark',smooth=60)
    y0=h*.27
    for i in range(nt):
        t=i/(nt-1);y=y0+(h*.66)*t**.92;rr=r*(1-t)**.75+.3;hh=(h-y0)/nt*1.9
        reg(tier(y,rr,hh,rr*.3,14 if i<nt-2 else 10,R.uniform(0,6),R.uniform(-.12,.12),R.uniform(-.12,.12),.5),('leafdk','leaf','leaf','leaflt')[min(3,int(t*3.99))] if i%2 else ('leafdk','leafdk','leaf','leaf')[min(3,int(t*3.99))],smooth=20)
spruce('spruceA',10,1.75,9)
spruce('spruceB',6.5,1.5,6,.13)
spruce('spruceC',13.5,2.0,11,.22)
part('snag')
reg(lathe('trunk',[(0,.34),(.3,.24),(2.2,.19),(3.7,.14),(3.9,.03)],ax='y',n=7),'barkdk',smooth=60)
reg(poly('br',[(0,2.4,0),(.7,2.9,.2),(1.0,3.5,.25)],.05,n=5),'barkdk');reg(poly('br',[(0,1.7,0),(-.6,2.0,-.3)],.045,n=5),'barkdk')
part('stump')
reg(lathe('trunk',[(0,.42),(.2,.31),(.55,.28)],ax='y',n=8),'bark',smooth=60);reg(lathe('top',[(.54,.25),(.57,.25)],ax='y',n=8),'wood')
part('log')
reg(lathe('trunk',[(-1.7,.2),(-1.68,.24),(1.6,.2),(1.62,.17)],c=(0,.21,0),ax='z',n=8),'bark',smooth=60)
reg(lathe('end',[(-1.73,.17),(-1.69,.17)],c=(0,.21,0),ax='z',n=8),'wood');reg(poly('br',[(0,.3,.5),(.1,.75,.7)],.045,n=5),'barkdk')
def rock(name,r,sc,seed):
    part(name);o=ico((0,r*sc[1]*.5,0),r,'rock',sub=3,sc=sc);o['sm']=38;q=random.Random(seed);ax=[V((q.uniform(-1,1),q.uniform(-1,1),q.uniform(-1,1))).normalized() for _ in range(7)];am=[q.uniform(.08,.2) for _ in range(7)]
    for v in o.data.vertices:
        n=v.co.normalized();v.co*=1+sum(-a*max(0,n.dot(x)-.55)*2.2 for a,x in zip(am,ax))+q.uniform(-.03,.03)
rock('rock1',.95,(1.25,.8,1),3);rock('rock2',1.7,(1,1.05,1.3),5);rock('rock3',.45,(1.3,.7,1),8)
part('fern')
for i in range(3):reg(tier(.05+i*.07,.62-i*.15,.34,-.16,10,R.uniform(0,6),0,0,.35),'fern',smooth=20)
part('bush')
for c,r in(((0,.42,0),.52),((.4,.33,.15),.38),((-.32,.3,.25),.36),((.05,.3,-.36),.4)):
    o=ico(c,r,('leaf','leaflt','leafdk','leaf')[len(objs)%4],sub=2,sc=(1,.8,1));o['sm']=24
    for v in o.data.vertices:v.co*=1+R.uniform(-.2,.2)

PIV=dict(hips=(0,.93,0),torso=(0,1.0,0),head=(0,1.44,0),armUL=(.255,1.36,0),armUR=(-.255,1.36,0),armLL=(.265,1.09,0),armLR=(-.265,1.09,0),
 legUL=(.105,.9,0),legUR=(-.105,.9,0),legLL=(.105,.46,0),legLR=(-.105,.46,0),sword=(0,0,0),
 b_body=(0,.72,0),b_head=(0,.8,.66),b_fUL=(.2,.6,.45),b_fUR=(-.2,.6,.45),b_fLL=(.2,.3,.45),b_fLR=(-.2,.3,.45),b_hUL=(.2,.62,-.5),b_hUR=(-.2,.62,-.5),b_hLL=(.2,.3,-.47),b_hLR=(-.2,.3,-.47))
out=bake()
import os
json.dump(dict(keys=KEYS_,piv=PIV,parts=out),open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'out_models.json'),'w'))
