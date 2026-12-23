"""The deli's sign painter, bent tubing and lunch counter. All dimensions in metres."""
from math import pi, tau, sin, cos, sqrt
from random import Random
from struct import pack
from pathlib import Path
import bpy
from fittings import start, box, piece, grid, turned, tube, groups, bake_group, WORK, ROOT

PAINT, RUBBER, CHROME, NEON, CRUST, MEAT, GREENS, SHADE, PLASTIC, FILAMENT = range(10)
SHELL, LID, PUPIL, BROW, LIPS, FINGER, LEFT, RIGHT = range(8)
DARK, MILK, WINE, PEEL, GOLD = '111e24','fff2d9','b42222','55963a','e7ad4b'
JUNIPER, MINT, ROSE = '193331','85ffcc','ff3930'
rng = Random(215)


def signed(t, exponent):
    return abs(t)**exponent * (-1 if t<0 else 1)


def form(name, at, radii, pigment, finish=PAINT, role=SHELL,
         n=24, k=12, roll=0., power=1., banana=0., frill=0., yaw=0.):
    # Closed superellipsoids with no UV split or collapsed triangles at
    # the poles. Both ends of the pickle turn towards the entrance.
    points=[]
    for j in range(k+1):
        u=pi*(j/k-.5)
        for i in range(1 if j in (0,k) else n):
            v=tau*i/n
            r=abs(cos(u))**power
            a=signed(sin(u),power)
            x=r*signed(sin(v),power)*radii[0]+banana*(a*a-.35)
            z=r*signed(cos(v),power)*radii[2]
            y=a*radii[1]+frill*r*(.57*sin(v*7+roll)+.31*cos(v*13)+.21*sin(v*17.))
            x,z=cos(yaw)*x+sin(yaw)*z,cos(yaw)*z-sin(yaw)*x
            points.append((at[0]+x*cos(roll)-y*sin(roll), at[1]+x*sin(roll)+y*cos(roll), at[2]+z))
    faces=[]
    for i in range(n):
        faces.append((0,i+1,(i+1)%n+1))
        for j in range(k-2):
            a=j*n+i+1
            b=j*n+(i+1)%n+1
            faces.append((a,b,b+n,a+n))
        faces.append((a+n,b+n,len(points)-1))
    piece(name,points,faces,pigment,finish,role,rounded=True)


def arc(name, points, radius, col, tag=CHROME, role=SHELL, ends=False):
    path=[]
    for a,b,c in zip(points,points[1:],points[2:]):
        if not path:
            path.append(a)
        p=tuple((s+t)*.5 for s,t in zip(a,b))
        q=tuple((s+t)*.5 for s,t in zip(b,c))
        for i in range(8):
            f=i/8
            path.append(tuple((1-f)**2*s+2*f*(1-f)*t+f*f*u for s,t,u in zip(p,b,q)))
    path.append(q)
    path.append(points[-1])
    tube(name,path,[radius]*len(path),9,col,tag,role)
    if ends:
        for p in (path[0],path[-1]):
            form(name+' • cap',p,(radius,)*3,col,tag,role,12,6)


