"""Additional two-layer Cycles displays at 4 m × 3 m. Run one ID per
invocation to retain an individual editable .blend beside each pair.
"""
from displays import *
from mathutils import Matrix, Vector
from vendor import till, houseplant, carton, WINE, KRAFT, PINE, COBALT
from tableware import shakers, napkins, cup, cruet, plate, urn
from diner import booth

GARNET='8f2419'
TOMATO='cf2717'
BUN='cb7826'
CHEESE='ffaf27'
ICE='a6efff'
JADE='18756b'


def spin(obj,angle):
    center=Vector(tuple(sum(v.co[k] for v in obj.data.vertices)/len(obj.data.vertices) for k in range(3)))
    obj.data.transform(Matrix.Translation(center) @ Matrix.Rotation(-angle,4,'Y') @ Matrix.Translation(-center))


def tiles(palette):
    tiling(1.,2.83,palette,.294)


def lamp_bar(x,y,z,width,col=LIGHT):
    block('Reflector',x,y,z,width,.071,.116,INK,2)
    block('Tube',x,y-.031,z,width-.04,.042,.119,col,GLOW)
    area(x,y-.07,z,19.*width,width,.096,(1.,.77,.58),(x,y-.81,z-.32))


def soda(x,y,z,color=RED):
    lathe('Fountain drink',x,y,z,[(0,.045),(.015,.044),(.173,.063),(.184,.061)],color)
    for h in [.031,.084,.157,.183]:
        radius=.044+h*.116
        ring(x,y+h,z,radius,.0038,WHITE)
    lathe('Snap lid',x,y+.181,z,[(0,.064),(.014,.063),(.017,.055),(.024,.052)],WHITE,2)
    cord('Straw',(x,y+.194,z),(x+.022,y+.318,z),.005,color,2)


def shaker_set(x,y,z):
    napkins(x,y,z)
    shakers(x+.173,y,z-.03)
    cruet(x-.161,y,z-.036,TOMATO)
    cruet(x-.252,y,z+.006,CHEESE)


def burger(x,y,z):
    for a,b,r,c in [(.0,.024,.076,BUN),(.025,.041,.078,'472414'),
                    (.042,.046,.081,CHEESE),(.046,.053,.074,TOMATO),
                    (.054,.068,.08,'65331e'),(.068,.076,.079,'759334')]:
        lathe('Slider stack',x,y+a,z,[(0,r-.006),(.002,r),(b-a,r-.002)],c,CUT)
    bead('Golden bun',x,y+.079,z,(.08,.037,.08),'e6a347',CUT)
    for i in range(24):
        a=i*2.4
        radius=.072*sqrt(i/24.)
        bead('Sesame',x+radius*cos(a),y+.079+.037*sqrt(1.-(radius/.08)**2),
             z+radius*sin(a),(.0025,.0016,.0044),'ffdb96')


