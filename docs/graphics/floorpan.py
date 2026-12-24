"""Gas City undercarriages. Metres, Y up, front at negative Z.

The axle centres and outlets are matched in chassis coordinates. Sport
and saloon cars share suspension details but use different exhausts.
The electric platform replaces the tunnel with a protected battery.
"""
from math import pi, tau, cos, sin
from metalwork import Machine, X,Y,Z, DARK, BARE, RUBBER, BRASS, CHROME, COAT

DOWN=(0,-1,0)
BLACK='17191d'
PANEL='3b4045'
SEAL='25272b'
FRAME='55585b'
CAST='939692'
PLATE='aca9a1'
PIPE='a9937c'
BOLT='b2b8b8'
RUST='704631'
SIDES=(-1,1)


def mounts(w,side,z):
    # Two lower wishbones with pressed gussets and visible ball joints.
    s=side
    hub=(s*.761,.293,z)
    w.flange('Outer hub carrier',hub,.152,.103,FRAME,DARK,X,16)
    w.flange('Bearing shield',(s*.701,.299,z),.015,.185,SEAL,DARK,X,24)
    w.pipe('Half shaft',[(.0,.275,z),(s*.28,.269,z),(s*.655,.293,z)],.035,FRAME,BARE,n=9)
    for q in SIDES:
        a=(s*.321,.211,z+q*.241)
        w.tube('Lower arm',[(s*.32,.149,z+q*.239),(s*.543,.14,z+q*.172),
               (s*.652,.138,z+q*.074),(s*.759,.182,z+q*.004)],
               [.051,.033,.029,.038],'73726c',DARK,n=7)
        if w.lod:
            w.pipe('Stamp return',[(s*.355,.114,z+q*.235),(s*.535,.11,z+q*.166),
                   (s*.686,.116,z+q*.041)],.009,FRAME,DARK,n=5,points=2)
        w.flange('Pivot sleeve',a,.108,.065,SEAL,RUBBER,Y,10)
        if w.lod:
            w.rivet((a[0],.155,a[2]),.026,DOWN,BOLT,cap=True)
    if not w.lod:return
    w.rivet((s*.715,.131,z),.019,DOWN,PLATE)
    w.plate('Shoe',(s*.677,.155,z),(.118,.042,.127),SEAL,DARK,.015)
    w.flange('Pressed plug',(s*.676,.125,z),.019,.034,CAST,BARE,Y,12)
    w.rivet((s*.675,.114,z),.017,DOWN,BOLT,cap=True)
    w.lathe('Concertina joint',[(t*s,r) for t,r in
            [(.475,.038),(.509,.052),(.52,.048),(.529,.063),(.543,.049),(.556,.066),(.568,.054),
             (.579,.069),(.594,.063),(.61,.068),(.644,.069)]],BLACK,RUBBER,(.0,.289,z),X,10)
    for x,r in [(.483,.041),(.622,.071)]:
        w.flange('Band',(s*x,.289,z),.013,r,BOLT,BARE,X,10)
    w.pipe('Brake hose',[(s*.389,.245,z+.16),(s*.515,.255,z+.152),
                        (s*.58,.228,z+.195),(s*.704,.31,z+.103)],.011,SEAL,RUBBER,n=6)
    w.pipe('Antiroll bar',[(s*.685,.162,z-.065),(s*.553,.152,z-.217),
                        (s*.452,.134,z-.259),(0,.134,z-.258)],.014,'797867',COAT,n=7)