def dial():
    start('Dill')
    # Porcelain enamel on pressed metal. A brass ring, milk glass lamps
    # and a separate bent neon tube sit proud of the spun reflector.
    form('Bottle cap',(.0,.0,-.036),(.868,.868,.113),WINE,PAINT,n=80,k=12,power=.989)
    form('Maker plate',(.0,.0,.007),(.819,.819,.116),JUNIPER,PAINT,n=80)
    for r,z,d,c,t in [(.84,.013,.029,GOLD,CHROME),(.786,.048,.014,ROSE,NEON),
                       (.678,.082,.009,'ffbc43',PAINT)]:
        line=[(r*sin(tau*i/97),r*cos(tau*i/97),z) for i in range(98)]
        tube('Rim',line,[d]*98,8,c,t)
    for i in range(38):
        a=i*tau/38
        x,y=.733*cos(a),.733*sin(a)
        form('Socket',(x,y,.059),(.036,.036,.02),'56362a',CHROME,n=10,k=4)
        form('Bulb',(x,y,.077),(.023,.023,.026),'ffeab1',FILAMENT,i%2+LEFT,n=10,k=6)
    # The station's original pickled mascot. Dimpled peel, painted
    # highlights and a white, folded paper soda-jerk cap.
    form('Kosher dill',(-.016,.0,.119),(.318,.61,.178),'6fbd33',GREENS,n=56,k=36,roll=.127,power=.786,banana=.126)
    for i in range(58):
        t=rng.uniform(-.81,.8)
        a=rng.uniform(-1.41,1.41)
        if -.24<t<.55 and abs(a)<.85:continue
        x=.316*signed(sin(a),.786)*sqrt(1.-t*t)+.126*(t*t-.35)
        z=.174*signed(cos(a),.786)*sqrt(1.-t*t)
        r=rng.uniform(.009,.026)
        form('Dimple',(x-.077*t-.015,t*.61+.127*x,.124+z),(r,r*1.27,.017),rng.choice(('38762f','8fcd39','b2d85a')),GREENS,n=9,k=5)
    form('Paper crown',(.04,.569,.192),(.271,.133,.102),MILK,n=32,power=.45,roll=.104)
    form('Peak',(.037,.539,.244),(.318,.07,.147),'ffedd0',power=.4,roll=.104)
    form('Stripe',(.035,.543,.254),(.324,.021,.144),WINE,power=.39,roll=.104)
    form('Button',(.013,.542,.396),(.049,.049,.014),GOLD,CHROME)
    # Movable eyes, brows, finger and mouth use the second coordinate
    # in the packed vertex data, leaving the rest of the plate rigid.
    for side in [-1,1]:
        x=-.083+side*.099
        tilt=-side*.071
        form('Outline',(x,.142,.271),(.108,.15,.049),DARK,RUBBER,LID,roll=tilt)
        form('Eye',(x,.144,.292),(.096,.137,.052),MILK,PLASTIC,LID,roll=tilt)
        form('Iris',(x+.022,.128,.339),(.052,.078,.027),DARK,RUBBER,PUPIL,roll=tilt)
        form('Glint',(x+.003,.152,.367),(.014,.022,.006),MILK,NEON,PUPIL,n=12,k=8)
        arc('Brow',[(x-.069,.324-.024*side,.304),(x,.358,.307),(x+.066,.32+.024*side,.303)],.022,DARK,RUBBER,BROW,True)
    form('Snout',(-.043,.005,.329),(.101,.067,.052),'abcf36',GREENS)
    form('Whistle',(-.025,-.11,.304),(.081,.067,.044),WINE,PAINT,LIPS)
    form('O',(-.023,-.109,.334),(.053,.045,.019),DARK,RUBBER,LIPS)
    arc('Smile',[(-.189,-.065,.284),(-.139,-.137,.277),(-.071,-.119,.292)],.011,DARK,RUBBER,LIPS,True)
    arc('Sleeve',[(.146,-.37,.183),(.493,-.41,.207),(.496,-.26,.237),(.194,-.243,.342)],.066,DARK,RUBBER)
    form('Cuff',(.216,-.251,.348),(.062,.105,.093),GOLD,CHROME,FINGER,roll=-.33)
    form('Glove',(.109,-.219,.405),(.126,.131,.073),MILK,PLASTIC,FINGER,power=.783)
    form('Shhh',(.008,-.099,.435),(.05,.19,.064),MILK,PLASTIC,FINGER,roll=.152,power=.819)
    for i in range(3):
        form('Knuckle',(.078+i*.054,-.172-.023*i,.451),(.043,.073-i*.008,.043),'ecd4ae',PLASTIC,FINGER,roll=.173)
    form('Thumb',(.045,-.273,.464),(.106,.054,.042),MILK,PLASTIC,FINGER,roll=-.183)
    for s in [-1,1]:
        form('Bow',(.053+s*.119,-.456,.316),(.108,.089,.054),'eb332c',PAINT,roll=s*.19,power=.67)
    form('Tie',(.054,-.454,.373),(.059,.063,.043),'ff5039',PAINT,power=.6)
    for j in [-1,0,1]:
        arc('Hush lines',[(.472,-.056+j*.096,.15),(.521,-.046+j*.127,.154),(.588,-.04+j*.166,.136)],.012,MINT,NEON,ends=True)

