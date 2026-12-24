"""Twenty-five sidewalk specials on interchangeable steel worktops.

Run after cart.py. Dish positions are relative to the centre of the tray.
The editable source keeps the food in a 5x5 layout, one collection per dish.
"""
from math import sin, cos, tau, pi
from random import Random

import bpy
import json
from sculpt import source, out, rgb, mix
from cart import Machine, X, Y, Z, METAL, EDGE, INK, JOINT, BARE, DARK, CHROME, PAPER, FOOD, CARD

BROWN, TOAST, CRUST, BREAD = '6c3521','b26025','da8c3d','f2c47d'
PEPPER, TOMATO, CHEESE, LEAF = '8b331e','c8341b','ffbc38','6e9e32'
BEAN, RICE, BAMBOO = '463933','f3e7cb','ca985a'
MENU = ['Hot dog','Pork bun','Nachos','Popcorn','Baked potato','Pretzel','Falafel',
        'Pizza slice','Shrimp roll','Kebab','Gyro','Street corn','Jerk wings','Samosa',
        'Churros','Pierogi','Dumplings','Sushi','Egg muffin','Hummus','Onion rings',
        'Plantain chips','Waffle','Rice bowl','Grilled cheese']


def equipment(w, mode):
    w.plate('Steel well',(0,-.06,0),(.776,.12,.536),METAL,BARE,.017,segments=2)
    w.plate('Hotplate',(0,-.008,0),(.744,.015,.509),JOINT,DARK,.006)
    if not w.lod:
        return
    for s in [-1,1]:
        w.plate('Heat shield',(s*.378,.014,0),(.018,.061,.523),EDGE,CHROME,.005)
        w.plate('Rolled edge',(0,-.004,.256*s),(.737,.018,.014),EDGE,CHROME,.004)
        for y in [-.093,-.04]:
            w.rivet((.355*s,y,.268),.008,Z)
    for j in range(3):
        x=(j-1)*.186
        w.flange('Temperature dial',(x,-.066,-.277),.038,.034,INK,DARK,Z,12)
        w.plate('Dial marker',(x,-.052,-.297),(.005,.022,.002),CARD,PAPER)
        w.plate('Power LED',(x+.055,-.066,-.269),(.015,.008,.004),'e04717',PAPER)
    if mode=='grill':
        for i in range(14):
            w.flange('Steel roller',(0,-.003,(i-6.5)*.035),.74,.0155,METAL,CHROME,X,8)
    elif mode=='steamer':
        for x in [-.171,.171]:
            w.lathe('Cane basket',[(-.006,.144),(.006,.16),(.104,.16),(.104,.151),(.038,.151),(.038,.013)],
                    BAMBOO,FOOD,(x,0,0),Y,22)
            for y in [.011,.026,.087,.105]:
                w.bead('Bamboo rim',(x,y,0),.157,.0065,BREAD,FOOD,Y,24,5)
            for i in range(-4,5):
                w.plate('Cane strip',(x+.03*i,.039,0),(.023,.005,.29-.015*abs(i)),BREAD,FOOD)
    elif mode=='slate':
        w.plate('Chopping board',(0,.009,0),(.684,.018,.444),BAMBOO,FOOD,.006)
        for i in range(-3,4):
            w.plate('Maple strip',(0,.018,i*.06),(.674,.002,.029),BREAD,FOOD)
    else:
        w.plate('Parchment liner',(0,.004,0),(.691,.009,.467),'e5cba0',PAPER,.004)
        for s in [-1,1]:
            w.plate('Folded edge',(0,.019,.232*s),(.697,.029,.006),CARD,PAPER,.001,s*.275,X)


def dollop(w,p,r,c,n=8):
    w.oval('Garnish',p,(r,r*.68,r*.93),c,FOOD,n)


