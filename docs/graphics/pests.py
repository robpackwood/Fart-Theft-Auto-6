"""Pest in Peace. Floor at zero, the head leads along negative Z.
Surface IDs also identify the two leg tripods and the feeler roots.
"""
from containers import *
from math import hypot
WALNUT='53211a'
BODY='27151b'
AMBER='ad5622'
CARAMEL='853618'
CHITIN='412421'

def insect(lod,queen):
    w=Prop("Queen" if queen else "Roach",lod)
    n=([8,12,20] if queen else [6,8,12])[lod]
    wire=[4,5,6][lod]
    w.oval('Abdomen', (0,.061,.04), (.094,.038,.169),BODY,0,n=n)
    w.oval('Head', (0,.071,-.144), (.064,.051,.066),CHITIN,0,n=n)
    w.oval('Pronotum', (0,.095,-.093),(.093,.048,.081),'db8b3c',0,n=n+2)
    w.oval('Shield', (0,.102,-.091),(.081,.045,.074),WALNUT,0,n=n+2)
    for side in [-1,1]:
        def flip(p):return (p[0]*side,p[1],p[2])
        def points(seq):return [flip(p) for p in seq]
        w.oval('Compound eye',flip((.048,.096,-.174)),(.019,.022,.027),'170f15',4,n=n)
        if lod:
            w.oval('Eye catchlight',flip((.056,.108,-.192)),(.006,.006,.005),'e3b282',4,n=6)
        if queen or lod==2:
            w.tube('Palp',points([(.021,.064,-.195),(.061,.053,-.212),(.068,.051,-.238)]),
                   [.009,.006,.003],AMBER,0,n=wire)
        w.tube('Cerci',points([(.051,.055,.17),(.075,.064,.203),(.092,.059,.24)]),
               [.012,.008,.001],CARAMEL,0,n=wire)
        # Each folded forewing narrows to a rounded point at the tail.
        back=[(-.059,.037,.055,.102,.026),(-.022,.046,.058,.094,.036),
              (.047,.053,.055,.089,.045),(.103,.052,.05,.086,.04),
              (.164,.039,.039,.075,.029),(.205,.021,.019,.065,.014),(.213,.009,.004,.064,.004)]
        def wing(z,x,r,y,h,t):
            return flip((x+r*cos(t),y+h*sin(t)-.018*cos(t)+.003*side,z))
        rows=[[wing(*p,tau*i/n) for i in range(n)] for p in back]
        shell='c04716' if queen else '913715'
        w.loft('Forewing',rows,shell,5,shade=lambda p:mix(rgb(shell),rgb('451915'),.79*smooth(.014,.109,abs(p[0]))))
        if lod:
            for j in range((2 if lod==1 else 5) if queen else lod):
                t=pi*(.31+.117*j)
                w.tube('Wing vein',[wing(*p,t) for p in back[:-1]],.0015,'cd7934',5,n=4)
            for j in range(4):
                z=.002+.034*j
                w.tube('Abdominal band',points([(.081,.063,z-.005),(.1-.002*j,.073,z),(.078,.055,z+.012)]),
                       [.005,.004,.002],'c07036',0,n=4)
        feeler=points([(.026,.082,-.182),(.043,.112,-.212),(.071,.151,-.258),(.127,.176,-.318),
                        (.209,.155,-.385),(.249,.111,-.424)])
        path=samples(feeler,lod+1)
        w.tube('Antenna',path,np.linspace(.0065,.0011,len(path)),CHITIN,3,n=wire)
        for pair in range(3):
            gait=1 if (pair!=1)==(side==1) else 2
            z=(pair-1)*.085
            knee=(.14+.008*pair,.088+.006*pair,z*1.41+.015)
            heel=(.183+.012*pair,.018,z*2.11+.028)
            toe=(.206+.014*pair,.006,z*2.31+.035)
            w.tube('Femur and tibia',points([(.042,.063,z),(.097,.072,z*1.21),knee,
              heel,toe,(toe[0]+.013,.004,toe[2]+.006)]),[.015,.012,.009,.006,.004,.0015],CHITIN,gait,n=wire)
            if lod:
                w.oval('Joint',flip(knee),(.011,.01,.012),AMBER,gait,n=6)
            if lod==2 or queen and lod:
                for k in range(3):
                    p=Vector(knee).lerp(Vector(heel),.33+.18*k)
                    w.tube('Tibial spur',points([p,p+Vector((.017,-.006,.005))]),[.003,.0007],AMBER,gait,n=4)
    if queen:coronet(w,lod)
    w.export()