def shell(w,truck):
    w.bevel('Floor',(0,.269,.0),(1.26,.159,4.068),SEAL,DARK,.12,.023)
    w.bevel('Rocker returns',(0,.247,.0),(1.657,.134,1.745),PANEL,DARK,.114,.021)
    for s in SIDES:
        w.plate('Pinch seam',(.781*s,.17,.0),(.023,.056,1.61),FRAME,DARK,.006)
        w.plate('Box section',(s*.498,.172,.0),(.108,.089,3.74),PANEL,DARK,.013,segments=2)
        if truck:
            w.plate('Ladder rail',(s*.5,.128,.0),(.129,.039,3.86),FRAME,DARK,.006)
            w.plate('Frame flange',(s*.5,.103,.0),(.144,.015,3.77),PANEL,DARK,.005)
        for j in range(4):
            w.plate('Swage',(s*.667,.174,j*.391-.596),(.198,.03,.071),FRAME,DARK,.012)
        if w.lod:
            for j in range(8):
                w.rivet((s*.783,.141,j*.208-.728),.009,DOWN,BOLT)
            for j in range(6):
                w.rivet((s*.5,.095 if truck else .126,j*.669-1.67),.016,DOWN,CAST,cap=True)
    for z in (-1.318,1.318):
        w.bevel('Cradle',(0,.199,z),(1.223,.094,.184),FRAME,DARK,.048,.022)
        for s in SIDES:mounts(w,s,z)
    w.bevel('Front apron',(0,.182,-1.814),(1.345,.065,.4),PANEL,DARK,.057,.017)
    for i in range(-3,4):
        w.plate('Air relief',(.133*i,.147,-1.812),(.065,.014,.239),BLACK,RUBBER,.005)
    if w.lod:
        for x in (-.583,-.381,.381,.583):
            w.rivet((x,.147,-1.931),.012,DOWN,BOLT)

def transaxle(w,z):
    w.bevel('Pressed sump',(0,.171,z),(.533,.102,.393),'636466',DARK,.059,.019)
    w.bevel('Oil seal',(0,.124,z),(.518,.028,.364),BLACK,RUBBER,.057,.007)
    w.bevel('Ribbed lower case',(0,.114,z),(.492,.029,.338),CAST,BARE,.038,.006)
    for i in range(-4,5):
        w.plate('Cooling fin',(i*.049,.089,z),(.018,.024,.277),FRAME,BARE,.004)
    if not w.lod:return
    for s in SIDES:
        for i in (-1,0,1):
            w.rivet((s*.224,.098,z+i*.114),.012,DOWN,BOLT,cap=True)
    w.rivet((.037,.088,z+.122),.019,DOWN,'baa987')


def battery(w):
    # Pack lid and rails. Raised seams protect separate coolant plates.
    w.bevel('Battery gasket',(0,.149,.0),(1.468,.093,1.73),BLACK,RUBBER,.071,.01)
    w.bevel('Lower impact shield',(0,.118,.0),(1.421,.05,1.696),'828382',BARE,.04,.014)
    w.bevel('Sealed battery',(0,.09,.0),(1.34,.021,1.64),SEAL,DARK,.03,.006)
    for i in range(6):
        z=(i-2.5)*.267
        w.plate('Thermal plate',(0,.078,z),(1.312,.015,.239),'505860',DARK,.006)
        for s in SIDES:
            w.plate('Corner guard',(.614*s,.068,z),(.065,.014,.222),'757879',BARE,.002)
            if w.lod:
                w.rivet((s*.682,.092,z),.013,DOWN)
                for j in (.154,.43):
                    w.plate('Swage',(j*s,.067,z),(.021,.012,.199),FRAME,DARK,.004)
    for j in SIDES:
        z=1.318*j
        w.flange('Drive unit',(0,.222,z),.514,.119,CAST,BARE,X,16)
        w.bevel('Inverter',(0,.143,z),(.437,.113,.376),'545a61',DARK,.036,.014)
        for i in range(-4,5):
            w.plate('Inverter sink',(i*.044,.080,z),(.012,.028,.296),CAST,BARE,.004)
        for s in SIDES:
            x=.285*s
            w.flange('Reducer',(x,.221,z),.043,.119,FRAME,DARK,X,12)
            w.pipe('High voltage',[(x,.121,z),(x*1.25,.125,z-j*.081),
                   (x*1.35,.117,z-j*.318),(x,.127,j*.865)],.018,'b95322',RUBBER,n=7)
            w.plate('Grommet',(x,.126,j*.874),(.079,.062,.087),BLACK,RUBBER,.01)


