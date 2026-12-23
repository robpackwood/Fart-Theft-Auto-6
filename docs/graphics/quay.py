"""Harbour castings and work lights. +X faces out to sea on the right."""
import sys
from math import cos, sin, pi
from metalwork import Machine, X, Y, Z, COAT, DARK, BARE, RUBBER, PAPER, AMBER, RED, WHITE
from metalwork import STEEL, RIM, SOOT, TIRE, BLACK, IRON, STRIPE, CREAM
CAST, WARNING, LENS = 14, 15, 16
CONCRETE, FOG, GUN, BOLT = 'a09988', '929998', '373f40', '959991'
BUFF, FIRE, GUARD, HAZE = 'f7ba39', 'fe310b', 'ffede0', 'c4d7df'


class Quay(Machine):
    def item(self,name,p,size,c,slot=DARK,r=.0,rot=.0,axis=Y):
        self.plate(name,p,size,c,slot,r if self.lod==2 else 0.,rot,axis)

    def kerb(self):
        # Section profile has a battered face, drainage toe and sloping
        # shoulders. Keep the silhouette in the long shots.
        profile=[(-.539,.013),(-.539,.208),(-.5,.258),(-.383,.447),
                 (-.322,.932),(-.264,1.01),(.389,1.01),(.467,.938),(.519,.0)]
        rows=[]
        for z,scale in ((-1.58,.972),(-1.546,1.),(1.546,1.),(1.58,.972)):
            if self.lod==0 and scale==1.:continue
            rows.append([(x*scale,y*scale,z) for x,y in profile])
        self.loft('Cast barrier',rows,CONCRETE,CAST,flat=True)
        self.item('Metal footing',(-.007,.064,0),(1.116,.185,3.159),GUN)
        self.item('Chevron reflector',(-.379,.744,0),(.062,.204,.755),SOOT,DARK,.015,-.118,Z)
        self.item('Amber lens',(-.414,.743,0),(.028,.121,.642),BUFF,AMBER,.008,-.118,Z)
        if self.lod:
            for s in (-1,1):
                self.item('Scupper',(-.556,.108,s*1.068),(.027,.133,.364),BLACK)
                self.item('Galvanised guard',(-.564,.185,s*1.068),(.046,.038,.413),STEEL,BARE)
                if self.lod==2:
                    for i in (-1,1):
                        self.rivet((-.39,.734,s*.343),.026,(-1,0,0),RIM)
                        self.item('Slat',(-.576,.109,s*1.068+.074*i),(.022,.123,.024),STEEL,BARE)
            for i in range(6):
                self.item('Prism',(-.431,.746,-.255+.102*i),(.011,.116,.009),CREAM,PAPER)

    def fender(self):
        # Wet rubber fenders are wider at the waterline than at the cap.
        n=self.count(8,12,20)
        p=(.803,0,0)
        self.lathe('Guide pile',[(-4.71,.579),(-.02,.572),(.449,.524),(.612,.461)],GUN,DARK,p,sides=n)
        profile=[(-3.791,.729),(-3.712,.819),(-.511,.819),(-.35,.723)]
        self.lathe('Fender',profile,TIRE,RUBBER,p,sides=n)
        self.flange('Crown',(p[0],.652,0),.216,.581,BUFF,WARNING,Y,n=n)
        for y in (-.316,.452):
            self.flange('Retainer',(p[0],y,0),.115,.607,STEEL,BARE,Y,n=n)
        if self.lod:
            for i in range(-3,4):
                a=i*.483
                self.item('Vertical buffer',(.803+cos(a)*.834,-2.064,sin(a)*.834),
                          (.078,3.169,.157),TIRE,RUBBER,.028,-a)
            for y in (-3.6,-1.326,-.698):
                self.flange('Buffing ring',(p[0],y,0),.149,.874,SOOT,RUBBER,Y,n=n)
        # Bitts and fairlead sit on the outboard pile head. The lamp base
        # is separate, bolted into the concrete kerb.
        self.item('Cleat footing',(.944,.799,0),(.67,.131,.897),IRON,BARE,.034)
        for s in (-1,1):
            self.flange('Bitt',(.966,1.008,.239*s),.396,.118,GUN,DARK,Y,n=n)
            self.flange('Lip',(.966,1.212,.239*s),.094,.161,BUFF,WARNING,Y,n=n)
            if self.lod==2:
                for x in (.718,1.17):
                    self.rivet((x,.871,.312*s),.049,Y,STEEL)
        self.item('Beacon shoe',(.041,1.038,.793),(.396,.084,.396),IRON,BARE,.013)
        q=(.041,1.076,.793)
        self.lathe('Beacon collar',[(0,.188),(.096,.171),(.116,.154)],GUN,DARK,q,sides=n)
        self.lathe('Lens',[(.097,.136),(.339,.136),(.393,.1)],FIRE,RED,q,sides=n)
        self.flange('Cap',(.041,1.469,.793),.058,.139,IRON,BARE,Y,n=n)
        if self.lod:
            for a in self.loop(4):
                self.item('Lighthouse cage',(.041+.137*cos(a),1.329,.793+.137*sin(a)),(.024,.31,.024),IRON,BARE)
            for y in (1.261,1.34):
                self.flange('Prismatic ring',(.041,y,.793),.021,.148,'ff5f1c',RED,Y,n=n)


    def mast(self):
        n=self.count(8,14,22)
        self.item('Socket plate',(.044,1.058,0),(.509,.127,.518),IRON,BARE,.024)
        self.lathe('Jacket',[(1.089,.195),(1.309,.174),(1.967,.152),(2.055,.109)],BUFF,WARNING,sides=n)
        self.lathe('Spun pole',[(1.955,.124),(7.791,.079),(8.158,.073)],FOG,BARE,sides=n)
        for y,r in ((1.413,.179),(1.873,.168),(6.687,.126),(7.694,.11)):
            self.flange('Cuff',(0,y,0),.089,r,GUN,DARK,Y,n=n)
        if self.lod:
            self.item('Wiring door',(-.112,2.321,0),(.057,.46,.169),IRON,BARE,.018)
            for s in (-1,1):
                for t in (-1,1):
                    self.rivet((.042+s*.191,1.125,t*.191),.039,Y,BOLT)
                self.rivet((-.149,2.321+s*.159,0),.017,(-1,0,0),RIM)
        self.pipe('Gooseneck',[(0,7.994,0),(-.033,8.233,0),(-.244,8.402,0),
                          (-.661,8.50,0),(-1.34,8.546,0)],.081,FOG,BARE,n=n)
        self.tube('Stay',[(0,7.139,0),(-.953,8.518,0)],.043,STEEL,BARE,n=6)
        self.flange('Driver',(-1.231,8.51,0),.467,.153,GUN,DARK,X,n=n)
        if self.lod:
            self.pipe('Cable',[(-.078,7.516,0),(-.571,7.921,0),(-1.137,8.011,0),
                       (-1.495,8.253,0)],.024,BLACK,RUBBER,n=5)
        start=len(self.parts)
        self.bevel('Cast housing',(0,.008,0),(1.612,.31,.903),GUN,DARK,.067,.029)
        self.bevel('Dielectric',(0,-.14,0),(1.54,.107,.823),FOG,BARE,.058,.015)
        self.item('Inset',(0,-.207,0),(1.476,.073,.719),BLACK,DARK,.027)
        for s in (-1,1):
            at=.362*s
            self.item('Flood lens',(at,-.239,0),(.652,.036,.608),HAZE,LENS,.013)
            if self.lod:
                for x in range(3):
                    for z in range(3):
                        p=(at+.185*(x-1),-.259,(z-1)*.184)
                        self.flange('LED optic',p,.054,.072,GUARD,WHITE,Y,n=self.count(4,6,10))
                        if self.lod==2:
                            self.flange('Trim',p,.022,.082,RIM,BARE,Y,n=10)
                for i in range(8):
                    self.item('Heat sink',(at+(i-3.5)*.084,.177,0),(.028,.137,.745),GUN,DARK,.006)
        self.move(start,(-2.022,8.526,0),Z,-.219)


if __name__=='__main__':
    for name in sys.argv[1:] or ['PierKerb','PierFender','PierLight']:
        for lod in range(3):
            w=Quay(name,lod)
            {'PierKerb':w.kerb,'PierFender':w.fender,'PierLight':w.mast}[name]()
            w.contact(.155,.503,skip=(RED,WHITE,AMBER,LENS))
            w.export()
