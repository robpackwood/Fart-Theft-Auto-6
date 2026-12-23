"""Gilt frames with relief travel posters, airline model and hand luggage."""
from displays import *
from vendor import houseplant,BRICK,COBALT,COGNAC,CANE,PAPER,PINE,BARS

CORAL='e17747'
SKY='46869a'
NAVY='193147'
CLOUD='ffe5b1'
SEA='176a80'
MINT='7fbfba'
BROWN='5a2b1a'

def poster(x,y,z,k):
    block('Frame',x,y,z,1.095,1.303,.077,NAVY,WOOD,.014)
    block('Gilt',x,y,z+.036,1.067,1.27,.021,GOLD,METAL)
    block('Mat',x,y,z+.044,1.034,1.235,.023,PAPER)
    block('Silkscreen',x,y,z+.057,.956,1.147,.008,(SKY,CORAL,'385659')[k])
    bead('Sun',x+.181,y+.283,z+.064,(.147,.147,.005),'ffeea9')
    for i in range(4):
        block('Cloud',x-.188+i*.043,y+.21+i*.057,z+.071,.302-.03*i,.016,.007,CLOUD)
    def cutout(name,shape,depth,dye):
        poly(name,[(x+u,y+v,z+depth) for u,v in shape],dye,0,.004)
    cutout('Hills',[(-.478,-.253),(-.478,.041),(-.338,.165),(-.241,.113),
        (-.138,.206),(.029,.045),(.312,.204),(.478,.077),(.478,-.253)],.074,'589a99' if k!=1 else 'a04c34')
    block('Sea',x,y-.286,z+.08,.956,.571,.007,(SEA,'283951','2f8292')[k])
    if k==0:
        cutout('Sail',[(-.27,-.122),(-.021,.259),(-.021,-.122)],.092,PAPER)
        cutout('Genoa',[(.017,-.122),(.016,.184),(.248,-.122)],.092,CORAL)
        cutout('Yacht',[(-.33,-.145),(.276,-.145),(.213,-.236),(-.241,-.236)],.095,NAVY)
        rail((x-.009,y+.278,z+.093),(x-.009,y-.177,z+.093),.006,PAPER)
    if k==1:
        for i in range(12):
            u=x+(i-5.5)*.078
            high=.21+rnd.random()*.266
            block('Hotel',u,y-.196+.5*high,z+.088,.076,high,.015,NAVY if i%2 else '314251')
            for j in range(int(high/.049)):
                block('Ledge',u,y-.183+j*.049,z+.098,.055,.013,.008,'e99849' if j%3 else CLOUD)
    if k==2:
        cutout('Mountain',[(-.43,-.083),(-.132,.345),(.106,.026),(.243,.123),(.472,-.083)],.093,NAVY)
        cutout('Snow',[(-.265,.154),(-.132,.345),(-.022,.197),(-.084,.204),(-.134,.161),(-.158,.203)],.1,WHITE)
    for i in range(4):
        block('Water',x-.084*sin(i*5.),y-.271-i*.043,z+.106,.62-.099*i,.008,.009,MINT)
    block('Shore',x,y-.514,z+.118,.952,.116,.013,NAVY)
    block('Trim',x,y-.509,z+.128,.681,.016,.011,CLOUD)