def slider_palace():
    shell('Slider Palace',16,'123463')
    tiles(['a4c9e4','d4eaf2','c0d3dc','9dbed6'])
    # Blue enamel pass, stainless extractor and repeated ticket rails.
    counter(.93,-1.015)
    block('Inspection window',0,1.671,-1.31,2.38,1.27,.19,COBALT,2)
    block('Pass',0,1.515,-1.184,2.223,.753,.097,'2d2722')
    for i in range(17):
        block('Hood filter',.116*(i-8),1.99,-1.166,.079,.159,.024,SILVER,METAL)
    block('Polished hood',0,2.179,-1.096,2.37,.162,.479,STEEL,METAL)
    lamp_bar(0,1.865,-.91,2.11)
    for s in (-1,1):
        till(s*1.418,.961,-1.04,'235990')
        for i in range(3):
            for k in range(2):
                carton(s*(.19+.261*i),.977+.127*k,-.96,.246,.113,.307,'3772a3' if k else WHITE)
        for col in range(2):
            for row in range(5):
                lathe('Restaurant china',s*(.623+.244*col),1.417+.026*row,-1.063,
                      [(0,.083),(.014,.104),(.023,.107)],WHITE,PORCELAIN)
    block('Order shelf',0,1.391,-1.042,2.186,.052,.361,STEEL,METAL)
    for x in [-.347,-.113,.121,.355]:
        burger(x,1.417,-1.057)
    for k in range(13):
        block('Order ticket',.14*(k-6),1.775,-.919,.108,.114+.094*rnd.random(),.003,
              WHITE if k%5 else 'ffab66',0,.001,-.142)
    for k in range(3):
        block('Wall band',0,2.42+.08*k,-1.376,4.,.062,.042,'236499' if k!=1 else WHITE,2)
    w.plane=1
    for s in (-1,1):
        pendant(s*1.17,2.012,.42,'104d85',1.327,ICE)
    block('Counter',0,.951,.616,3.866,.091,.674,WHITE,PORCELAIN,.032)
    block('Trim',0,.934,.953,3.86,.032,.014,STEEL,METAL)
    block('Blue enamel',0,.45,.598,3.703,.916,.404,'145a8b',2)
    for j in (-1,0,1):
        x=j*1.182
        lathe('Pedestal',x,0,1.184,[(0,.204),(.026,.214),(.074,.087),(.103,.044),(.63,.043),(.66,.172)],STEEL,METAL)
        lathe('Padded seat',x,.637,1.184,[(0,.171),(.027,.202),(.088,.207),(.11,.177)],'194374',2)
        ring(x,.688,1.184,.204,.006,WHITE)
        if j:
            soda(x+.277,.999,.64,'2459a4')
            block('Tray',x,.998,.707,.398,.024,.29,GARNET,2)
            for s in (-1,1):burger(x+.092*s,1.014,.717)
        else:shaker_set(0,1.,.659)
    rail((-1.87,.314,1.),(1.87,.314,1.),.022,STEEL)


def oven(x,y,z):
    block('Blackened arch',x,y+.453,z,1.364,.972,.332,'47221c',CUT,.19)
    for i in range(24):
        a=i*pi/23
        f=block('Arch voussoir',x+.662*cos(a),y+.344+.534*sin(a),z+.21,
                .241,.086,.233,rnd.choice(['9a3826','b8542c','83412b','a64225']),CUT,.009)
        spin(f,a)
    block('Oven mouth',x,y+.36,z+.191,1.049,.52,.102,'120e0d',CUT,.175)
    block('Baking stone',x,y+.067,z+.27,1.447,.113,.661,'e19763',CUT,.025)
    for i in range(2):
        for s in [-1,1]:
            block('Oven jamb',x+.664*s,y+.19+.098*i,z+.21,.241,.093,.233,'883622',CUT,.009)
    for j in range(41):
        a=rnd.uniform(-.387,.387)
        heat=rnd.uniform(.044,.248)
        lathe('Fire',x+a,y+.127,z+.252+rnd.random()*.083,[(0,.025),(.024,.04),(.033,.029),(.041+heat*.36,.018),(.062+heat,.001)],rnd.choice(['eb4905','fe3503','ff951c']),GLOW)
    for j in range(19):
        bead('Charcoal',x+rnd.uniform(-.39,.39),y+.147,z+.397,(.04,.03,.03),rnd.choice(['2b1007','a22e09','381510']),CUT)
    lamp(x,y+.293,z+.354,22.,.16,(1.,.21,.046))


def pan(x,y,z):
    lathe('Pizza pan',x,y,z,[(0,.197),(.017,.207),(.021,.201)],INK,METAL)
    lathe('Dough',x,y+.018,z,[(0,.195),(.026,.187)],BUN,CUT)
    ring(x,y+.047,z,.176,.0163,'bf612a')
    lathe('Mozzarella',x,y+.046,z,[(0,.166),(.009,.168)],'fac55a',CUT)
    for i in range(16):
        a=i*2.4
        r=sqrt(i/16)*.154
        lathe('Pepperoni',x+cos(a)*r,y+.055,z+sin(a)*r,[(0,.021),(.003,.019)],'bc321b',CUT)