def roll(w,x,z,len_z,r,c,y,turn=0):
    start=len(w.parts)
    def browned(p):
        f=min(1.,max(0.,.4+.6*(p[1]-y)/r))
        return mix(rgb(c),rgb('6d2717' if c==PEPPER else TOAST),.47*f**3)
    w.lathe('Toasted roll',[(t*len_z,r*h) for t,h in [(-.5,.18),(-.48,.72),(-.39,1),(.36,1),(.475,.74),(.5,.15)]],
            c,FOOD,(x,y,z),Z,10,shade=browned)
    if turn:
        w.move(start,axis=Y,angle=turn,pivot=(x,y,z))


def sausage(w):
    for i in range(-2,3):
        x=i*.123
        z=.042*sin(3.4*i+1.1)
        roll(w,x,z,.338,.037,PEPPER,.049)
        for j in range(-3,4):
            a=z+j*.039
            w.pipe('Grill marks',[(x-.026,.074,a-.004),(x,.085,a),(x+.026,.074,a+.004)],
                   .0036,'451d0c',FOOD,2,n=5)


def bao(w,pierogi=False,dumpling=False):
    for x in [-.171,.171]:
        for k in range(3):
            a=k*tau/3
            u,v=x+cos(a)*.077,sin(a)*.077
            start=len(w.parts)
            if pierogi or dumpling:
                w.oval('Pleated pocket',(u,.074,v),(.076,.05,.041),BREAD if pierogi else RICE,FOOD,10)
                for j in range(-4,5):
                    w.oval('Pinch',(u+.014*j,.12-.0017*j*j,v),(.009,.013,.009),BREAD if pierogi else CARD,FOOD,6)
            else:
                w.lathe('Steamed bun',[(.039,.049),(.063,.066),(.091,.067),(.124,.046),(.139,.017)],RICE,FOOD,(u,0,v),Y,14)
                for t in w.loop(8):
                    w.pipe('Crimp',[(u+cos(t)*r,h,v+sin(t)*r) for r,h in [(.053,.107),(.036,.127),(.007,.137)]],
                           .0075,CARD,FOOD,2,n=5)
            w.move(start,axis=Y,angle=pi*.5-a,pivot=(u,0,v))


def triangle(w,x,y,z,r,h,c,turn=0.,tilt=0.,ratio=1.):
    k=len(w.parts)
    rows=[[(x-r,y+d,z+r*ratio*.7),(x+r,y+d,z+r*ratio*.7),(x,y+d,z-r*ratio*1.24)] for d in [0.,h]]
    w.loft('Wedge',rows,c,FOOD,flat=True)
    w.move(k,axis=X,angle=tilt,pivot=(x,y,z))
    w.move(k,axis=Y,angle=turn,pivot=(x,y,z))


