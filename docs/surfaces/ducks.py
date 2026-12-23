"""Duck Garden. Role numbers are the rigid parts driven by the game's gait."""
from math import cos, sin, tau
from struct import pack
import bpy
from fittings import turned, start, piece, tube, groups, bake_group, WORK
from deli import form, arc

DOWN, EYE, BILL, WING, GREEN, GLINT, STRIPE, COVER = range(8)
CHEST, HEAD, JAW, LH, RH, LF, RF, TAIL, LID = range(9)
GOLD, HONEY, DARK = 'ffd140', 'df891b', '36221b'


def feet(side):
    foot = LF if side<0 else RF
    z = side*.042
    tube('Hock',[(-.036,.076,z),(-.039,.047,z),(-.017,.012,z)],[.012,.008,.007],10,HONEY,BILL,foot)
    web = [(-.017,.013,z),(.028,.008,z-.031),(.025,.008,z-.017),
           (.047,.009,z),(.025,.007,z+.017),(.028,.008,z+.031)]
    piece('Web',web,[(0,i,i+1) for i in range(1,5)],'ed8825',BILL,foot,thickness=.003,rounded=True)
    for i in [1,3,5]:
        tube('Toe',[web[0],web[i]],[.004,.002],8,HONEY,BILL,foot)


def chick():
    start('Duckling')
    form('Down',(-.018,.111,0),(.127,.082,.084),GOLD,DOWN,n=26,k=14,roll=-.112)
    form('Chest',(.034,.118,0),(.084,.073,.077),'ffdf79',COVER,n=24,k=12)
    form('Back',(-.045,.156,0),(.097,.044,.069),'a06727',STRIPE,n=20,k=10)
    form('Face',(.063,.214,0),(.076,.075,.071),'ffda57',DOWN,HEAD,26,16)
    form('Chin',(.092,.194,0),(.054,.045,.056),'ffe9a5',COVER,HEAD,18,10)
    form('Cap',(.043,.259,0),(.063,.032,.056),'965522',STRIPE,HEAD,22,10,roll=.129)
    for i in range(4):
        z=(i-1.5)*.009
        form('Cowlick',(.018,.281,z),(.008,.021+.007*(i%2),.007),GOLD,DOWN,HEAD,10,6,roll=.87+i*.163)
    form('Bill',(.156,.204,0),(.049,.015,.039),'ec8c25',BILL,HEAD,24,9,roll=-.08,power=.79)
    form('Lip',(.163,.195,0),(.041,.006,.037),'703925',BILL,JAW,16,6,roll=-.021)
    form('Mandible',(.155,.189,0),(.042,.009,.034),'e07d21',BILL,JAW,16,6,roll=-.028)
    for side in (-1,1):
        feet(side)
        with_wing = LH if side<0 else RH
        form('Flipper',(-.033,.129,side*.073),(.076,.042,.023),'eeb543',DOWN,with_wing,18,10,roll=-.22)
        for i in range(3):
            form('Tertial',(-.076+i*.008,.145-i*.011,side*(.084+i*.002)),(.042,.013,.007),'ffe87d',COVER,with_wing,12,8,roll=-.23)
        form('Whisker',(.043,.222,side*.067),(.044,.009,.006),'843e19',STRIPE,HEAD,18,8,roll=.116)
        form('Cheek',(.059,.192,side*.067),(.017,.008,.005),'b96621',STRIPE,HEAD,12,6,roll=.2)
        form('Rim',(.106,.229,side*.055),(.017,.017,.011),DARK,BILL,HEAD,16,8,yaw=.66*side)
        form('Pupil',(.109,.231,side*.06),(.014,.015,.009),'120f0f',EYE,HEAD,16,10,yaw=.66*side)
        form('Glint',(.117,.237,side*.066),(.004,.004,.003),'fff4de',GLINT,HEAD,10,6)
        form('Nostril',(.161,.216,side*.019),(.006,.003,.003),DARK,BILL,HEAD,10,6,roll=-.12)
    for i in range(4):
        form('Rudder',(-.131,.15,(i-1.5)*.018),(.037,.019,.019),'dda133',DOWN,TAIL,12,8,roll=-.553-i*.07)