def pizza_butt():
    shell('Pizza Butt',18,'663323')
    tiles(['a94632','8f3827','712e22','b05238'])
    oven(0,1.073,-1.25)
    # Keep the shelves entirely clear of the hot bricks.
    counter(.933,-1.064)
    for s in (-1,1):
        for k in range(6):
            block('Bamboo peel',s*(1.142+.119*k),1.824+.172*(k%2),-1.294,.041,1.214,.045,TEAK,WOOD)
            block('Pizza paddle',s*(1.142+.119*k),1.487+.172*(k%2),-1.215,.108,.34,.052,'c48044',WOOD,.026)
        block('Paddle rack',s*1.44,1.796,-1.241,.867,.057,.099,WALNUT,WOOD)
        for j in range(4):
            block('Takeaway carton',s*1.48,.992+j*.065,-.969,.538,.06,.459,WHITE,0)
            block('Printed stripe',s*1.48,1.+j*.065,-.735,.54,.032,.007,TOMATO)
    w.plane=1
    for s in (-1,1):
        x=.879*s
        booth(x,.036,10)
        # Classic red booths and a check tablecloth under the pan.
        block('Table',x,.772,.874,1.328,.073,.837,WALNUT,WOOD)
        for i in range(14):
            for k in range(9):
                block('Gingham',x+(i-6.5)*.096,.813,.874+(k-4)*.096,.0961,.009,.0961,
                      (GARNET,'e69581','fdf3db')[i%2+k%2],CLOTH,.0003)
        lathe('Pedestal',x,0,.874,[(0,.308),(.033,.316),(.091,.058),(.748,.048)],INK,METAL)
        soda(x-.383,.819,.883,TOMATO)
        pan(x,.82,.967)
        shakers(x+.379,.818,.797)
        pendant(x,1.977,.614,GARNET,1.538)
        # Amber bevels break up the red shade.
        for k in range(18):
            a=tau*k/18
            rail((x+.284*cos(a),1.992,.614+.284*sin(a)),
                 (x+.053*cos(a),2.21,.614+.053*sin(a)),.0062,GOLD)


def taco_hut():
    shell('Taco Hut',17,'ba7043')
    tiles(['d79861','ae653b','a34c31','eead6c'])
    for i in range(15):
        x=(i-7)*.26
        for j in range(2):
            c=(JADE,WHITE,'3b2d67','ffbc28','bf3327')[(i+j*2)%5]
            block('Talavera',x,1.715+j*.258,-1.385,.255,.255,.068,c,PORCELAIN)
            f=block('Diamond',x,1.715+j*.258,-1.341,.142,.142,.015,WHITE if i%3 else JADE,PORCELAIN)
            spin(f,pi/4.)
    counter(.967,-1.061)
    for x in [-1.221,.0,1.221]:
        houseplant(x,1.,-1.092,.79,JADE)
    for side in [-1,1]:
        for i in range(5):
            x=side*(.379+.131*i)
            h=.121+.086*rnd.random()
            lathe('Hot sauce',x,1.,-1.017,[(0,.038),(h,.049),(h+.034,.019),(h+.13,.019)],
                  rnd.choice(['97211a','a33a17','8c882b','e17022']),2)
            lathe('Label',x,1.028,-1.017,[(0,.05),(.081,.05)],WHITE)
            lathe('Lid',x,1.121+h,-1.017,[(0,.022),(.041,.022)],INK,2)
        till(1.617*side,1.,-1.081,JADE)
    w.plane=1
    for side in (-1,1):
        x=.91*side
        pendant(x,2.161,.23,JADE,1.078)
        block('Table',x,.895,.857,1.398,.075,.81,'af6836',WOOD,.023)
        for s in (-1,1):
            leg=x+.533*s
            block('Spindle',leg,.442,.844,.093,.887,.086,'975631',WOOD)
            lathe('Stool',x+s*.35,0,1.37,[(0,.184),(.047,.117),(.508,.052),(.63,.185),(.676,.188)],JADE,2)
            ring(x+s*.35,.645,1.37,.185,.009,'efc970')
        shaker_set(x+.316,.935,.684)
        plate(x-.22,.936,.884,1.36,JADE)
        for k in range(3):
            px=x-.298+k*.081
            def tortilla(u,v):
                a=(u-.5)*2.982
                return px+.037*sin(a),.987-.039*cos(a)+.016*sin(v*pi),.884+(v-.5)*.193
            grid('Crisp shell',tortilla,14,15,'ffc94d',CUT,.004)
            for j in range(25):
                bead('Salsa',px+rnd.uniform(-.02,.02),.997+rnd.uniform(-.005,.021),
                     .884+rnd.uniform(-.069,.069),(.014,.012,.017),rnd.choice(['c83123','759931','863912','d5842c']),CUT)
        soda(x+.35,.935,1.034,JADE)
    for i in range(13):
        x=(i-6)*.271
        y=2.21+.032*(i-6)**2
        poly('Pennant',[(x-.128,y,.779),(x+.128,y,.779),(x,y-.251,.769)],
             ('db4068','ffd645','9880c4',JADE,'fc791a')[i%5],CLOTH)


