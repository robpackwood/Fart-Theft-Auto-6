"""Commercial front-loaders. The glass shader rotates only the laundry."""
from displays import *

ENAMEL='d2dad9'
CYAN='19585b'
AQUA='79ffd8'
DARK='111724'
LACQUER='104552'
SOCKS=('ece6cd','be5558','ddddcd','386e86','72b8aa','f8dfa3','54849b','223b59')

def axial(name,x,y,z,profile,color,finish=0,n=48):
    # Rotational profiles on the vertical face of the machine.
    obj=component(kit.turned(name,(0,0,0),profile,n,color,finish,rounded=True))
    obj.location=(x,-z,y)
    obj.rotation_euler.x=pi*.5
    return obj

def readout(x,y,z,value):
    block('Smoked acrylic',x,y,z,.176,.086,.016,DARK,2,.008)
    for i,v in enumerate(value):
        u=x+(i-1.5)*.039+(.004 if i>1 else -.004)
        for k in ('abcdef','bc','abged','abgcd','fgbc','afgcd','afegdc','abc','abcdefg','abcdfg')[v]:
            dx,dy,horizontal={'a':(0,1,1),'b':(1,.5,0),'c':(1,-.5,0),'d':(0,-1,1),
                              'e':(-1,-.5,0),'f':(-1,.5,0),'g':(0,0,1)}[k]
            block('LED segment',u+dx*.012,y+dy*.026,z+.009,.021 if horizontal else .004,
                  .004 if horizontal else .023,.006,AQUA,GLOW,.002)
    for t in (-1,1):
        bolt(x,y+t*.011,z+.011,.0036,AQUA)

def drum(x,y,z,index):
    axial('Tub',x,y,z,[(0,.394),(.031,.399),(.047,.373),(.048,.348),(.037,.002)],DARK,0,72)
    axial('Chrome bezel',x,y,z,[(.032,.381),(.068,.376),(.081,.36),(.088,.334),(.086,.312),
        (.072,.301),(.057,.296),(.054,.277),(.035,.281)],SILVER,METAL,96)
    axial('Seal',x,y,z,[(.052,.299),(.07,.297),(.072,.282),(.075,.271),(.068,.264),(.067,.001)],'122932',2,72)
    # Cloth sits in the front plane texture under a fixed specular highlight.
    # A 256 mm inner radius leaves the rubber seal clear at all viewing angles.
    bead('Folded sheet',x,y,z+.063,(.193,.211,.047),'305577',CLOTH)
    for j in range(5):
        a=(j+index*.52)*tau/5
        angle=rnd.uniform(1.06,2.334)
        sway=rnd.uniform(-.43,.521)
        offset=rnd.uniform(-.082,.031)
        depth=rnd.uniform(.046,.091)
        def cloth(u,v):
            t=a+(u-.5)*angle+sin(v*3.8)*sway
            d=.052+.177*v+offset*(1.-v)*.41+.009*sin(6*u+2.*v)+.011*cos(7.*u+3.*v)
            furrow=sin(13.*u+6*v+a)*.011+sin(34*u-3*v+a)*.004
            rise=depth*sin(pi*u)**.5*sin(pi*v)**.25
            return (x+cos(t)*d,y+sin(t)*d,z+.088+rise+furrow)
        fabric=grid('Wet cotton',cloth,23,18,SOCKS[((0,4,3,0,1),(5,7,2,3,7))[index][j]],CLOTH,.003)
        fabric.modifiers['Cloth thickness'].use_even_offset=False
    block('Hinge',x-.379,y,z+.051,.069,.194,.069,STEEL,METAL,.015)
    for h in (-.067,.067):
        bolt(x-.388,y+h,z+.088,.008,INK)
    curve('Handle',[(x+.335*cos(t),y+.335*sin(t),z+.085+.06*cos(3.2*t)) for t in
                     (i*.047 for i in range(-10,11))],.019,INK,2)

