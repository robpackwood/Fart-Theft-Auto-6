"""Deli case, dry goods, cured sausages, loaves and jars of pickles."""
from displays import *
from vendor import till,BARS,CANE,BRICK,PINE,COGNAC
from tableware import plate

SAGELEAF='739122'
PICKLE='527018'
DILL='305024'
OAT='f4deaa'
CRUST='ca7d34'
MEAT='a63123'
FAT='efc6a7'
RIND='a33826'
GOUDA='f6b951'

def preserve(x,y,z,k):
    tone=(PICKLE,'ad2b12','cb8a1a',DILL)[k%4]
    lathe('Preserve',x,y,z,[(0,.058),(.013,.071),(.052,.072),(.177,.071),
          (.196,.064),(.206,.057),(.226,.058)],tone,2)
    for i in range(6):
        t=tau*i/6
        bead('Gherkin' if k%4==0 else 'Preserved vegetables',x+.05*sin(t),y+.099,z+.05*cos(t),
             (.024,rnd.uniform(.064,.088),.024),SAGELEAF if k%4==0 else tone,2)
    lathe('Lid',x,y+.211,z,[(0,.064),(.02,.064),(.023,.058)],GOLD,METAL)
    lathe('Paper seal',x,y+.069,z,[(0,.076),(.075,.076)],OAT,0)
    bead('Cartouche',x,y+.108,z+.076,(.042,.026,.003),PINE if k%2==0 else BRICK)
    block('Band',x,y+.108,z+.08,.055,.006,.004,WHITE,0)

def loaf(x,y,z,s=1.):
    bead('Loaf',x,y+.072*s,z,(.182*s,.088*s,.098*s),CRUST,CUT)
    for i in (-1,0,1):
        path=[]
        for t in range(-6,7):
            dx=.074*i+t*.005
            dz=t*.013
            dy=.088*sqrt(max(.0,1.-(dx/.182)**2-(dz/.098)**2))
            path.append((x+dx*s,y+(.071+dy)*s,z+dz*s))
        curve('Bakers score',path,.011*s,'f3c16f',CUT)

def salami(x,y,z,k):
    h=.381+.042*cos(k*4.)
    casing=('7f261d','952f28','b44532')[k%3]
    lathe('Dry cure',x,y-h,z,[(0,.006),(.008,.022),(.029,.054),(.068,.071),
        (.19,.075),(h-.076,.072),(h-.037,.056),(h-.012,.023),(h,.014)],casing,CUT)
    for i in range(4):
        ring(x,y-h*.5+(i-1.5)*.069,z,.074,.0022,CANE)
    for i in range(6):
        a=i*tau/6.
        curve('String',[(x+sin(a)*r,y-h+t,z+cos(a)*r) for r,t in
            ((.006,.002),(.071,.056),(.077,h*.5),(.072,h-.066),(.011,h))],.002,CANE)
    curve('Loop',[(x-.006,y-.011,z),(x-.041,2.371,z),(x,2.406,z),(x+.042,2.372,z),(x+.009,y,z)],.005,CANE)

def cheese(x,y,z,style):
    wax=(RIND,GOUDA,PINE)[style%3]
    lathe('Cheese wheel',x,y,z,[(0,.122),(.015,.144),(.081,.151),(.109,.147),(.126,.136),
        (.129,.112),(.129,.009)],wax,0)
    lathe('Band',x,y+.038,z,[(0,.153),(.065,.153)],OAT)
    bead('Creamery seal',x,y+.072,z+.153,(.04,.037,.005),BRICK,2)

