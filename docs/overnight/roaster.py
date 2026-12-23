"""Coffee bags, burr grinder, lever espresso machine and pottery."""
from displays import *
from tableware import cup,plate,urn

FOREST='173b36'
PORT='851f1a'
OAT='dabe93'
MOKA='59281c'

def bag(x,y,z,color,band):
    first=len(kit.group.objects)
    def body(u,v):
        a=tau*u
        cx=sin(a)
        cz=cos(a)
        wrinkle=.003*sin(12*a+v*4)+.004*cos(7*a+v*6)+.002*cos(9*v+4*a)
        w=.105+.006*v+.009*sin(pi*v*2)+wrinkle
        d=(.086+.006*sin(pi*v*3)+wrinkle)*(1.-.862*v**3)
        return x+w*cx/max(.0001,abs(cx))**.59,y+.291*v,z+d*cz/max(.0001,abs(cz))**.59
    grid('Folded foil',body,48,16,color,0)
    block('Crimp',x,y+.295,z,.234,.018,.028,color,0,.005)
    block('Clip',x,y+.283,z+.018,.138,.013,.005,GOLD,METAL)
    def label(u,v):return body((u-.5)*.14,.186+.45*v)
    grid('Paper label',lambda u,v:tuple(c+(.004 if n==2 else 0.) for n,c in enumerate(label(u,v))),13,12,band,0,.002)
    bead('Roast stamp',x,y+.122,z+.089,(.021,.032,.009),GOLD,METAL)
    turn_group(first,x,z,rnd.uniform(-.19,.19))

def dial(x,y,z,r):
    for d,ratio,c,m in [(0,1.,STEEL,METAL),(.005,.89,INK,0),(.01,.803,WHITE,0)]:
        p=lathe('Pressure gauge',0,0,0,[(0,ratio*r),(.014,r*ratio)],c,m)
        p.location=(x,-z-d,y)
        p.rotation_euler.x=pi*.5
    for i in range(-4,5):
        s=sin(i*.584)
        c=cos(i*.584)
        cord('Dial markings',(x+s*r*.521,y+c*r*.521,z+.026),(x+s*r*.744,y+c*r*.744,z+.026),.002,INK)
    cord('Needle',(x,y,z+.027),(x+r*.443,y+r*.45,z+.027),.003,RED)

def machine(x,y,z):
    block('Machine',x,y+.236,z-.119,1.154,.457,.203,PORT,2,.052)
    block('Rack',x,y+.049,z,1.17,.071,.506,SILVER,METAL,.026)
    block('Rack inset',x,y+.037,z+.253,1.099,.027,.009,INK,2)
    for i in range(48):
        block('Vent',x+(i-23.5)*.022,y+.038,z+.259,.012,.02,.004,STEEL,METAL)
    block('Mirrored back',x,y+.203,z-.013,1.027,.228,.046,STEEL,METAL)
    block('Enamel',x,y+.407,z,1.22,.209,.47,PORT,2,.046)
    block('Hood edge',x,y+.507,z,1.186,.037,.471,GOLD,METAL,.018)
    for k in (-1,0,1):
        u=x+k*.291
        lathe('Head',u,y+.223,z+.128,[(0,.033),(.028,.043),(.042,.076),(.059,.077),(.067,.101),(.093,.099)],STEEL,METAL)
        ring(u,y+.279,z+.128,.077,.008,INK)
        rail((u,y+.277,z+.154),(u+.039,y+.274,z+.242),.015,STEEL)
        cord('Portafilter',(u+.03,y+.274,z+.231),(u+.115,y+.251,z+.433),.021,INK,2)
        cup(u,y+.084,z+.128)
        block('Console',u,y+.399,z+.235,.222,.073,.012,INK,2)
        for i in (-2,-1,0,1,2):
            block('Switch',u+.038*i,y+.399,z+.246,.021,.034,.014,'ffd78f' if i==k else WHITE,3 if i==k else 0,.005)
        for i in range(2+abs(k)):
            cup(u,y+.527+i*.093,z+.043,WHITE,-1)
    for k in (-1,1):
        dial(x+k*.486,y+.407,z+.23,.068)
        curve('Steam wand',[(x+k*.466,y+.316,z+.167),(x+k*.484,y+.261,z+.273),
            (x+k*.516,y+.161,z+.301),(x+k*.487,y+.108,z+.337)],.009,STEEL,METAL)
        rail((x+k*.566,y+.503,z+.196),(x+k*.566,y+.576,z+.196),.009)
    rail((x-.567,y+.571,z+.196),(x+.567,y+.571,z+.196),.009)

def grinder(x,y,z):
    block('Base',x,y+.033,z,.268,.061,.301,INK,2,.026)
    lathe('Motor',x,y+.06,z,[(0,.114),(.147,.124),(.17,.128),(.218,.101),(.334,.101),(.351,.079)],'284138',2)
    for h in (.228,.399):ring(x,y+h,z,.106,.008,STEEL)
    lathe('Hopper',x,y+.419,z,[(0,.061),(.137,.13),(.369,.13)],MOKA,PORCELAIN)
    for i in range(140):
        d=rnd.uniform(.101,.344)
        a=rnd.uniform(-1.5,1.5)
        r=.129-.23*max(.145-d,0.)
        bead('Bean',x+r*sin(a),y+.419+d,z+r*cos(a),(.008,.006,.005),rnd.choice(['4e2210','743a23','663318']),2)
    lathe('Hopper lid',x,y+.788,z,[(0,.137),(.022,.137),(.03,.036)],INK,2)
    block('Chute',x,y+.236,z+.149,.084,.112,.096,STEEL,METAL,.022,-.346)

def roaster():
    shell('Roaster',12,'183427')
    tiling(.943,2.68,('17342e','21443c','314539','2c4b42'),.248)
    for x in (-1.21,0.,1.21):
        for y in (1.158,1.597,2.044,2.51):
            shelf(x,y,1.18)
        for j in range(3):
            for k in range(4):
                color=(OAT,'b37c53',MOKA,WHITE)[(j+round(x)+k//3)%4]
                band=(PORT,FOREST,'cb8d38')[(j+round(x)+1)%3]
                bag(x+(k-1.5)*.274,1.189+j*.444,-1.258,color,band)
    counter(.944,-.947)
    w.plane=1
    counter(.914,.69)
    machine(-.726,.942,.737)
    grinder(.159,.942,.755)
    urn(1.29,.942,.794,'b77447')
    for x in (.608,.892):
        for i in range(6):
            plate(x,.941+i*.018,.794,.861)
        for i in range(2):
            cup(x,1.05+i*.093,.794,FOREST)
    for x in (-1.479,-.078,1.457):
        pendant(x,1.992,.87,'c29458',.811)
    area(-.122,1.85,2.361,24.,1.833,.348,(1.,.897,.722),(-.5,1.166,.646))

if __name__=='__main__':shoot({12:roaster})