def drake():
    start('Mallard')
    form('Belly',(-.017,.043,0),(.226,.113,.109),'cac6b1',WING,n=28,k=16,roll=-.087)
    form('Back',(-.047,.1,0),(.174,.071,.093),'463f33',WING,n=24,k=12)
    form('Chest',(.108,.087,.0),(.128,.122,.111),'7d4123',WING,n=24,k=16,roll=.2)
    form('Neck',(.137,.176,0),(.083,.095,.081),'fffcdf',WING,n=24,k=14,roll=.107)
    form('Hood',(.142,.203,0),(.086,.098,.086),'0b4638',GREEN,HEAD,24,14)
    form('Crown',(.166,.26,0),(.094,.093,.086),'0a644a',GREEN,HEAD,28,16)
    form('Lower beak',(.263,.219,0),(.071,.013,.046),'b08225',BILL,JAW,22,8,roll=-.21)
    form('Beak',(.263,.234,0),(.082,.021,.049),'e8b523',BILL,HEAD,24,10,roll=-.236,power=.76)
    form('Nail',(.336,.219,0),(.014,.009,.019),'513817',BILL,HEAD,14,8,roll=-.28)
    for i in range(6):
        form('Rail',(-.218,.086,(i-2.5)*.021),(.094,.017,.022),'e1decd',WING,TAIL,16,8,roll=-.269)
    form('Tail',(-.203,.104,.0),(.089,.041,.062),'26221e',WING,TAIL,18,10,roll=-.164)
    for side in [-1,1]:
        s=side
        arc('Curl',[(-.247,.124,.012*s),(-.311,.165,.011*s),(-.284,.197,.016*s),(-.251,.181,.011*s)],.007,'231d19',WING,TAIL)
        form('Iris',(.212,.274,.073*s),(.016,.017,.009),'894c25',BILL,HEAD,16,8,yaw=.55*s)
        form('Pupil',(.215,.274,.076*s),(.013,.014,.007),'151319',EYE,HEAD,16,8,yaw=.55*s)
        form('Glint',(.218,.28,.082*s),(.0032,.0032,.0032),'fff5df',GLINT,HEAD,10,6)
        form('Nostril',(.265,.25,.022*s),(.013,.005,.005),'885829',BILL,HEAD,12,6,roll=-.17)
        role=LH if s<0 else RH
        form('Shoulder',(-.044,.092,.092*s),(.154,.07,.039),'897b66',WING,role,24,12,roll=.145)
        for i in range(8):
            f=i/7
            col=['49433e','38332f','f3f0dc','2f467d','284989','f6edde','776653','847261'][i]
            form('Speculum',(-.146+.033*f,.045+.093*f,(.092+.026*f)*s),(.119-.046*f,.013,.016),col,WING,role,20,8,roll=-.22-.06*f)
        for row in range(3):
            for i in range(5):
                x=-.067+i*.026+row*.014
                form('Covert',(x,.067+row*.028,(.129-.007*row)*s),(.039,.016,.009),('9f9281','948879','867562')[row],WING,role,12,7,roll=.39)


def foundry():
    # A fluted bronze support with three pairs of scrolling water leaves.
    # Cast rings and the bowed petals sit proud of the central baluster.
    start('Font')
    patina='6c8e80'
    brass='dfad56'
    enamel='173941'
    profile=[(.442,.224),(.577,.32),(.61,.357),(.631,.357),(.647,.339),
             (.679,.272),(.733,.226),(.759,.226),(.771,.211),(.802,.207),
             (.846,.169),(.889,.155),(1.081,.15),(1.116,.16),(1.149,.221),
             (1.168,.245),(1.174,.266),(1.192,.268),(1.209,.231),
             (1.254,.222),(1.271,.278),(1.31,.32)]
    turned('Column',(0,0,0),profile,60,patina,1,rounded=True)
    for h,r in [(.631,.357),(.743,.224),(.783,.211),(.89,.162),(1.096,.159),(1.178,.266),(1.209,.232)]:
        turned('Beading',(0,0,0),[(h-.008,r),(h-.006,r+.009),(h,r+.013),(h+.008,r+.008),(h+.01,r)],64,brass,2,rounded=True)
    for i in range(20):
        a=tau*i/20
        form('Flute',(.152*sin(a),.986,.152*cos(a)),(.011,.099,.013),enamel,1,n=9,k=6,yaw=a)
        form('Egg and dart',(.221*sin(a),.815,.221*cos(a)),(.023,.031,.021),brass,2,n=10,k=7)
    for i in range(6):
        a=tau*i/6
        def rotate(r,h,side=0.):
            return (sin(a)*r+cos(a)*side,h,cos(a)*r-sin(a)*side)
        for j in [-1,1]:
            path=[rotate(r,h,j*w) for r,h,w in [(.171,.816,.015),(.203,.916,.021),(.242,1.066,.059),
                (.335,1.138,.08),(.379,1.05,.097),(.339,.99,.083),(.299,1.036,.071),(.321,1.061,.074)]]
            arc('Scroll',path,.013,brass,2,ends=True)
        form('Reed',rotate(.17,.948),(.023,.139,.032),patina,1,n=16,k=8,yaw=a)
        form('Fan',rotate(.24,1.118),(.083,.054,.026),patina,1,n=20,k=10,yaw=a)
        form('Pearl',rotate(.266,1.109),(.024,.024,.024),brass,2,n=12,k=7)


if __name__=='__main__':
    chick()
    drake()
    foundry()
    bpy.context.view_layer.update()
    with (WORK/'ducks.mesh').open('wb') as out:
        out.write(pack('<I',len(groups)))
        for group in groups.values():
            bake_group(group,out)
    for obj in groups['Duckling'].objects:
        obj.location.y=-.41
    for obj in groups['Font'].objects:
        obj.location.x=-.969
        obj.location.z=-.49
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'ducks.blend'),compress=True)
