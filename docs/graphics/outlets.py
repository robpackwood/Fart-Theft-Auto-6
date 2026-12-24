"""Rolled exhaust lips. Each sample is centred on a 450 mm jig."""
from math import cos,sin,tau,hypot,atan2
from metalwork import Machine, X,Y,Z, DARK,BARE,RUBBER,BRASS,CHROME
from sculpt import rgb,mix,smooth

def jacket(w,index,r,name,material,age=False):
    x=.45*index
    wall=.006 if age else .009
    n=w.count(14,24,40)
    lip='b9b3af' if age else 'e0e4df'
    black='181b20'
    def color(p):
        u,y,z=p[0]-x,p[1],p[2]
        a=atan2(y,u)
        width=r-hypot(u,y)
        inside=smooth(.002,wall,width)
        side=mix(rgb('716864' if age else '757f88'),rgb(lip),smooth(-.018,-.002,z))
        hot=smooth(-.04,-.016,z)*(1.-smooth(-.012,-.004,z))
        scale=.28+.34*sin(3.*a+.91)+.34*cos(13.*a-z*91.)
        coat=mix(side,rgb('623e2d' if age else '827051'),hot*(.68+.26*scale))
        tint=mix(coat,rgb('424c69'),hot*.35*(1.-scale)) if not age else coat
        tint=mix(tint,rgb(black),inside*(1.-.18*smooth(-.007,.0,z)))
        return mix(tint,rgb('4c3f36'),(.36 if age else .18)*(1.-smooth(-.92,-.58,y/r)))
    # A thin rolled shell remains open. A smaller inner bore, a bead
    # and seam protection are separate from the heat-discoloured outer wall.
    if w.lod:
        section=[(-.071,r-.001),(-.059,r),(-.023,r),(-.015,r),
             (-.009,r),(-.004,r),(-.0018,r-.0006),(-.0005,r-.002),
             (.0,r-.0034),(-.0006,r-wall+.001),(-.002,r-wall),
             (-.006,r-wall),(-.017,r-wall),(-.043,r-wall),(-.071,r-wall)]
    else:
        section=[(-.056,r),(-.003,r),(.0,r-.002),(-.001,r-wall),(-.056,r-wall)]
    w.lathe(name,section,lip,material,(x,0,0),Z,n,loop=True,shade=color)
    if w.lod:
        w.lathe('Carbon band',[(-.038,r-wall+.001),(-.012,r-wall+.001),
               (-.012,r-wall-.0007),(-.038,r-wall-.0007)],'242528',DARK,(x,0,0),Z,n,loop=True)
        w.lathe('Clamp',[(.0,r-.001),(.003,r+.002),(.013,r+.0021),
                 (.015,r-.001)],'7c7770',BARE,(x,0,-.064),Z,24,loop=True)
        if index in (1,3):
            # Shallow perforations around the resonator sleeve.
            for j in range(18):
                a=tau*j/18
                ax=(cos(a),sin(a),0)
                pos=(x+ax[0]*(r-wall-.0009),ax[1]*(r-wall-.0009),-.018)
                w.lathe('Absorber hole',[(-.0002,.0024),(.00033,.0024)],'090b0c',RUBBER,pos,ax,6)
            w.plate('Folded tab',(x,-r,-.031),(.009,.0013,.041),'636060',BARE)
    # Black end of the sleeve lies 4 cm inside the rim.
    w.lathe('Inside elbow',[(-.046,r-wall+.001),(-.041,r-wall+.001)],'101115',RUBBER,(x,0,0),Z,n)
    if index in (2,4):
        # The two earlier sedans route beneath the crash bar. The 4x4
        # has a new visible elbow and vibration isolation above the axle.
        scale=-1 if index==4 else 1
        w.pipe('Bent joint',[(x,0,-.054),(x,0,-.115),(x+.016*scale,.026,-.149),
               (x+.04*scale,.051,-.189),(x+.113*scale,.049,-.25)],r-.006,
               '675946' if age else '807671',BRASS,n=14 if w.lod else 8,points=3 if w.lod else 1)
        if w.lod:
            w.pipe('Hanger rod',[(x,0,-.104),(x+scale*.074,.003,-.109),
                    (x+scale*.07,.092,-.098)],.005,'796e62',BARE,n=8)
            w.flange('Bushing',(x+scale*.07,.085,-.099),.024,.021,'282729',RUBBER,Z,12)
            for j in range(3):
                w.flange('Weld bead',(x,.0,-.071-j*.003),.0035,r-.004,'544637',DARK,Z,16)

for level in (0,2):
    model=Machine('Outlets',level)
    jacket(model,0,.0541,'Rolled steel',BARE)
    jacket(model,1,.062,'Twin resonator',CHROME)
    jacket(model,2,.041,'Old steel pipe',BARE,True)
    jacket(model,3,.0711,'Stainless sports sleeve',CHROME)
    jacket(model,4,.051,'Off-road single',BARE)
    model.exports(distance=.065,amount=.531)