def transmission(w,truck,sport):
    transaxle(w,-1.32)
    if truck or sport:
        w.pipe('Cardan shaft',[(0,.15,-1.11),(0,.158,.0),(0,.157,1.247)],.051,FRAME,BARE,n=10)
        for z in (-.87,.0,1.1):
            w.flange('Union flange',(0,.149,z),.066,.067,SEAL,RUBBER,Z,12)
        w.oval('Differential',(0,.189,1.318),(.173,.111,.188),CAST,BARE,14)
        w.flange('Gear cover',(0,.197,1.375),.111,.123,FRAME,DARK,Z,16)
        if w.lod:
            for a in w.loop(8):
                w.rivet((.11*cos(a),.197+.11*sin(a),1.431),.014,Z,PLATE)
    else:
        w.bevel('Fuel tank',(-.273,.172,.523),(.41,.145,.747),'484345',DARK,.086,.016)
        for z in (.34,.738):
            w.plate('Tank hanger',(-.267,.096,z),(.423,.022,.051),CAST,BARE,.006)
    for k in range(4):
        w.pipe('Hard line',[(.64-k*.023,.202,-1.132),(.568-k*.018,.144,-.763),
               (.572-k*.018,.142,.702),(.56-k*.018,.16,1.186)],
               .0063,'96897e' if k<2 else '5d5b54',BRASS if k<2 else DARK,n=5,points=2)
    for z in (-.717,-.231,.58):
        w.plate('Hose retainer',(.545,.133,z),(.117,.029,.034),BLACK,RUBBER,.005)


def exhaust(w,sport,truck):
    for s in SIDES if sport else [1]:
        x=.266*s
        w.bevel('Embossed heat shield',(x,.158,.0),(.306,.037,2.117),CAST,BARE,.067,.01)
        w.pipe('Collector',[(x*.93,.221,-1.591),(x*1.29,.168,-1.18),
               (x,.117,-.86),(x,.115,.727),(x*1.24,.123,1.036),
               (x*1.47,.123,1.44),(x*1.25,.139,1.705)],.031,PIPE,BRASS,n=10,points=3)
        w.lathe('Catalyst',[(-.223,.029),(-.201,.033),(-.151,.063),
               (-.126,.073),(.143,.073),(.196,.039),(.218,.033)],
               '988371',BRASS,(x,.123,-.519),Z,12)
        for z in (-.66,-.383):
            w.flange('Weld',(x,.123,z),.014,.075,'715b48',BRASS,Z,12)
        if w.lod:
            for j in range(12):
                w.flange('Flex coupling',(x,.114,-.173+j*.011),.009,.037,
                         PLATE if j%3 else FRAME,BARE,Z,9)
            for j in range(9):
                for t in SIDES:
                    w.plate('Raised rib',(x+t*.096,.136,-.809+j*.194),(.036,.015,.158),'898677',BARE,.004)
            for z in (.281,.708):
                w.flange('Strap',(x,.115,z),.022,.039,BOLT,BARE,Z,10)
                w.plate('Clamp',(x,.121,z),(.144,.017,.016),FRAME,DARK,.002)
    w.bevel('Rear silencer',(0,.174,1.762),(.948,.165,.332),'777168',BARE,.071,.033)
    for x in (-.394,-.247,.247,.394):
        w.bevel('Crimp',(x,.174,1.762),(.025,.174,.342),PLATE,BARE,.01,.006)
    for s in SIDES:
        if truck and s<0:continue
        w.pipe('Return elbow',[(s*.34,.16,1.793),(s*.575,.156,1.811),(s*.666,.189,1.966),
               (s*.668,.235,2.184)],.038,'98938b',BARE,n=10)
        if sport:
            w.pipe('Second outlet',[(s*.534,.162,1.882),(s*.537,.191,2.097),
                   (s*.536,.216,2.186)],.037,PLATE,BARE,n=10)
        if w.lod:
            w.flange('Isolator',(s*.615,.175,1.851),.03,.063,SEAL,RUBBER,X,10)


if __name__=='__main__':
    for name in ('Floorpan','DualBank','TractionPack','LadderFrame'):
        for level in (0,2):
            w=Machine(name,level)
            truck=name=='LadderFrame'
            sport=name=='DualBank'
            shell(w,truck)
            if name=='TractionPack':
                battery(w)
            else:
                transmission(w,truck,sport)
                exhaust(w,sport,truck)
            w.exports(distance=.206,amount=.61)
