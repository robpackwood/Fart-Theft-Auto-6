"""Reusable street retail props and a turn-of-the-century register."""
from displays import *

BOTTLE='173828'
BARS='b7874b'
KRAFT='af7853'
PAPER='ece4ce'
PINE='204139'
WINE='381426'
COGNAC='743014'
COBALT='172b3d'
BRICK='952a19'
CANE='d8ae7a'
BAGS=('355055','884534','edcc9d','b18155','6d2f27','4e3428','4c6550','b78e71')

def till(x,y,z,paint):
    first=len(kit.group.objects)
    block('Base skirt',x,y+.023,z,.548,.046,.426,WALNUT,WOOD,.016)
    block('Cash drawer',x,y+.086,z,.511,.089,.407,paint,2,.011)
    block('Drawer panel',x,y+.082,z+.2,.483,.066,.017,TEAK,WOOD)
    for dx in (-.21,.21):bolt(x+dx,y+.083,z+.212,.007,BARS)
    rail((x-.084,y+.084,z+.24),(x+.084,y+.084,z+.24),.006)
    for dx in (-.084,.084):rail((x+dx,y+.084,z+.211),(x+dx,y+.084,z+.24),.006)
    for s in (-1.,1.):
        def side(u,v):
            return (x+s*(.233+.023*u),y+.132+.092*v+.209*v*(1.-u)**.5,z-.18+.363*u)
        grid('Scroll cheek',side,11,5,paint,2,.016)
        curve('Gilt edge',[side(i/21,1.) for i in range(22)],.007,GOLD,METAL)
    block('Case',x,y+.231,z-.053,.466,.202,.247,paint,2,.029)
    block('Rounded cover',x,y+.335,z-.108,.459,.153,.155,paint,2,.043)
    block('Keyboard',x,y+.218,z+.059,.471,.076,.309,INK,2,.023,-.49)
    for j in range(4):
        for k in range(9):
            u=x+(k-4)*.048
            h=y+.204+j*.032
            p=z+.186-j*.057
            cord('Key stem',(u,h-.048,p-.02),(u,h,p),.006,GOLD,METAL)
            bead('Key cap',u,h,p,(.016,.008,.019),BRICK if k==0 else PAPER,2)
    block('Accumulator',x,y+.456,z-.118,.367,.131,.125,paint,2,.036)
    block('Brass beading',x,y+.449,z-.049,.313,.088,.017,BARS,METAL,.005)
    block('Indicator',x,y+.451,z-.037,.295,.072,.013,DARKENED,2,.004)
    for k in range(5):
        block('Counter wheel',x+(k-2)*.045,y+.451,z-.027,.035,.048,.014,PAPER,2)
    for s in (-.184,.184):
        for h in (.34,.374):
            bolt(x+s,y+h,z-.028,.008,BARS)
    curve('Crank',[(x+.244,y+.305,z-.084),(x+.29,y+.305,z-.084),(x+.29,y+.43,z-.007),(x+.365,y+.43,z-.007)],.009,BARS,METAL)
    bead('Ivory handle',x+.352,y+.43,z-.007,(.041,.017,.017),PAPER,2)
    turn_group(first,x,z,-.137)

DARKENED='141c1b'

def houseplant(x,y,z,scale=1.,glaze='1a5254'):
    lathe('Pot',x,y,z,[(a*scale,b*scale) for a,b in [(0,.103),(.013,.113),(.156,.136),(.171,.141),(.175,.151),(.203,.152),(.207,.138),(.2,.131)]],glaze,PORCELAIN)
    lathe('Soil',x,y+.194*scale,z,[(0,.13*scale),(.003,.131*scale)],'301910',CUT)
    for i in range(24):
        a=i*2.399
        level=(i+.5)/24.
        h=.483-.357*level+rnd.uniform(-.04,.041)
        width=rnd.uniform(.037,.059)
        reach=.049+.231*level
        color=rnd.choice(['154c22','476527','2a723d','375731','607d21'])
        def leaf(u,v):
            edge=u*2.-1.
            wide=width*edge*sin(v*pi)**.85
            turn=a+.287*sin(pi*v)
            r=.029+reach*v
            up=.172+h*v**.77+.14*sin(pi*v*.79)-.135*level*v**3+.025*edge**2*sin(pi*v)
            return x+scale*(r*cos(turn)-wide*sin(turn)),y+scale*up,z+scale*(r*sin(turn)+wide*cos(turn))
        grid('Philodendron',leaf,8,20,color,2,.001)
        curve('Midrib',[leaf(.5,k/16.) for k in range(16)],.0016*scale,'68753a')