def pastrami(x,y,z):
    first=len(kit.group.objects)
    bead('Peppered brisket',x,y+.066,z,(.111,.084,.134),'502317',CUT)
    for i in range(5):
        dy=i*.003
        dx=i*.006
        bead('Crust',x+dx,y+.067-dy,z+.091+i*.008,(.102,.077,.025),'72331f',CUT)
        bead('Pastrami',x+dx,y+.067-dy,z+.101+i*.008,(.09,.065,.024),'b95441',CUT)
    for j in range(9):
        t=j*1.48
        r=rnd.uniform(.011,.052)
        bead('Fleck',x+.029+sin(t)*r,y+.054+cos(t)*r,z+.155,(.007,.005,.003),FAT,0)
    turn_group(first,x,z,-.279)

def case(x,y,z):
    block('Slab',x,y+.025,z,2.064,.048,.522,STEEL,METAL)
    block('Base vent',x,y+.072,z+.243,2.029,.078,.047,'adb3ae',METAL)
    for i in range(43):
        block('Grille',x+(i-21)*.044,y+.073,z+.266,.026,.047,.004,'323737',METAL)
    for s in (-1.,1.):
        u=x+s*1.004
        curve('Arc',[(u,y+.021,z+.251),(u,y+.407,z+.247),(u,y+.538,z+.224),
            (u,y+.573,z+.162),(u,y+.574,z-.241)],.014,STEEL,METAL)
        rail((u,y+.032,z-.237),(u,y+.582,z-.237),.011,STEEL)
    for i in range(2):
        h=y+.127+i*.234
        block('Glass ledge',x,h,z,2.02,.015,.444,'648277',2)
        block('Price rail',x,h-.009,z+.232,2.027,.024,.017,STEEL,METAL)
        for j in range(5):
            u=x+(j-2)*.388
            block('Price ticket',u,h+.006,z+.25,.091,.057,.016,OAT)
            plate(u,h+.009,z,1.318)
            if i==0:
                if j%2:pastrami(u,h+.032,z)
                else:cheese(u,h+.028,z,j)
            elif j in (1,2):
                for s in (-1,1):
                    loaf(u+s*.084,h+.027,z,.511)
                loaf(u,h+.101,z-.021,.473)
            else:loaf(u,h+.025,z,.946)
    block('Stainless canopy',x,y+.594,z-.036,2.065,.041,.475,STEEL,METAL,.018)
    block('Cabinet light',x,y+.569,z+.16,2.01,.016,.045,LIGHT,GLOW)
    area(x,y+.552,z+.124,4.8,1.964,.075,(1.,.854,.626),(x,y+.213,z-.166))

def deli():
    shell('Delicatessen',15,'415349')
    tiling(.967,2.81,('e1d6bf','d7cfb9','ddd6c6','e1dac7'),.236)
    counter(.924,-1.019)
    for j in range(3):
        h=1.217+j*.402
        for side in (-1,1):
            shelf(side*1.257,h,1.259)
            for i in range(6):
                x=side*1.257+(i-2.5)*.193
                preserve(x,h+.029,-1.242,(i//3+int(side)+j)%4)
    for x in (-.53,.53):rail((x,2.388,-.939),(x,2.952,-.939),.009,STEEL)
    rail((-.583,2.371,-.939),(.583,2.371,-.939),.017,STEEL)
    for k in range(6):
        salami((k-2.5)*.181,2.241-.084*cos(k*2.51),-.939,k)
    for k in range(5):
        x=(k-2)*.366
        if k in (0,1):
            for j in range(3-k):
                cheese(x,.95+j*.129,-.946,k+j)
        elif k==2:
            plate(x,.954,-.918,1.37)
            pastrami(x,.998,-.938)
        else:
            for j in range(2):
                loaf(x,.971+j*.151,-.969,.853+j*.13)
    w.plane=1
    counter(.774,.714)
    case(-.545,.802,.726)
    till(.966,.802,.701,'6c231c')
    for h in range(2):cheese(1.586,.802+.13*h,.723,h)
    for x in (-1.187,-.436,.303,1.219):
        pendant(x,1.904,.856,PINE,.846)
    area(-.72,1.739,2.314,23.,1.54,.28,(1.,.873,.713),(.2,.91,.739))

if __name__=='__main__':shoot({15:deli})
