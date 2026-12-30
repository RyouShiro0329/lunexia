# 月霞的人：農夫 r_、農婦 s_、漁夫 g_、城兵 u_、町人 n_、町家女子 j_、巫女 i_、見習獵人 y_。骨架和 chars.py 相同，換成和服、斗笠、陣笠
# 用法：python3 folk.py（輸出 folk.json），再 godot --headless -s tools/art/import_art.gd -- folk
from chars import *
from chars import FR0,FRB,SD,BK
import voxlib
BLACK=(0x15121a,0x211c26,0x2f2833,0x413846,0x57495a); GREY=(0x55524f,0x76726e,0x94908a,0xb0aca4,0xcac6bd); BROWN=(0x231611,0x35221a,0x4b3126,0x634335,0x7d5846)
STRAW=(0x7d6236,0x977947,0xb0925a,0xc8ab70); INDIGO=(0x18233f,0x223156,0x2e416d,0x3f5686); WHITE=(0xa9a6ab,0xc6c3c6,0xdedbda,0xf0eeea); RED_=(0x6a1622,0x8f1f2b,0xb02c34,0xcb4440)
def person(pre,robe,hair,iris,legs,collar=0xe8e2d8,obi=None,robe_low=6,hang=0,style='short',girl=False,over=None,open_=0,feet=STRAW,shin=None,skin=SKIN,arms=None,apron=None,pattern=None,armor=False,hakama=None,scarf=None):
    """robe 衣服四階色；robe_low 下襬到第幾格（6 是膝上，3 是腳踝）；hang 袖子往下垂幾格；over 外褂；open_ 前襟敞開幾格；shin 綁腿"""
    RB=drape(robe,0,1.7,.2,8,23); OV=drape(over,.6,1.6,.2,8,23) if over else RB; LG=drape(legs,1,1.9,.2,3,13); FT=C(*feet); T=C(*hair); S=C(*skin); SHN=C(*(shin or legs)); OB=C(*obi) if obi else None; AP=drape(apron,2,1.5,.2,6,20) if apron else None
    HK=drape(hakama,0,2.4,.25,3,15) if hakama else None; PT=C(*pattern) if pattern else None; w=4
    def cloth(f):                                                  # 有花樣的布：散開的小花
        if not PT: return f
        return lambda x,y,z:PT[(x*5+y*3+z)%len(PT)] if (x*7+y*5+z*3)%17==0 or (x*3+y*11+z*7)%29==0 else f(x,y,z)
    skirt=HK or cloth(OV if over and robe_low<9 else RB)
    for s,n in((1,'L'),(-1,'R')):
        X=side(s); a,b=span(s,0,3); v=V(); v.box(a,b,7,14,-2,2,LG); a4,b4=span(s,0,4)
        if armor:                                                  # 草摺：一片片往下垂的甲
            for y in range(7,14): v.box(a4,b4,y,y+1,-3,3,(lambda q:lambda x,y_,z:q[1 if (x+(y_>9))%4 else 0])(C(0x171a26,0x262b3d) if y%3 else C(0x7a2130,0x9c2d3a)))
        else:
            lo=max(robe_low,6); v.box(a4,b4,lo,14,-3,3,skirt)
        part(pre,'legU'+n,v)
        v=V(); a,b=span(s,1,3); v.box(a,b,2,8,-2,2,lambda x,y,z:SHN[(1 if (y+(x if shin else 0))%3 else 0)+(z>0)] if shin else (S[0 if z>=0 else 1] if legs is skin else LG(x,y,z)))
        if robe_low<6: v.box(*span(s,0,4),robe_low,8,-3,3,skirt)
        part(pre,'legL'+n,v)
        a,b=span(s,1,3); v=V(); v.box(a,b,0,3,-2,2,lambda x,y,z:FT[2] if y>1 else FT[1] if y else INK); v.box(a,b,0,2,2,4,lambda x,y,z:(FT[3] if (x+z)%2 else FT[2]) if y else INK); part(pre,'foot'+n,v)
    v=V(); v.box(-w,w,11,15,-3,3,skirt if not armor else lambda x,y,z:C(0x171a26,0x262b3d)[(x+y)%2],1)
    if HK: [v.set(0,14-k,3,C(*hakama)[3]) for k in range(3)]; [v.set(x,14,3,C(*hakama)[3]) for x in range(-2,2)]
    if AP: v.box(-3,3,7,14,3,4,AP)
    part(pre,'hips',v)
    # 身體：前襟左上右下交叉，領口一道白邊
    v=V(); v.box(-w,w,15,23,-2,2,RB); v.box(-3,3,22,24,-2,2,c(skin[2])); CL=c(collar); BODY=cloth(OV)
    for y in range(15,23):
        for x in range(-w,w):
            v.set(x,y,-3,BODY); e=(y-15)*.42+open_*.5; k=x+.5
            if armor:
                q=C(0x171a26,0x262b3d,0x3a4158,0x9c2d3a); v.set(x,y,2,q[3] if y in(17,20) and x%2 else q[2 if abs(k)<2 and y>18 else 1]); v.set(x,y,-3,q[1 if y%3 else 3]); continue
            if abs(k)<e-.9 and y>17-open_: v.set(x,y,1,S[1] if open_ and y<22 else S[2])
            elif abs(k)<e+.35 and y>16-open_: v.set(x,y,2,CL)
            elif over and abs(k)<1.6: v.set(x,y,2,RB)
            else: v.set(x,y,2,BODY)
    if armor: [v.set(x,y,2,GLD[2]) for x in(-1,0) for y in(20,21)]
    if OB:                                                         # 腰帶與背後的結
        hi=19 if girl else 17
        for y in range(15,hi): v.box(-w,w,y,y+1,-3,3,(lambda q:lambda x,y_,z:q)(OB[1 if y in(15,hi-1) else 2]),1)
        if girl: v.box(-3,3,15,20,-5,-3,lambda x,y,z:OB[2 if (x+y)%3 else 1],1); v.box(-4,4,16,18,2,3,lambda x,y,z:OB[-1] if y==17 else OB[1]) 
        else: v.box(-1,2,14,17,-4,-3,OB[1]); v.set(1,14,2,OB[1]); v.set(1,13,2,OB[0])
    if AP: v.box(-3,3,14,16 if OB else 19,2,4,AP)
    part(pre,'torso',v)
    v=V(); SC=C(*(scarf or (collar,collar,collar)))
    ring(v,22,3.3,2.7,2 if scarf else 1,1.0 if scarf else .5,lambda a,y,r:SC[int(np.clip(1+1.2*math.sin(a*5+y),0,len(SC)-1))]); PIV[pre+'scarf']=[0,15*U,0]; mesh(pre+'scarf',v,U,PIV[pre+'scarf'],ao=.26,soft=.2,edge=.05)
    AR=cloth(OV)
    for s,n in((1,'L'),(-1,'R')):
        a,b=span(s,4,6); v=V(); v.box(a,b,17,23,-2,2,AR); a2,b2=span(s,4,7)
        if armor: [v.box(a2,b2,y,y+1,-3,3,(lambda q:lambda x,y_,z:q)(c(0x9c2d3a) if y==20 else c(0x262b3d)),1) for y in range(18,24)]      # 袖甲
        else: v.box(a2,b2,18,23,-3,3,AR,1)
        part(pre,'armU'+n,v); v=V()
        v.box(a,b,11,18,-2,2,lambda x,y,z:S[0 if z>=0 else 1] if y<(14 if hang or not armor else 11) else (AR(x,y,z) if not armor else c(0x2e3448)))
        if hang: v.box(a2,b2,14-hang//2,18,-2-hang//2,3,lambda x,y,z:CL if y==14-hang//2 and z>1 else AR(x,y,z),1)
        part(pre,'armL'+n,v); v=V(); v.box(a,b,10,13,-2,2,c(skin[1]),1); part(pre,'hand'+n,v)
    # 頭
    hd,eo,ec=face(pre,iris,False,hair[1],skin,girl=girl); hv=V(); hat=V()
    fr=FRB if style in('bun','long') else FR0
    if style!='topknot': hairmap(hv,fr,35,lambda i,y,cc,q:[hv.set(i-6,y,z,cc) for z in range(4 if y<33 else 1,6 if y<33 else 5)],T)
    for s in(-1,1): hairmap(hv,SD,35,lambda i,y,cc,q:hv.set(5 if s>0 else -6,y,5-i,cc),T)
    hairmap(hv,BK,35,lambda i,y,cc,q:[hv.set(i-6,y,z,cc) for z in range(-6,-3)],T); sh=lambda x,z,o=0:T[int(np.clip(2.6+1.1*math.sin(x*1.3+z*.5+o),1,4))]
    for y,ww,d0,d1 in((33,6,-5,5),(34,5,-6,5),(35,4,-5,4)):
        for x in range(-ww,ww):
            for z in range(d0,d1): hv.add(x,y,z,sh(x,z))
    if style=='topknot':                                           # 月代：前額剃高，髷往前折
        hv.cut(lambda x,y,z:y>32 and z>-3 and abs(x+.5)<4); hd.box(-4,4,33,34,-3,4,S[1],1)
        for z in range(-6,2): hv.box(-1,1,34 if z<-3 else 35,36,z,z+1,T[2 if z%2 else 3])
        hv.box(-1,1,34,37,-5,-4,c(0xd8d2c6))
    elif style=='bun':
        hv.ell(0,33.5,-7,3.0,2.8,2.6,lambda x,y,z:T[int(np.clip(2.6+1.3*math.sin((x+y)*1.5),1,4))],keep=False,p=2.4)
        for x in(-5,-4,3,4): hv.set(x,34,-6,GLD[2])
        for q,cc in(((5,33,-3),0xd4525a),((5,34,-3),0xe88a8a),((5,33,-2),0xe88a8a),((5,32,-3),0xf0d9b0),((6,33,-3),0xf0d9b0)): hv.set(*q,c(cc))
    elif style=='long':
        for y in range(14,28):
            ww=4 if y>16 else 2
            for x in range(-ww,ww):
                for z in(-6,-5): hv.set(x,y,z,sh(x,y))
        for x in range(-4,4): hv.set(x,20,-7,c(0xf0eeea)); hv.set(x,20,-6,c(0xdedbda))
        for x,y in((-5,19),(-4,18),(4,19),(3,18)): hv.set(x,y,-7,c(0xf0eeea))
    elif style=='band':                                            # 纏頭巾
        for x in range(-6,6):
            for z in range(-6,6):
                if (x in(-6,5) or z in(-6,5)): hv.set(x,30,z,c(0xe9e4da)); hv.set(x,31,z,c(0xe9e4da) if (x+z)%5 else c(0x35508a))
        for q in((3,32,6),(4,33,6),(2,32,6),(5,31,6),(4,30,6)): hv.set(*q,c(0xe9e4da))
    elif style=='cloth':                                           # 手拭包頭：蓋住頭髮，垂到頸後
        W=C(*WHITE)
        for (x,y,z) in list(hv.d):
            if y>=30 or (z<-3 and y>25): hv.d[(x,y,z)]=c(0x3a5a94) if y in(31,) and (x+z)%2 else W[1+((x*3+y*2+z)%5>0)+(y>33)]
        for x in range(-4,4): hv.set(x,24,-6,W[1]); hv.set(x,23,-6,W[1] if abs(x)<3 else W[0])
    elif style in('kasa','jingasa'):                               # 斗笠、陣笠：往外斜下的圓錐
        hv.cut(lambda x,y,z:y>32); ST=C(*STRAW) if style=='kasa' else C(0x121118,0x1c1b25,0x2a2a38,0x3c3d50); R=10.5 if style=='kasa' else 8.6; top=38 if style=='kasa' else 36
        for x in range(-11,11):
            for z in range(-11,11):
                r=math.hypot(x+.5,z+.5)
                if r>R: continue
                y=top-(r/R)**(.95 if style=='kasa' else 1.3)*(top-31); a=math.atan2(z+.5,x+.5); q=ST[int(np.clip(1.9+.9*math.sin(a*14)+.5*math.sin(r*2.2)-(r>R-1.2)*1.2,0,3))]
                if style=='jingasa' and z>2 and abs(x+.5)<1.6 and 4.4<r<6.6: q=GLD[2]
                for d in(0,1): hat.set(x,int(round(y))-d,z,q if d==0 else ST[0])
        for y in range(23,31):                                     # 顎繩
            for s in(-1,1): hv.set(5 if s>0 else -6,y,1,c(0xb8a274 if style=='kasa' else 0x8a2a34))
    hv.d.update(hat.d); finish(pre,hd,hv,eo,ec)
SUN=(0xe0b18c,0xc8936e,0xa2704f)                                   # 曬黑的膚色
def folk():
    person('r_',INDIGO,BLACK,(0x3a2a20,0x5c4430,0x8a6a4a),(0x2a2c38,0x363946,0x454956),obi=(0x6b5a3c,0x8a764f,0xa8925f),robe_low=9,style='kasa',shin=(0x8b8272,0xa59b88,0xbdb39f),skin=SUN,scarf=(0xb8b2a6,0xd2ccc0,0xe6e0d4))
    person('s_',(0x26365a,0x334877,0x46608f,0x5d79a6),BLACK,(0x33241c,0x55402f,0x80644a),(0x8f8576,0xa89d8c,0xbfb4a2),obi=(0x7d2b30,0x9c3a3c,0xb9504a),robe_low=5,style='cloth',girl=True,skin=SUN,apron=(0xa79f8e,0xc0b8a6,0xd6cebd),pattern=(0xb9c6dc,0x93a6c6))
    person('g_',(0x1f3f55,0x2a5570,0x3a6d8a,0x5088a4),BLACK,(0x2e2620,0x4e4034,0x7a6450),(0x8c8474,0xa49c8a,0xbab2a0),collar=0xe6e0d4,obi=(0xb9b1a0,0xd2cab8,0xe6dfd0),robe_low=10,style='band',open_=3,skin=SUN,shin=SUN)
    person('u_',(0x232a40,0x2f3853,0x3e4968,0x525f80),BLACK,(0x26222a,0x3e3843,0x625a66),(0x232a40,0x2f3853,0x3e4968),style='jingasa',armor=True,shin=(0x171a26,0x262b3d,0x3a4158),feet=(0x5a4a34,0x77643f,0x937c50,0xab9566))
    person('n_',(0x4c4034,0x5f5142,0x746452,0x8b7a65),BLACK,(0x2f2620,0x4c3e32,0x766250),(0x4a4238,0x5b5246,0x6e6455),obi=(0x23212b,0x34313f,0x4a4656),robe_low=4,hang=2,style='topknot',over=(0x232b33,0x303b45,0x404e59,0x55646f),feet=(0x8e8a88,0xb4b0ac,0xd4d0cb,0xe8e5e0))
    person('j_',(0x5b2745,0x74345a,0x8f4870,0xa86488),BLACK,(0x3a2430,0x5f3c4c,0x8c6274),(0xb0a8a4,0xc8c0bb,0xdcd5cf),obi=(0x8a6a2c,0xb08c42,0xd0ae62,0xe6cd8c),robe_low=3,hang=4,style='bun',girl=True,pattern=(0xf0c6cf,0xe8dcc0,0xd98a9c),feet=(0x8e8a88,0xb4b0ac,0xd4d0cb,0xe8e5e0))
    person('i_',WHITE,BLACK,(0x40222a,0x6e3a42,0xa06468),(0x8f1f2b,0xb02c34,0xcb4440),collar=0xb02c34,robe_low=3,hang=4,style='long',girl=True,hakama=RED_,feet=(0x8e8a88,0xb4b0ac,0xd4d0cb,0xe8e5e0))
    # 見習獵人：苔綠短衣、楓紅圍巾、綁腿，會跟著玩家出門，所以背後留給弓
    person('y_',(0x26301f,0x35432a,0x47583a,0x5c6f4b),BROWN,(0x3a2c18,0x64502c,0x9a8048),(0x3a342b,0x4a4338,0x5c5447),obi=(0x4b3a26,0x674f34,0x826646),robe_low=9,style='short',shin=(0x7d7362,0x978c78,0xb0a58f),scarf=(0x7a2a22,0x9a3a2c,0xb94f38),feet=(0x4a3a2a,0x604c37,0x776046,0x8f7658))
if __name__=='__main__':
    folk(); save('folk.json'); print({q:sum(len(a['i'])//3 for k,a in P.items() if k.startswith(q)) for q in('r_','s_','g_','u_','n_','j_','i_','y_')})