def shake(x,y,z,flavour):
    lathe('Sundae glass',x,y,z,[(.0,.068),(.009,.076),(.021,.052),(.042,.018),
          (.093,.014),(.115,.037),(.136,.049),(.311,.082)],flavour,PORCELAIN)
    for i in range(12):
        a=i*tau/12.
        rail((x+.041*cos(a),y+.119,z+.041*sin(a)),(x+.079*cos(a),y+.295,z+.079*sin(a)),.003,SILVER)
    ring(x,y+.313,z,.081,.003,SILVER)
    for i in range(6):
        bead('Cream',x+.031*cos(i*2.094),y+.314+i*.011,z+.031*sin(i*2.094),
             (.052-.003*i,.036,.051),WHITE,CUT)
    cord('Straw',(x,y+.31,z),(x+.094,y+.49,z+.024),.006,TOMATO)
    bead('Cherry',x,y+.393,z,(.024,.023,.024),GARNET,2)
    curve('Stem',[(x,y+.404,z),(x-.009,y+.441,z),(x-.041,y+.463,z+.009)],.0022,PINE)


def dairy():
    shell('Dairy Air',19,'4c9993')
    tiles(['6fc9c6','71b7bd','bbebe2','76a7a3'])
    counter(.966,-1.03)
    pink='e45878'
    flavours=('ff8e9e','f4d385','82dfb9','613527','bea0ee')
    for i in range(3):
        shelf(-.99,1.341+.447*i,1.686)
        for j in range(10):
            x=-1.681+.151*j
            y=1.371+.447*i
            lathe('Syrup bottle',x,y,-1.249,[(0,.046),(.196,.058),(.251,.029),(.303,.026)],flavours[(i+j)%5],2)
            lathe('Seal',x,y+.28,-1.25,[(.0,.032),(.043,.032)],SILVER,METAL)
            lathe('Label',x,y+.04,-1.249,[(0,.059),(.102,.059)],WHITE)
    for i in range(3):
        x=.349+i*.541
        block('Mixer base',x,1.046,-1.,.347,.074,.463,STEEL,METAL,.033)
        block('Mixer',x,1.47,-1.19,.254,.87,.169,pink,2,.07)
        block('Mixer motor',x,1.881,-1.01,.339,.327,.536,pink,2,.149)
        bead('Control',x,1.842,-.736,(.047,.047,.028),WHITE,2)
        rail((x,1.717,-.931),(x,1.224,-.931),.016,STEEL)
        lathe('Mixing cup',x,1.086,-.937,[(.0,.082),(.34,.128),(.349,.133)],SILVER,METAL)
    w.plane=1
    for i in range(3):
        x=1.19*(i-1)
        pendant(x,2.162-.12*(i%2),.51,pink if i%2 else WHITE,1.37)
        lathe('Stem',x,0,.716,[(0,.299),(.061,.273),(.166,.089),(.903,.053)],STEEL,METAL)
        lathe('Table',x,.883,.716,[(0,.437),(.023,.475),(.073,.46)],WHITE,PORCELAIN)
        ring(x,.919,.716,.468,.016,pink)
        for j in [-1,1]:
            shake(x+j*.151,.96,.723+.093*j,flavours[(i*2+j)%5])
        napkins(x,.96,.453)