def carton(x,y,z,width,height,depth,tone,bow=False):
    first=len(kit.group.objects)
    block('Carton',x,y+height*.5,z,width,height,depth,tone,CUT,.006)
    block('Overcap',x,y+height-.023,z,width+.009,.049,depth+.008,tone,CUT,.007)
    block('Fold',x,y+height-.047,z+depth*.5,width,.004,.003,WALNUT)
    if bow:
        dye=rnd.choice((GOLD,RED,'78434b','25494e'))
        block('Ribbon',x,y+height*.5,z,.039,height+.01,depth+.016,dye,CLOTH,.004)
        block('Cross band',x,y+height*.468,z,width+.005,.023,depth+.011,dye,CLOTH,.004)
        for s in [-1,1]:
            def loop(u,v):
                return x+s*width*.138*(1.-cos(tau*u)), y+height+.016+sin(pi*u)*(.041+.026*cos(pi*u)),z+(v-.5)*.026
            grid('Bow',loop,20,3,dye,CLOTH,.003)
    else:
        block('Sealing tape',x-.028,y+height-.036,z+depth*.5+.004,.041,.078,.008,'d3b588')
        block('Tape',x-.028,y+height+.003,z,.041,.006,depth+.011,'d3b588')
        block('Invoice',x+width*.138,y+.086,z+depth*.5+.002,.119,.084,.005,PAPER)
        for k in range(8):
            block('Barcode',x+width*.138-.039+k*.009,y+.072,z+depth*.5+.005,.005,.024,.002,INK)
    turn_group(first,x,z,rnd.uniform(-.061,.061))

def wall_unit(y=.865):
    block('Panel',0,1.611,-1.427,3.941,2.404,.132,WALNUT,WOOD)
    for i in range(5):
        x=(i-2)*.929
        block('Pilaster',x,1.581,-1.183,.066,2.177,.449,TEAK,WOOD)
        block('Bead',x,1.581,-.951,.022,2.177,.017,GOLD,METAL)
    for i in range(4):
        shelf(0,y+i*.482,3.718,.492)
    for j in range(4):
        x=(j-1.5)*.929
        for h in (.447,.662):
            block('Cupboard',x,h,-1.102,.841,.203,.425,'70422b',WOOD)
            block('Escutcheon',x,h,-.886,.161,.069,.016,GOLD,METAL)
            bead('Pull',x,h,-.867,(.063,.025,.031),BARS,METAL)

def parcels():
    shell('Parcel counter',8,'28373a')
    wall_unit()
    for j in range(3):
        for k in range(4):
            for n in (-1,1):
                x=(k-1.5)*.929+n*.205
                high=.897+j*.482
                for count in range(1 if (k+j)%3==0 else 2):
                    h=rnd.uniform(.24,.361) if (k+j)%3==0 else rnd.uniform(.134,.194)
                    carton(x,high,-1.19,.372,h,.334,rnd.choice((KRAFT,CANE,'cf9661','965a36')))
                    high+=h+.004
    w.plane=1
    counter(.852,.628)
    till(.561,.88,.667,PINE)
    houseplant(1.278,.88,.714,.923,'aa5f44')
    for x,c in [(-1.238,'6d2730'),(-.868,'e2bc83'),(-.477,PINE)]:
        h=rnd.uniform(.147,.269)
        carton(x,.88,.717,.325,h,.313,c,True)
        if x<-.76:carton(x,.888+h,.701,.269,h*.83,.264,rnd.choice(BAGS),True)
    for x in (-1.226,.024,1.292):
        pendant(x,1.867,.496,PINE,.868)
    area(-.272,1.571,2.246,18.,1.483,.386,(1.,.777,.551),(.22,1.072,.637))

if __name__=='__main__':shoot({8:parcels})