def hero():
    start('Hero')
    # The same display sandwich sits above the shop and, scaled to
    # actual size, on checkerboard paper beside the counter bell.
    form('Bottom roll',(.0,-.213,.0),(.684,.098,.295),'cb6426',CRUST,n=42,k=14,power=.67)
    form('Open crumb',(.0,-.184,.0),(.685,.058,.295),'ffde92',CRUST,n=42,k=14,power=.69)
    for j in range(4):
        form('Leaf',(rng.uniform(-.024,.024),-.154+j*.013,rng.uniform(-.028,.028)),
             (.721,.031,.323),('358432','8eba2b','409b3b','aeda30')[j],GREENS,
             0,n=106,k=8,roll=(-1)**j*.04,power=.64,frill=.059,yaw=.16*sin(j*7))
    for j in [-1,0,1]:
        form('Tomato',(.407*j,-.083,.11-.052*j*j),(.271,.047,.217),'dc3024',MEAT,
             n=36,k=8,roll=.081*j,power=.667)
    for j in range(8):
        p=rng.uniform(-.22,.22)
        col=('a02727','c15248','bd4237','8f1823')[j%4]
        form('Folded pastrami',(rng.uniform(-.052,.052),-.05+.024*j,.0),
             (.624,.038,.311),col,MEAT,n=86,k=7,roll=.044*sin(j*2.18),power=.623,frill=.044,yaw=p)
        if j%2:
            form('Marbled edge',(.016*sin(j),-.041+.024*j,.0),(.625,.017,.321),
                 'ee9573',MEAT,n=86,k=6,roll=.044*sin(j*2.18),power=.623,frill=.044,yaw=p)
    for j in range(3):
        x=(j-1)*.39
        def swiss(u,v):
            return (x+(u-.5)*.48, .143+.018*sin(3*u+j)-.14*(abs(2*v-1)**7)*sin(u*pi),
                    (v-.5)*(.835-j%2*.134)+.06*sin(u*6.1+j))
        grid('Swiss',swiss,12,20,'ffc444',PLASTIC,thickness=.022,bevel=.007,rounded=True)
    for i in range(6):
        form('Pickle coin',(-.45+i*.185,.18,.146),(.182,.034,.165),'5d8723',GREENS,
             n=24,k=7,power=.66,roll=.14)
    form('Crown',(.0,.253,.0),(.706,.136,.316),'ed922b',CRUST,n=50,k=17,power=.717)
    for i in range(74):
        a=rng.uniform(.15,1.18)
        b=rng.uniform(-1.26,1.26)
        x=.706*abs(cos(a))**.717*signed(sin(b),.717)
        z=.316*abs(cos(a))**.717*abs(cos(b))**.717
        y=.253+.136*abs(sin(a))**.717
        form('Sesame',(x,y,z),(.013,.005,.007),'ffe5a9',PLASTIC,n=8,k=4,roll=rng.uniform(-1.,1.),yaw=b)
    for s in [-1,1]:
        x=.378*s
        arc('Bamboo skewer',[(x-.043,.14,.01),(x,.339,.0),(x+.036,.567,-.016)],.008,'edbf69',CRUST)
        form('Olive',(x+.016,.47,-.009),(.074,.068,.071),'62831a',GREENS)
        form('Pimento',(x+.016,.47,.053),(.033,.031,.017),'d5391d',MEAT)


def service():
    start('Service')
    turned('Rubber base',(0.,0.,0.),[(0,.092),(.009,.096),(.018,.092),(.024,.069)],48,DARK,RUBBER,rounded=True)
    turned('Bell',(0.,0.,0.),[(.021,.067),(.024,.081),(.029,.078),(.04,.077),(.052,.074),
                              (.073,.061),(.083,.049),(.092,.026),(.094,.008)],48,GOLD,CHROME,rounded=True)
    turned('Striker',(0.,0.,0.),[(.089,.006),(.108,.007),(.109,.017),(.115,.017),(.119,.011)],28,'d2dfdf',CHROME,rounded=True)
    for i in [-1,1]:
        x=.135*i
        turned('Jar',(x,.0,-.196),[(.0,.079),(.011,.083),(.208,.083),(.237,.068),(.244,.067)],32,'446528',GREENS,rounded=True)
        turned('Brine',(x,.0,-.196),[(.018,.083),(.034,.084),(.199,.084)],28,'63792a',PLASTIC)
        for j in range(8):
            q=tau*j/8+.22
            form('Dill',(x+.060*cos(q),.115,-.196+.060*sin(q)),(.026,.09,.026),rng.choice(('699537','568330','83932c')),GREENS,n=14,k=8,roll=.034,power=.72)
        turned('Sticker',(x,.0,-.196),[(.067,.095),(.168,.095)],28,MILK,PAINT)
        form('Stamp',(x,.12,-.1),(.043,.043,.006),WINE,PAINT)
        form('Stamp star',(x,.12,-.093),(.024,.024,.004),GOLD,PAINT)
        turned('Lid',(x,0.,-.196),[(.234,.068),(.238,.079),(.256,.079),(.261,.068)],32,GOLD,CHROME,rounded=True)


if __name__=='__main__':
    dial()
    hero()
    service()
    bpy.context.view_layer.update()
    with (WORK/'deli.mesh').open('wb') as out:
        out.write(pack('<I',len(groups)))
        for group in groups.values():
            bake_group(group,out)
    for i,collection in enumerate(groups.values()):
        for obj in collection.objects:
            obj.location.x=i*1.955
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'deli.blend'),compress=True)