def cabinet(x,z,shade,glow,level):
    block('Coin cabinet',x,.916,z,.799,1.83,.633,shade,2,.041)
    block('Bezel',x,1.367,z+.324,.758,.68,.131,INK,2,.054)
    block('Tube',x,1.37,z+.385,.618,.491,.033,'112448',2,.034)
    block('Deck',x,1.007,z+.431,.791,.107,.312,INK,0,.034)
    block('Token slot',x,.611,z+.329,.23,.377,.058,INK,METAL)
    for s in [-1,1]:
        block('Slot',x+s*.049,.714,z+.365,.046,.091,.026,'fc4812',GLOW)
        rail((x+s*.168,1.026,z+.497),(x+s*.168,1.152,z+.497),.008,SILVER)
        bead('Stick',x+s*.168,1.151,z+.497,(.039,.038,.039),TOMATO,2)
        for k in range(2):
            bead('Button',x+s*.168+.071+k*.051,1.065,z+.463,(.02,.01,.02),GOLD,2)
    block('Header',x,1.837,z,.819,.238,.773,shade,2,.034)
    for s in [-1,1]:block('Neon trim',x+s*.369,1.355,z+.386,.012,.692,.012,glow,GLOW)
    for k in range(9):
        bar=block('Equaliser',x+.071*(k-4),1.846,z+.39,.048,.046+.111*rnd.random(),.018,glow,GLOW)
        spin(bar,-.29)
    # Pixel skyline and a streaking comet, with unique colours per console.
    for k in range(17):
        h=.034*(1.+int(rnd.random()*3))
        block('Tower',x+.034*(k-8),1.147+h*.5,z+.409,.029,h,.011,glow,GLOW)
        bead('Star',x+rnd.uniform(-.27,.27),rnd.uniform(1.296,1.562),z+.406,(.004,.006,.003),WHITE,GLOW)
    for k in range(12):
        xx=x+.022*(k-6)
        block('Trail',xx,1.396+.074*sin(k*.339+level),z+.416,.022,.01+.002*k,.013,'f8aa32',GLOW)
    lamp(x,1.41,z+.571,5.,.23,[(.019,.81,1.),(.91,.032,.46),(.074,1.,.37)][level%3])


def arcade():
    shell('Fartcade',20,'251b38')
    for i in range(4):
        cabinet((i-1.5)*.896,-.913,['2847a1','762180','235559','733549'][i],
                ['38eaff','ff3865','54ec63','f19e25'][i],i)
    for i in range(3):
        block('Cove',0,2.32+.113*i,-1.316,4.,.029,.047,['ff388a','9424ef','3aa5eb'][i],GLOW)
    w.plane=1
    for s in (-1,1):
        cabinet(s*1.321,.337,'222d3b','28dffa' if s<0 else 'ff2881',int(s>0))
        lathe('Stool',s*1.236,.0,1.254,[(0,.236),(.039,.231),(.127,.047),(.611,.046),(.639,.197),(.702,.209)],'2f3042',2)
        ring(1.236*s,.68,1.254,.213,.012,'f43c8b')
    area(0,2.496,.981,46.,2.4,.141,(.116,.035,1.),(0,.68,.634))


def garage():
    shell('Butt Mufflers',21,'273043')
    for i in range(12):
        block('Slatwall',0,.727+.164*i,-1.374,4.,.15,.051,'414347',METAL)
    for i in range(5):
        x=(i-2)*.671
        for s in (-1,1):
            curve('Steel exhaust',[(x+s*.078,1.414,-1.22),(x+s*.109,1.811,-1.22),
                 (x+s*.256,2.01,-1.22),(x+s*.256,2.336,-1.22)],.048,SILVER,METAL)
        lathe('Muffler',x,1.053,-1.187,[(0,.049),(.15,.052),(.194,.193),
              (.464,.192),(.521,.066),(.638,.057)],STEEL,METAL)
        for h in [1.26,1.499]:ring(x,h,-1.187,.191,.012,INK)
        for h in [2.22,2.251]:
            for s in [-1,1]:ring(x+s*.256,h,-1.22,.047,.007,STEEL)
    lamp_bar(0,2.55,-1.,3.461,ICE)
    w.plane=1
    for s in (-1,1):
        for i in range(4+(s>0)):
            x=s*1.29+.024*sin(i*3.7)
            y=.215*i
            lathe('Tyre',x,y,.682,[(0,.27),(.021,.339),(.067,.368),(.168,.368),(.208,.317),(.212,.217)],'15181d',CUT)
            for band in range(4):ring(x,y+.065+.026*band,.682,.372,.012,'15171a')
            for j in range(44):
                a=tau*j/44.
                cord('Tread',(x+.366*sin(a),y+.027,.682+.366*cos(a)),
                     (x+.366*sin(a+.08),y+.179,.682+.366*cos(a+.08)),.011,'1b1b1b',CUT)
    block('Tool cabinet',0,.557,.818,1.129,1.08,.69,'8b151e',2,.042)
    for i in range(7):
        block('Drawer',0,.164+i*.124,1.163,1.071,.115,.033,'cc3035',2,.013)
        block('Grip',0,.199+i*.124,1.194,1.062,.025,.034,STEEL,METAL)
    block('Work surface',0,1.122,.832,1.191,.058,.736,INK)
    for i in range(4):
        x=(i-1.5)*.218
        block('Oil tin',x,1.296,.834,.188,.286,.121,[RED,JADE,WHITE,BUN][i],2)
        block('Label',x,1.321,.903,.182,.108,.009,WHITE)
        lathe('Cap',x+.048,1.439,.834,[(0,.029),(.042,.029)],INK)