def coronet(w,lod):
    # Hollow spun band with folded lips. The open back is visible from
    # above, and the dark inner edge separates the points on the porch.
    base=Vector((0,0,-.099))
    gold='dd953b'
    bright='ffdb8a'
    outline=[(.13,.054),(.147,.068),(.15,.073),(.156,.073),(.158,.069),
             (.179,.071),(.181,.075),(.186,.075),(.188,.071),(.188,.066),
             (.183,.064),(.147,.061),(.131,.049)]
    if not lod:outline=[outline[i] for i in (0,2,7,9,12)]
    w.lathe('Rolled brass',outline,gold,6,base,sides=[14,28,56][lod],loop=True,
            shade=lambda p:mix(rgb('5b280e'),rgb(gold),smooth(.061,.071,hypot(p[0],p[2]+.099))))
    if lod:
        for y,r in [(.154,.073),(.184,.074)]:
            w.tube('Lip',ring(base+Vector((0,y,0)),(r,0,0),(0,0,r),14*(lod+1)),
                   .0023,bright,6,loop=True,ref=(0,1,0),n=4+lod)
    up=Vector((0,1,0))
    for i in range(7):
        a=tau*i/7-pi*.5
        side=Vector((cos(a),0,sin(a)))
        along=side.cross(up)
        def seat(r,h):return base+side*r+up*h
        height=.249-.014*(i%2)
        def cusp(r,y,width,depth):
            return ring(seat(r,y),side*depth,along*width,6+2*lod)
        w.loft('Fleuron',[cusp(.068,.18,.032,.004),cusp(.07,.19,.031,.006),
               cusp(.078,.211,.015,.005),cusp(.085,height-.007,.007,.004)],gold,6)
        w.lathe('Cut garnet',[(-.012,.002),(-.002,.012),(.003,.012),(.012,.006)],
                'ac1024',7,seat(.085,height),sides=6+2*lod,flat=True)
        if not lod:continue
        w.lathe('Crown setting',[(.0,.004),(.006,.011),(.008,.011)],bright,6,
                seat(.085,height-.014),sides=8)
        w.tube('Keel',[seat(.076,.184),seat(.083,.211),seat(.089,height-.009)],
               [.0029,.002,.0013],bright,6,n=5)
        w.lathe('Bezel',[(.068,.012),(.072,.0115),(.074,.01)],bright,6,
                seat(0,.169),axis=side,sides=10)
        w.lathe('Tourmaline',[(.072,.009),(.076,.009),(.08,.004)],
                '0e6664' if i%2 else '871529',7,seat(0,.169),axis=side,sides=8,flat=True)
        if lod==2:
            for s in [-1,1]:
                r=side*cos(.27)+along*s*sin(.27)
                p=base+.071*r+.169*up
                w.oval('Seed pearl',p,(.004,.004,.004),'ffedc6',4,n=6)
                w.tube('Chased rim',[seat(.075,.187)+s*.028*along,
                       seat(.081,.21)+s*.015*along,seat(.088,height-.01)+s*.006*along],
                       [.002,.0018,.0011],bright,6,n=4)
    for (color,slot),mat in w.materials.items():
        mat.metallic=.87 if slot==6 else .0
        if slot in (6,7):mat.roughness=.25 if slot==6 else .13

def bait(lod):
    w=Prop('Bait',lod)
    n=[16,32,56][lod]
    w.lathe('Enamel trap tray',[(0,.177),(.005,.191),(.014,.219),(.022,.245),(.033,.252),
            (.037,.246),(.027,.224),(.016,.188),(.016,.006)],'fff1d1',10,sides=n)
    w.bead('Teal rim',(0,.035,0),.25,.005,'08636a',4)
    for i in range(2):
        x,y,z=i*.027-.017,.018+.034*i,.011-.02*i
        w.lathe('Toasted waffle',[(0,.151),(.006,.167),(.031,.167),(.033,.159)],'b86a27',9,(x,y,z),sides=n)
        if i==0:continue
        for k in range(-4,5):
            a=.034*k
            b=sqrt(.155**2-a*a)
            for swap in range(2):
                path=[(x+a,y+.033,z+s*b) if swap else (x+s*b,y+.033,z+a) for s in [-1,1]]
                w.tube('Golden lattice',path,.0056,'ffba4e',9,n=5+lod)
    w.slab('Butter pat',[(.089,.081,.071,.005),(.104,.076,.068,.008),(.108,.07,.064,.009)],'ffdc4a',10,axis='y')
    if lod:
        for k in range(4):
            t=1.39*k
            p=(.095*cos(t),.09,.095*sin(t))
            w.oval('Syrup',p,(.036,.003,.024),'852c0f',10,n=10)
    w.export()

if __name__=='__main__':
    for lod in range(3):
        insect(lod,False)
        insect(lod,True)
        bait(lod)