def jet(x,y,z):
    first=len(kit.group.objects)
    def hull(u,v):
        t=u*tau
        q=v*1.49-.752
        width=.089*min(1.,(v/.143)**.521,((1.-v)/.339)**.66)
        return (x+q,y+.062*v**6+width*cos(t),z+width*sin(t))
    grid('Aluminium fuselage',hull,48,60,WHITE,2,.002)
    for s in (-1.,1.):
        poly('Swept wing',[(x+dx,y+dy,z+s*d) for dx,dy,d in [(-.194,-.037,.026),(.115,-.034,.027),(.359,.081,.647),(.284,.081,.657)]],STEEL,METAL,.018)
        poly('Tailplane',[(x+dx,y+.053,z+s*d) for dx,d in [(.48,.011),(.675,.011),(.777,.236),(.711,.239)]],STEEL,METAL,.012)
        poly('Winglet',[(x+.28,y+.082,z+s*.647),(x+.361,y+.082,z+s*.647),
            (x+.397,y+.157,z+s*.662),(x+.358,y+.157,z+s*.662)],BRICK,2)
        for i in range(19):
            u=.15+.032*i
            dx,dy,d=hull(.204*s,u)
            bead('Port',dx,dy,d,(.012,.014,.008),NAVY,2)
        curve('Cheatline',[(a,b,c+s*.001) for a,b,c in
              (hull(.274*s,k/49) for k in range(2,47))],.009,BRICK,2)
        p=lathe('Turbofan',0,0,0,[(0,.052),(.013,.063),(.124,.062),(.203,.044)],BRICK,2)
        p.location=(x-.166,-z-s*.247,y-.084)
        p.rotation_euler.y=pi*.5
        bead('Intake',x-.166,y-.084,z+s*.247,(.003,.046,.046),INK,2)
        block('Pylon',x-.035,y-.037,z+s*.247,.086,.098,.013,STEEL,METAL)
    poly('Tail fin',[(x+dx,y+dy,z) for dx,dy in ((.384,.064),(.648,.298),(.737,.298),(.693,.046))],BRICK,2,.024)
    bead('Emblem',x+.636,y+.195,z,(.043,.042,.018),WHITE,2)
    bead('Windshield',x-.646,y+.033,z,(.031,.024,.066),NAVY,2)
    turn_group(first,x,z,-.324)
    rail((x,y-.016,z),(x,.916,z),.012,BARS)
    lathe('Stand',x,.858,z,[(0,.184),(.012,.184),(.033,.135),(.04,.063),(.072,.037)],TEAK,WOOD)

def suitcase(x,y,z,tint,scale,theta):
    first=len(kit.group.objects)
    u=scale
    h=.368*u
    block('Leather case',x,y+.5*h,z,.581*u,h,.208*u,tint,2,.044*u)
    block('Beading',x,y+.5*h,z+.043*u,.593*u,h+.008,.013,COGNAC,2,.006)
    for sign in (-1,1):
        dx=x+sign*.178*u
        block('Belt',dx,y+.5*h,z,.039*u,h+.009,.218*u,BROWN,2,.018)
        block('Buckle',dx,y+.71*h,z+.113*u,.053*u,.042*u,.008,GOLD,METAL,.005)
        block('Lock',x+sign*.124*u,y+h+.004,z+.056*u,.041*u,.013,.034,GOLD,METAL)
        for j in (.045,.95):
            block('Corner',x+.253*sign*u,y+j*h,z,.074*u,.054*u,.219*u,COGNAC,2,.023)
    curve('Handle',[(x+dx*u,y+h+dy*u,z) for dx,dy in [(-.075,0),(-.075,.044),(-.064,.057),
        (.064,.057),(.075,.044),(.075,0)]],.011*u,BROWN,2)
    turn_group(first,x,z,theta)

def travel():
    shell('Airline',14,'457984')
    for i in range(3):poster((i-1)*1.21,1.662,-1.421,i)
    w.plane=1
    counter(.829,.743)
    jet(-.556,1.208,.804)
    suitcase(.791,.86,.558,COGNAC,1.314,-.139)
    suitcase(1.133,.86,.959,PINE,1.029,.173)
    suitcase(.461,.86,.982,'b76e3d',.823,-.127)
    houseplant(-1.58,.858,.562,1.469,PINE)
    for x in (-1.185,0.,1.185):pendant(x,1.977,.798,'284e56',.872)
    area(.4,1.999,2.513,25.,1.109,.637,(1.,.938,.871),(-.23,1.191,.741))

if __name__=='__main__':shoot({14:travel})