def hotel():
    shell('The Windy Inn',22,'584131')
    block('Oak pigeon holes',0,1.742,-1.364,2.314,1.251,.261,INK,WOOD)
    for j in range(6):
        y=1.217+j*.21
        block('Cubby shelf',0,y,-1.201,2.314,.022,.177,TEAK,WOOD)
        for i in range(10):
            x=(i-4.5)*.213
            if j==0:block('Divider',x,1.742,-1.211,.027,1.163,.214,WALNUT,WOOD)
            if i<9 and rnd.random()>.27:
                block('Envelope',x+.09,y+.079,-1.149,.161,.115,.021,rnd.choice([KRAFT,WHITE,'e1ede1']),0,.002)
                block('Key',x+.086,y+.01,-1.085,.042,.072,.025,GOLD,METAL)
    for s in [-1,1]:
        block('Fluted column',s*1.566,1.5,-1.37,.359,3.,.214,WALNUT,WOOD)
        for k in range(6):
            block('Flute',s*1.566+.052*(k-2.5),1.5,-1.248,.034,3.,.05,TEAK,WOOD)
        bead('Sconce',s*1.566,1.821,-1.02,(.131,.193,.131),'ffce76',GLOW)
        lamp(s*1.566,1.82,-.989,22.,.19,(1.,.63,.19))
    w.plane=1
    counter(1.088,.571)
    till(-.989,1.119,.536,WINE)
    # Hotel desk bell, open register and brass pen cradle.
    lathe('Bell',0,1.119,.747,[(0,.098),(.013,.1),(.023,.073),(.075,.059),(.087,.024),(.093,.013)],GOLD,METAL)
    bead('Plunger',0,1.227,.747,(.021,.012,.021),INK,METAL)
    for s in [-1,1]:
        block('Ledger',.48+.108*s,1.133,.773,.214,.029,.249,WHITE,0,.008)
        for j in range(4):block('Ledger lines',.48+.108*s,1.148,.697+.041*j,.174,.001,.002,COBALT)
    rail((.691,1.119,.634),(.826,1.312,.62),.006)
    houseplant(1.446,1.119,.56,1.27,'b18d46')
    for j in range(5):
        x=(j-2)*.628
        pendant(x,2.146+.131*abs(j-2),.419,'73522e',.804)
        for i in range(7):
            bead('Crystal',x+.038*(i-3),2.034+.017*abs(i-3)+.132*abs(j-2),.51,(.013,.039,.013),WHITE,PORCELAIN)


