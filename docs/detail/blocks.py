"""Street-level architectural trim and a small mixed lawn, in metres."""
from parts import *
import parts


def surround():
    # 1.76 m by 1.22 m rough opening. Local z points out of the wall.
    begin()
    stone, edge, metal, recess = 'bfb09b','ded3bf','46423e','2a292b'
    box((0,-.639,.122),(1.972,.098,.352),stone,.012)
    box((0,-.596,.158),(1.998,.031,.349),edge,.006)
    box((0,-.687,.126),(1.915,.028,.254),'786a59',.005)
    box((0,.622,.053),(1.914,.131,.18),stone,.011)
    box((0,.694,.093),(1.989,.038,.253),edge,.007)
    box((0,.559,.077),(1.732,.023,.133),recess)
    for side in [-1,1]:
        box((.879*side,0,.029),(.123,1.194,.179),stone,.009)
        box((.823*side,0,.111),(.029,1.158,.056),metal)
        box((.891*side,0,.119),(.018,1.112,.012),edge)
        box((.754*side,-.742,.112),(.137,.113,.183),'837466',.013)
        box((.754*side,-.706,.122),(.159,.041,.225),stone,.006)
        box((.632*side,.623,.142),(.012,.115,.005),'826f5c')
    export('surround')


def railing():
    # A shallow wrought-iron guard anchors to the upper jambs. All faces
    # fit inside the projection of the stone sill, clear of shop signage.
    begin()
    iron, bronze, cap = '262a33','91724e','b1946e'
    for height in [-.528,-.412,-.043,.042]:
        box((0,height,.315),(1.853,.026,.032),iron,.004)
    box((0,.063,.315),(1.865,.019,.046),bronze,.004)
    for i in range(-7,8):
        x = i*.126
        box((x,-.247,.315),(.016,.575,.014),iron)
        box((x,-.074,.315),(.024,.026,.026),bronze)
        if i%2==0:
            for j in [-1,1]:
                for k in [-1,1]:
                    box((x+j*.048,-.23+k*.074,.316),(.012,.178,.016),iron,angle=j*k*.565)
            box((x,-.23,.325),(.039,.039,.015),cap,.003,angle=.785)
    for s in (-1,1):
        for y in (.038,-.51):
            box((s*.89,y,.196),(.043,.046,.261),iron,.004)
            box((s*.89,y,.147),(.085,.09,.025),bronze,.004)
        box((s*.891,-.242,.314),(.036,.61,.036),iron,.004)
        box((s*.891,.075,.314),(.058,.041,.058),cap,.007)
    export('railing',(0.,0.,1.))


def clover():
    begin()
    rng=np.random.default_rng(1613)
    # Thin folded plantain blades plus small three-leaf clover fans. Keep
    # this occasional ground cover separate from the dense instanced blades.
    for j in range(7):
        center=np.array([rng.uniform(-.61,.61),0,rng.uniform(-.61,.61)])
        for i in range(6):
            a=i*tau/6+rng.uniform(-.4,.4)
            d=np.array([cos(a),0,sin(a)])
            r=np.array([-sin(a),0,cos(a)])*rng.uniform(.011,.02)
            length=rng.uniform(.078,.149)
            rise=rng.uniform(.074,.166)
            mid=center+d*length*.49+[0,rise*.79,0]
            tip=center+d*length+[0,rise*.84,0]
            v=[center,mid+r,mid+[0,.006,0],mid-r,tip]
            solid(v,[(0,1,2),(0,2,3),(2,1,4),(3,2,4)],rng.choice(['83ab38','659827','779831','589331']))
        for stem in range(3):
            o=center+[rng.uniform(-.09,.09),rng.uniform(.078,.136),rng.uniform(-.1,.1)]
            solid([o,o-[.002,.104,0],o+[.012,-.104,0]],[(0,1,2)],'628d22')
            for i in range(3):
                a=i*tau/3+j
                d=np.array([cos(a),.43,sin(a)])*.021
                r=np.array([-sin(a),.23,cos(a)])*.013
                solid([o,o+d*.72+r,o+d*1.25+r*.6,o+d*1.1,o+d*1.25-r*.6,o+d*.72-r],
                      [(0,1,2,3),(0,3,4,5)],'96b338' if i==1 else '79a332')
    export('clover',(2.,0,0))


def crown():
    begin()
    # Sheaths spiral around the joint of the trunk and fronds. The cut
    # bases support three small clusters of green fruit beneath the crown.
    for k in range(26):
        a=k*2.39996
        d=np.array([cos(a),0,sin(a)])
        t=np.array([-sin(a),0,cos(a)])
        p=np.array([.19,4.29+.018*k,0])
        r=.143+k*.002
        q=p+r*d
        h=q+.093*d+[0,.147,0]
        solid([q-.084*t,q+.084*t,h+.089*t,h-.089*t,
               p-.065*t,p+.065*t,h+.072*t-d*.036,h-.072*t-d*.036],
              [(0,1,2,3),(4,7,6,5),(0,4,5,1),(3,2,6,7),(1,5,6,2),(0,3,7,4)],
              ['816042','5e552a','9b814b','967838'][k%4],.009)
    for k in range(12):
        a=(k//4)*tau/3+(k%4)*.36
        at=(.19+.304*cos(a),4.474-.071*(k%3),.304*sin(a))
        c=['a9ae3c','828731','99863c'][k%3]
        lathe([(-.079,0,''),(-.056,.062,c),(.0,.084,c),(.061,.056,c),(.092,.0,c)],8,at,'z')
    # Old leaf ribs break up the join at the base of the green canopy.
    rng=np.random.default_rng(819)
    for k in range(13):
        a=k*2.39996
        d=np.array([cos(a),0,sin(a)])
        t=np.array([-sin(a),0,cos(a)])
        o=np.array([.19,4.52,0])+.19*d
        reach=rng.uniform(.31,.68)
        low=rng.uniform(.41,.87)
        last=o
        for j in range(1,5):
            f=j/4
            q=o+reach*d*(1.-(1.-f)**2)-[0,low*f*f,0]
            solid([last-.028*t,last+.028*t,q+.028*t,q-.028*t],[(0,1,2,3)],'906932')
            if j>1:
                for side in [-1,1]:
                    tip=q+t*side*rng.uniform(.1,.26)-[0,rng.uniform(.16,.33),0]
                    solid([last,q,tip,tip+.023*t],[(0,1,2,3)],rng.choice(['ad873d','735734','7f723a']))
            last=q
    export('crown',(0.,3.,0.))


if __name__=='__main__':
    surround()
    railing()
    clover()
    crown()
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Boulevard.blend'),compress=True)