def nachos(w,rng,plantain):
    for j in range(45):
        x,z=rng.uniform(-.262,.262),rng.uniform(-.155,.155)
        h=.027+.015*(j//9)
        c=rng.choice((BREAD,CRUST,'e5ab36','e7b954'))
        a=rng.random()*tau
        if plantain:
            k=len(w.parts)
            w.oval('Plantain crisp',(x,h,z),(.029,.008,.061),c,FOOD,8)
            w.move(k,axis=X,angle=rng.uniform(-.47,.47),pivot=(x,h,z))
            w.move(k,axis=Y,angle=a,pivot=(x,h,z))
        else:
            triangle(w,x,h,z,.061,.006,c,a,rng.uniform(-.42,.42))
    if not plantain:
        for i in range(34):
            dollop(w,(rng.uniform(-.209,.209),.096,rng.uniform(-.128,.128)),
                   rng.uniform(.009,.022),rng.choice((TOMATO,LEAF,CHEESE,BEAN)),6)
        w.oval('Guacamole',(-.014,.104,0),(.128,.033,.096),'789f38',FOOD,12)
        for i in range(24):
            a=rng.random()*tau
            r=rng.uniform(.01,.099)
            p=(r*cos(a)-.013,.141-.23*r,r*sin(a)*.8)
            dollop(w,p,rng.uniform(.013,.026),rng.choice(('aec64a','7a9f33','8baa34','a3b438')),6)
        for i in range(8):
            dollop(w,(rng.uniform(-.071,.065),.143,rng.uniform(-.052,.052)),.009,
                   rng.choice((TOMATO,LEAF,CARD)),5)


def corn(w,rng,popped):
    for i in range(-1,2):
        x=i*.207
        if popped:
            w.lathe('Kraft tub',[(.01,.071),(.167,.094),(.174,.094),(.176,.087),(.144,.086)],
                    'ba4325',FOOD,(x,0,0),Y,14)
            for y in [.045,.056,.151,.165]:
                w.bead('Printed border',(x,y,0),.071+.14*(y-.01),.004,CARD,PAPER,Y,14,4)
            for j in range(27):
                a=tau*rng.random()
                r=rng.random()**.5*.075
                dollop(w,(x+r*cos(a),.173+.043*(1-r/.075)+rng.uniform(-.01,.02),r*sin(a)),
                       .026,rng.choice((RICE,'ffffd8','e8bc58')),6)
        else:
            roll(w,x,0,.315,.052,CHEESE,.065)
            w.flange('Skewer',(x,.065,0),.428,.005,BAMBOO,FOOD,Z,6)
            for j in range(-6,7):
                w.bead('Kernel row',(x,.065,j*.021),.05,.009,
                       'efbe40' if j%4 else 'cc872a',FOOD,Z,10,4)
            for j in range(21):
                dollop(w,(x+rng.uniform(-.033,.033),.121,rng.uniform(-.134,.134)),.009,
                       rng.choice((CARD,LEAF,BROWN)),5)


def potato(w,rng):
    for j in range(-1,2):
        x=j*.215
        w.oval('Jacket',(x,.075,0),(.094,.084,.139),TOAST,FOOD,12)
        w.oval('Split',(x,.137,0),(.056,.036,.107),BREAD,FOOD,10)
        dollop(w,(x,.174,0),.04,RICE)
        for k in range(23):
            dollop(w,(x+rng.uniform(-.052,.052),.164,rng.uniform(-.071,.071)),.011,
                   rng.choice((LEAF,PEPPER,CHEESE)),5)


def knots(w,rng):
    for i in [-1,1]:
        for s in [-1,1]:
            x,z=i*.161,s*.113
            points=[(-.072,.067),(.03,.015),(.105,-.014),(.108,-.053),(.068,-.074),
                    (.0,-.039),(-.068,-.074),(-.108,-.053),(-.105,-.014),(-.03,.015),(.072,.067),
                    (.039,.075),(-.048,.074),(-.072,.067)]
            w.pipe('Twisted pretzel',[(x+u,.037+(.03 if k in (1,5,10) else .0),z+v) for k,(u,v) in enumerate(points)],
                   .021,TOAST,FOOD,3,n=7)
            for j in range(8):
                u,v=rng.choice(points[2:9])
                w.plate('Coarse salt',(x+u+rng.random()*.012,.057,z+v),(.005,.005,.005),CARD,PAPER,0,rng.random())

def slices(w,cheese=False,samosa=False):
    for i in [-1,1]:
        for j in [-1,1]:
            x,z=.167*i,.104*j
            first=len(w.parts)
            if samosa:
                w.loft('Fried pastry',[[(-r,y,.071),(r,y,.067),(.0,y,-r)] for r,y in [(.108,.01),(.084,.067),(.019,.122)]],
                       CRUST,FOOD,flat=True)
            elif cheese:
                for h,c in [(.012,TOAST),(.034,CHEESE),(.047,CRUST)]:
                    triangle(w,0,h,0,.133,.021 if h!=.034 else .013,c,ratio=.66)
                for k in range(4):
                    w.plate('Press mark',(.0,.069,(k-1.5)*.027),(.09+.042*k,.002,.006),BROWN,FOOD)
            else:
                triangle(w,0,.013,0,.127,.014,CRUST,ratio=.67)
                triangle(w,0,.027,0,.117,.011,'edb44b',ratio=.67)
                roll(w,0,.057,.248,.019,CRUST,.038,pi*.5)
                for u,v in [(-.061,.01),(.052,-.003),(.0,-.048)]:
                    w.flange('Pepperoni',(u,.04,v),.006,.021,PEPPER,FOOD,Y,9)
                for u in [-.023,.028]:
                    dollop(w,(u,.042,.005),.011,LEAF,6)
            w.move(first,(x,0,z),Y,pi if j<0 else 0.)


def wraps(w,rng,shrimp):
    for i in range(-1,2):
        x=i*.207
        for s in [-1,1]:
            roll(w,x+s*.043,0,.32,.046,BREAD if shrimp else RICE,.061)
        for j in range(24):
            dollop(w,(x+rng.uniform(-.036,.036),.099,rng.uniform(-.128,.128)),.021,rng.choice((LEAF,TOMATO,RICE)),6)
        for j in range(-2,3):
            z=j*.05
            if shrimp:
                w.pipe('Grilled shrimp',[(x+.026*cos(a),.127,z+.013*sin(a)) for a in [0,1,2,3,4,5]],
                       [.01,.014,.015,.013,.012,.007],'ea8b5d',FOOD,1,n=6)
            else:
                w.plate('Sliced lamb',(x,.123,z),(.052,.023,.045),BROWN,FOOD,.009,j*.7)


def skewers(w,rng,wings):
    for j in range(-2,3):
        x=j*.133
        if wings:
            for z in (-.093,.093):
                roll(w,x,z,.171,.04,'793516',.055,rng.uniform(-.19,.19))
                dollop(w,(x,.092,z-.023),.046,'9e4519')
                dollop(w,(x,.058,z+.066),.021,CARD)
        else:
            w.flange('Skewer',(x,.062,.01),.465,.004,BAMBOO,FOOD,Z,5)
            for i in range(-3,4):
                c=rng.choice((LEAF,TOMATO,RICE)) if i%2 else rng.choice((PEPPER,BROWN,TOAST))
                w.plate('Marinated kebab',(x,.061,i*.048),(.086,.079,.049),c,FOOD,.022,rng.random(),Z)


def fried(w,rng,rings=False):
    for j in range(-2,3):
        for i in range(-1,2):
            x,z=j*.129+rng.uniform(-.009,.009),i*.14+rng.uniform(-.012,.012)
            if rings:
                w.bead('Battered ring',(x,.032,z),rng.uniform(.038,.052),.017,CRUST,FOOD,
                       (rng.uniform(-.32,.32),1,.07),12,6)
            else:
                dollop(w,(x,.049,z),.052,rng.choice(('8d5226','99602b','af6c2e')),9)
                for k in range(6):
                    dollop(w,(x+rng.uniform(-.034,.034),.079,z+rng.uniform(-.026,.026)),.008,
                           rng.choice((LEAF,BROWN)),5)


def churros(w):
    for i in range(8):
        x=(i-3.5)*.082
        roll(w,x,0,.391,.029,TOAST,.038)
        for a in range(5):
            w.flange('Piped ridge',(x+.024*cos(a*.72),.037+.024*sin(a*.72),0),
                     .374,.008,CRUST,FOOD,Z,5)


def maki(w):
    for i in range(-2,3):
        for j in range(-1,2):
            x,z=i*.126,j*.136
            w.flange('Nori',(x,.057,z),.077,.053,'233429',FOOD,Y,14)
            w.flange('Rice',(x,.095,z),.008,.048,RICE,FOOD,Y,12)
            w.flange('Salmon',(x-.006,.1,z),.005,.021,'e9885f',FOOD,Y,8)
            dollop(w,(x+.017,.101,z),.012,'a5b445',6)


def muffins(w):
    for i in [-1,0,1]:
        for j in [-1,1]:
            x,z=i*.215,j*.111
            for h,r,c in [(.036,.092,BREAD),(.062,.096,BROWN),(.083,.088,RICE),(.114,.093,CRUST)]:
                w.flange('Muffin stack',(x,h,z),.037,r,c,FOOD,Y,14)
            w.plate('Melting cheese',(x,.071,z),(.149,.008,.152),CHEESE,FOOD,.003,.35)
            w.oval('Toasted crown',(x,.128,z),(.089,.021,.089),BREAD,FOOD,10)


def bowls(w,rng,rice):
    for i in [-1,1]:
        x=i*.166
        w.lathe('Bowl',[(.008,.091),(.071,.142),(.112,.153),(.121,.149),(.116,.141),(.076,.132)],
                'efe0bf',FOOD,(x,0,0),Y,22)
        w.oval('Rice' if rice else 'Hummus',(x,.097,0),(.144,.04,.144),RICE if rice else BREAD,FOOD,16)
        if not rice:
            w.bead('Olive oil',(x,.123,0),.084,.009,'c18a2b',FOOD,Y,19,4)
        for j in range(42 if rice else 15):
            a=tau*rng.random()
            r=rng.random()**.5*(.108 if rice else .057)
            col=rng.choice((TOMATO,LEAF,BEAN,BROWN) if rice else (LEAF,'c68e45'))
            dollop(w,(x+r*sin(a),.141-.21*r,r*cos(a)),.016,col,6)


def waffles(w):
    for i in [-1,1]:
        x=i*.164
        w.plate('Waffle',(x,.035,0),(.26,.051,.271),TOAST,FOOD,.014)
        for j in range(-3,4):
            w.plate('Waffle rib',(x+j*.04,.064,0),(.009,.013,.257),CRUST,FOOD,.003)
            w.plate('Waffle rib',(x,.063,j*.04),(.256,.013,.009),CRUST,FOOD,.003)
        w.plate('Butter',(x,.079,.013),(.067,.019,.067),'ffe39f',FOOD,.005,.47)


def kitchens():
    (out/'Specials.json').write_text(json.dumps(MENU))
    for lod in (0,2):
        w=Machine('SidewalkSpecials',lod)
        for i,dish in enumerate(MENU):
            rng=Random(1007+i)
            w.name='Special%02d'%i
            w.parts=[]
            steamer=i in (1,15,16)
            grill=i in (0,9,11,12)
            equipment(w,'steamer' if steamer else 'grill' if grill else 'slate' if i==17 else 'tray')
            if not lod:
                if steamer:
                    for x in [-.171,.171]:
                        w.flange('Steamer',(x,.055,0),.112,.159,BAMBOO,FOOD,Y,9)
                elif i==3:
                    for x in [-.207,0,.207]:
                        w.flange('Cup',(x,.09,0),.175,.087,'b94a2e',FOOD,Y,6)
                else:
                    w.plate('Tray insert',(0,.022,0),(.619,.048,.366),PEPPER if grill else BREAD,FOOD)
            elif i==0: sausage(w)
            elif steamer: bao(w,i==15,i==16)
            elif i in (2,21): nachos(w,rng,i==21)
            elif i in (3,11): corn(w,rng,i==3)
            elif i==4: potato(w,rng)
            elif i==5: knots(w,rng)
            elif i in (6,20): fried(w,rng,i==20)
            elif i in (7,13,24): slices(w,i==24,i==13)
            elif i in (8,10): wraps(w,rng,i==8)
            elif i in (9,12): skewers(w,rng,i==12)
            elif i==14: churros(w)
            elif i==17: maki(w)
            elif i==18: muffins(w)
            elif i in (19,23): bowls(w,rng,i==23)
            elif i==22: waffles(w)
            else: raise ValueError(dish)
            w.move(0,(-.141,1.2315,.033))
            w.contact(.087,.52)
            # Export only this worktop in local coordinates. Save the full
            # Blender source once after organising the 25 collections.
            w.lod=1 if lod else 0
            w.export()
            w.lod=lod
            if lod:
                coll=bpy.data.collections.new('%02d %s'%(i,dish))
                bpy.context.scene.collection.children.link(coll)
                for ob,_,_ in w.parts:
                    bpy.context.collection.objects.unlink(ob)
                    coll.objects.link(ob)
                    ob.location=(i%5,i//5*.76,0.)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(source/'SidewalkSpecials.blend'),compress=True)


if __name__=='__main__':
    kitchens()