def dutch():
    from diner import pass_through
    from delicatessen import loaf
    shell('The Dutch Oven',23,'683023')
    pass_through()
    for s in [-1,1]:
        for i in range(3):
            x=s*(1.123+.285*i)
            pan_y=1.818+.206*(i%2)
            bead('Copper skillet',x,pan_y,-1.235,(.136,.136,.042),'c56b2b',METAL)
            rail((x,pan_y+.096,-1.23),(x,2.343,-1.23),.017,'aa6747')
        rail((s*1.012,2.31,-1.21),(s*1.829,2.31,-1.21),.021)
    w.plane=1
    counter(.861,.439)
    for j,color in enumerate([TOMATO,JADE,'ffab25']):
        x=(j-1)*.81
        lathe('Trivet',x,.893,.433,[(0,.256),(.045,.262)],INK,METAL)
        lathe('Cast iron',x,.938,.433,[(0,.164),(.031,.19),(.114,.224),(.29,.234),(.301,.231)],color,2)
        ring(x,1.238,.433,.234,.009,INK)
        for s in [-1,1]:
            block('Handle',x+s*.263,1.179,.433,.128,.042,.136,color,2,.02)
        lathe('Lid',x,1.241,.433,[(0,.234),(.014,.244),(.029,.217),(.069,.137),(.076,.051)],color,2)
        lathe('Knob',x,1.312,.433,[(0,.035),(.014,.044),(.05,.063),(.068,.047)],INK,METAL)
        pendant(x,1.981,.473,color,1.016)
    for x in (-1.45,1.46):
        for j in range(2):loaf(x,.89+j*.131,.406,.987)


def glazier():
    shell('Pane in the Butt',24,'1f4058')
    for k in range(15):
        x=(k-7)*.249
        block('Timber rack',x,1.508,-1.229,.159,2.647,.349,WALNUT,WOOD)
        block('Moulding sample',x,1.502,-1.017,.117,2.613,.1,[GOLD,WHITE,TEAK,WINE,JADE][k%5],WOOD)
        block('Profile',x-.037,1.489,-.953,.039,2.662,.052,'ab8555',WOOD)
        block('Ticket',x,.843+.294*(k%3),-.908,.157,.119,.011,WHITE)
    for y in [.413,2.354]:rail((-1.76,y,-.866),(1.76,y,-.866),.028)
    w.plane=1
    for j in range(3):
        x=(j-1)*1.163
        for i in range(5):
            for k in range(7):
                col=['8ca8b4','6e878e','9bd5d5','9bb4bf','567d8e','699490','fcad37']
                tint=col[6] if max(abs(i-2),abs(k-3))==2 else col[(k+i+j)%6]
                block('Leaded glass',x+(i-2)*.177,1.316+(k-3)*.183,.39,.176,.182,.019,tint,PORCELAIN)
                block('Came',x+(i-2)*.177,1.316+(k-3)*.183-.088,.409,.179,.012,.027,INK,METAL)
            block('Mullion',x+(i-2)*.177-.088,1.316,.413,.012,1.324,.027,INK,METAL)
        for s in (-1,1):
            block('Frame',x+.461*s,1.316,.403,.069,1.391,.115,TEAK,WOOD)
            block('Rail',x,1.316+.671*s,.412,1.04,.074,.16,WALNUT,WOOD)
            block('Inlay',x,1.316+.661*s,.503,.983,.009,.021,GOLD,METAL)
        lamp_bar(x,2.192,.516,.911,ICE)


def soda_fountain():
    shell('Slider Palace soda fountain',25,'123463')
    tiles(['a4c9e4','d4eaf2','c0d3dc','9dbed6'])
    for k in range(3):
        block('Wall band',0,2.42+.08*k,-1.376,4.,.062,.042,'236499' if k!=1 else WHITE,2)
    counter(.93,-1.015)
    for s in (-1,1):
        x=.824*s
        block('Soda machine',x,1.542,-1.11,1.238,1.121,.418,STEEL,METAL,.073)
        block('Blue header',x,1.964,-.962,1.254,.334,.347,'135480',2,.064)
        block('Inset',x,1.38,-.964,1.129,.711,.258,INK,2)
        lamp_bar(x,1.826,-.741,1.136)
        for j,shade in enumerate([JADE,'b81e1f','2159ae','783448','ee9523']):
            xx=x+.211*(j-2)
            block('Flavour',xx,1.681,-.734,.198,.166,.209,shade,2)
            lathe('Spout',xx,1.479,-.693,[(0,.023),(.052,.044),(.13,.045)],INK)
            rail((xx,1.59,-.736),(xx,1.357,-.736),.012,SILVER)
            ring(xx,1.529,-.693,.046,.004,STEEL)
            if j==2:soda(xx,1.041,-.718,'233969')
        block('Drip tray',x,1.007,-.716,1.251,.06,.257,STEEL,METAL)
    w.plane=1
    for s in [-1,1]:
        x=.849*s
        pendant(x,2.08,.214,'21578b',1.11,ICE)
        block('Oak table',x,.918,.821,1.376,.078,.714,'dc9a50',WOOD)
        for side in (-1,1):
            block('Leg',x+.575*side,.44,.794,.093,.896,.4,'16436a',2)
        shaker_set(x,.958,.616)
        soda(x-.411,.958,.911,'1968af')
        for i in range(3):
            burger(x+.24+i*.131,.967,.877+.104*(i%2))