def washer(x,base,z,index):
    block('Industrial enamel',x,base+.668,z-.455,1.167,1.337,.909,ENAMEL,PORCELAIN,.036)
    block('Base panel',x,base+.114,z+.002,1.139,.221,.037,'99a6aa',METAL,.012)
    for h in (.224,1.088,1.279):
        block('Separation',x,base+h,z+.003,1.149,.01,.008,'44515e',METAL)
    for s in (-1,1):
        for i in range(7):
            block('Cool air vent',x+.39*s,base+.038+i*.021,z+.021,.248,.009,.005,DARK,0,.004)
    knob_y=base+1.187
    block('Fascia',x,knob_y,z+.009,1.156,.186,.043,LACQUER,2,.015)
    readout(x-.169,knob_y,z+.034,(0,2+index,1,4+index))
    block('Coin unit',x-.417,knob_y,z+.038,.223,.139,.031,STEEL,METAL)
    block('Slot',x-.458,knob_y,z+.056,.012,.079,.006,INK)
    axial('Coin return',x-.383,knob_y,z+.054,[(0,.035),(.016,.034)],STEEL,METAL)
    for i in range(5):
        u=x+.005+i*.064
        axial('Push button',u,knob_y-.007,z+.032,[(0,.021),(.006,.022),(.009,.018)],SILVER,METAL)
        axial('Pilot',u,knob_y+.041,z+.031,[(0,.007),(.004,.007)],'ff8c3b' if i==3-index else '688b84',GLOW if i==3-index else 0)
    axial('Selector',x+.413,knob_y,z+.033,[(0,.061),(.015,.062),(.043,.051),(.052,.045),(.052,.001)],STEEL,METAL)
    for j in range(-5,6):
        t=j*.43
        bolt(x+.413+.076*sin(t),knob_y+.076*cos(t),z+.032,.004,WHITE)
    block('Index',x+.413,knob_y+.033,z+.087,.004,.022,.005,DARK)
    block('Lid',x,base+1.352,z-.455,1.178,.044,.938,STEEL,METAL,.015)
    drum(x,base+.654,z+.002,index)

def soap(x,y,z,c,s=1.):
    lathe('Detergent',x,y,z,[(h*s,r*s) for h,r in [(0,.071),(.011,.079),(.143,.083),
        (.223,.071),(.254,.064),(.272,.033),(.297,.031)]],c,2)
    lathe('Cap',x,y+.285*s,z,[(0,.039*s),(.045*s,.039*s)],WHITE,2)
    lathe('Wrap',x,y+.044*s,z,[(0,.084*s),(.111*s,.084*s)],WHITE)
    bead('Roundel',x,y+.099*s,z+.084*s,(.044*s,.045*s,.008*s),c,2)
    curve('Handle',[(x+dx*s,y+h*s,z) for dx,h in ((.053,.247),(.094,.241),(.115,.166),(.07,.136))],.012*s,c,2)

def towels(x,y,z,count):
    for i in range(count):
        start=len(kit.group.objects)
        c=rnd.choice(SOCKS)
        block('Turkish cotton',x,y+i*.071+.036,z,.382,.073,.411,c,CLOTH,.035)
        block('Woven band',x,y+i*.071+.038,z+.206,.33,.012,.005,WHITE,CLOTH,.002)
        turn_group(start,x,z,rnd.uniform(-.056,.056))

def laundry():
    shell('Laundrette',10,'697c82')
    tiling(.731,2.957,('3d7b7e','3c7471','2d686b','44828b'),.273)
    for s in (-1.,1.):
        x=s*.938
        for h in (.851,1.392,1.954,2.461):
            shelf(x,h,1.807,.525)
        for j in range(3):
            for k in range(4):
                if (k+j+int(s))%3==0:
                    for r,c in enumerate((CYAN,'d9784b')):
                        soap(x+.405*(k-1.5)+r*.188-.095,.883+j*.551,-1.202,c,1.13)
                else:towels(x+.405*(k-1.5),.883+j*.551,-1.209,rnd.randint(3,5))
    w.plane=1
    # Centre heights and spacing match the two circular masks in shop_window.
    block('Plinth',0,.202,.418,2.586,.404,1.048,'31424c',METAL)
    for i,x in enumerate((-.629,.629)):
        washer(x,.405,.856,i)
    towels(-.971,1.779,.613,3)
    soap(.858,1.779,.642,'e78336')
    soap(1.053,1.779,.627,'2f9590',.88)
    for s in (-1,1):
        x=1.625*s
        for u in (-1,1):
            rail((x+.204*u,.401,.734),(x+.204*u,2.181,.734),.018,STEEL)
        for j in range(4):
            y=.551+j*.373
            block('Wire shelf',x,y,.583,.404,.035,.395,STEEL,METAL)
            towels(x,y+.02,.547,4)
    area(-.083,2.65,2.181,103.,2.433,.344,(.85,.929,1.),(0.,1.28,.638))

if __name__=='__main__':shoot({10:laundry})