def tortilla_bar():
    shell('Taco Hut tortilla bar',26,'ba7043')
    tiles(['d79861','ae653b','a34c31','eead6c'])
    for side in (-1,1):
        x=side*.916
        for j in range(2):
            shelf(x,1.319+.487*j,1.52)
            for i in range(5):
                xx=x+(i-2)*.266
                shade=[JADE,'f9943a','473784',TOMATO,'5da281'][(i+j)%5]
                lathe('Pottery',xx,1.351+.487*j,-1.212,[(0,.055),(.042,.089),(.154,.117),(.216,.097),(.261,.048),(.291,.067)],shade,2)
                for h in (.128,.169):ring(xx,1.35+.487*j+h,-1.211,.116,.007,WHITE)
        houseplant(x*.282,.975,-.963,.741,JADE)
    counter(.938,-1.079)
    w.plane=1
    for i in range(5):
        x=(i-2)*.738
        pendant(x,1.874+.231*(i%2),.437,('d64428',JADE,'e8a721')[i%3],.984)
    counter(.919,.554)
    for i,c in enumerate(['acad27','cd342b','f7bb3e','588331','992409','d9953b','89ab37']):
        x=(i-3)*.474
        lathe('Bowl',x,.947,.617,[(0,.102),(.133,.193),(.173,.211)],WHITE if i%2 else JADE,PORCELAIN)
        ring(x,1.121,.617,.21,.007,TOMATO)
        for j in range(19):
            step=j*2.4
            r=.174*sqrt(j/19.)
            bead('Market produce',x+r*sin(step),1.119+.07*(1.-j/19.),.617+r*cos(step),
                 (.043,.047,.044),c,CUT)


def pizza_counter():
    shell('Pizza Butt counter',27,'663323')
    tiles(['a94632','8f3827','712e22','b05238'])
    counter(.911,-.941)
    for j in range(2):
        y=1.253+j*.531
        shelf(0,y,3.668)
        for i in range(7):
            x=(i-3)*.482
            if (i+j)%3==0:
                for row in range(5):
                    block('Flat box',x,y+.061+row*.063,-1.204,.429,.059,.453,WHITE)
                    block('Stripe',x,y+.071+row*.063,-.967,.434,.024,.023,RED,2)
            else:
                for s in (-1,0,1):
                    xx=x+.126*s
                    lathe('Oil bottle',xx,y+.031,-1.142,[(0,.057),(.186,.056),(.271,.029),(.365,.028)],
                          PINE if i%2 else WINE,2)
                    lathe('Cream label',xx,y+.056,-1.142,[(0,.058),(.14,.058)],WHITE)
                    lathe('Cork',xx,y+.393,-1.142,[(0,.021),(.016,.021)],TEAK,WOOD)
    w.plane=1
    counter(.966,.541)
    for s in [-1,1]:
        pendant(1.17*s,2.044,.326,GARNET,1.437)
    till(.888,.999,.611,'932116')
    houseplant(1.506,1.,.48,.944,'a43311')
    for i in range(2):
        x=-.521-.614*i
        lathe('Pan rack',x,.996,.53,[(.0,.142),(.016,.166),(.048,.034),(.147,.032),(.164,.19)],STEEL,METAL)
        pan(x,1.164,.53)
    shakers(.032,.997,.586)


if __name__=='__main__':
    shoot({25:soda_fountain,26:tortilla_bar,27:pizza_counter,
           22:hotel,23:dutch,24:glazier,
           19:dairy,20:arcade,21:garage,
           16:slider_palace,17:taco_hut,18:pizza_butt})
