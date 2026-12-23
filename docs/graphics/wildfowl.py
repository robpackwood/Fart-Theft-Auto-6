"""Garden mallard and ducklings. Sculpt along X with one surface per bird.
The tens digit of the finish selects the jaw, wing, leg or tail driver.
"""
from containers import *
from math import exp
IVORY='ede7d4'
PEPPER='342a26'

def fowl(lod,adult):
    w=Prop('Mallard' if adult else 'Duckling',lod)
    n=[10,18,32][lod]
    def profile(name,shape,c,role,shade=None,detail=1):
        rows=[]
        for x,y,h,z in samples(shape,1+lod*detail):
            rows.append(ring((x,y,0),(0,h,0),(0,0,z),n))
        w.loft(name,rows,c,role,shade=shade)
    def coat(p):
        x,y,z=p
        if adult:
            tone=mix(rgb('d6d0bd'),rgb('51493d'),smooth(.07,.16,y))
            tone=mix(tone,rgb('783820'),smooth(.036,.12,x+.34*y))
            return mix(tone,rgb(IVORY),smooth(.196,.216,y))
        strength=smooth(.113,.168,y+.014*cos(38*x+45*z))
        tone=mix(rgb('ffe098'),rgb('e4ac49'),smooth(.063,.125,y))
        return mix(tone,rgb('69442c'),strength)
    def crown(p):
        x,y,z=p
        if adult:
            a=mix(rgb('132829'),rgb('0a604c'),smooth(.15,.285,y))
            return mix(a,rgb('16342e'),smooth(.295,.345,y))
        # Two warm bands follow the eye and the rear of the crown.
        line=y-.23-.08*(x-.081)
        cap=smooth(.252,.268,y-.116*x-.08*abs(z))
        eye=(1-smooth(.005,.014,abs(line)))*(1-smooth(.106,.138,x))
        cheek=(1-smooth(.003,.01,abs(line+.032)))*smooth(-.005,.043,x)*(1-smooth(.064,.085,x))
        base=mix(rgb('ffe7a3'),rgb('f2c158'),smooth(.169,.211,y))
        return mix(base,rgb('4e3021'),max(.88*cap,.96*eye,.65*cheek))
    if adult:
        profile('Breast, flank and scapulars',[(-.295,.114,.004,.015),(-.218,.079,.044,.061),
                (-.136,.052,.087,.091),(-.041,.048,.108,.116),(.065,.059,.122,.116),
                (.143,.097,.115,.099),(.196,.113,.088,.077),(.221,.11,.057,.049),
                (.234,.111,.008,.009)],'ac9c8f',3,coat)
        w.oval('White collar',(.137,.173,0),(.079,.063,.079),IVORY,3,n=n)
        profile('Drake hood',[(.051,.239,.004,.011),(.069,.223,.059,.05),(.11,.24,.095,.076),
                (.159,.249,.097,.084),(.195,.255,.081,.076),(.227,.259,.056,.061),
                (.242,.249,.033,.041),(.256,.239,.017,.016)],'0b5940',14,crown)
        w.oval('Neck',(.136,.193,0),(.074,.063,.076),'103e34',14,n=n)
    else:
        profile('Warm down',[(-.149,.177,.004,.006),(-.123,.142,.031,.041),(-.079,.114,.064,.069),
               (-.023,.111,.079,.085),(.034,.113,.078,.079),(.078,.119,.062,.055),
               (.101,.118,.016,.012)],'efc861',0,coat)
        profile('Striped crown',[(-.019,.216,.005,.006),(.001,.214,.039,.042),(.027,.214,.061,.059),
               (.057,.216,.069,.066),(.087,.216,.066,.064),(.112,.214,.056,.049),
               (.133,.207,.037,.038),(.145,.205,.018,.023)],'edbd49',10,crown,detail=2)
    ox,oy=(.2,.222) if adult else (.106,.192)
    r=1. if adult else .73
    def bill(points):
        return [(ox+x*r,oy+y*r,h*r,z*r) for x,y,h,z in points]
    profile('Spatulate bill',bill([(0,.02,.021,.033),(.035,.019,.024,.04),(.059,.012,.016,.039),
          (.101,.005,.01,.045),(.131,0,.009,.042),(.145,-.003,.008,.025),(.151,-.004,.004,.009)]),
          'd7af38' if adult else '785443',12,shade=lambda p:mix(rgb('e7b834' if adult else '865334'),rgb('452f24'),smooth(.119,.146,(p[0]-ox)/r)))
    profile('Lower mandible',bill([(.012,-.005,.01,.032),(.058,-.012,.009,.034),
          (.105,-.012,.006,.043),(.135,-.011,.005,.037),(.145,-.01,.004,.011)]),
          'aa6f20' if adult else 'af7752',22)
    for s in (-1,1):
        def flip(p):return p[0],p[1],p[2]*s
        def edge(points):return list(map(flip,points))
        wing=30 if s<0 else 40
        leg=50 if s<0 else 60
        w.oval('Naris',flip((ox+.063*r,oy+.0253*r,.017*r)),(.009*r,.002*r,.004*r),'503524',12,n=max(6,n//2))
        ex,ey,ez=(.192,.269,.073) if adult else (.094,.225,.058)
        scale=1.0 if adult else .82
        for part,rad,z,hue,kind in [('Lids',.016,0,'342218',12),('Iris',.0122,.0028,'804823',11),('Pupil',.0098,.0044,'151319',11)]:
            w.oval(part,flip((ex,ey,ez+z)),(rad*scale,rad*.94*scale,.0042),hue,kind,n=min(n,18))
        if lod:
            w.oval('Corneal reflection',flip((ex+.0035,ey+.004,ez+.0083)),(.002,.002,.001),'fff9ea',15,n=8)
        if adult:
            w.oval('Scapular',flip((-.049,.096,.088)),(.149,.058,.034),'746956',wing+3,n=n)
            for k in range(6):
                t=k/5
                x,y,z=-.165+.034*t,.064+.068*t,.086+.023*t
                c=['3a312f','efe7d5','263c73','204d85','eae6d8','604d39'][k]
                w.tube('Speculum',edge([(x-.089,y+.026,z-.036),(x-.046,y+.013,z-.014),
                       (x+.039,y-.008,z+.007),(x+.104,y-.028,z+.012)]),[.003,.012,.011,.006],c,wing+3,n=6+lod*2)
            if lod:
                for row in range(4):
                    for k in range(4+lod):
                        x=k*.027-.089+.015*row
                        y=.067+.02*row+.005*cos(k)
                        z=.115+.005*sin(k*.79)-.004*row
                        w.tube('Folded covert',edge([(x-.037,y-.012,z-.004),(x,y,z),
                               (x+.027,y+.011,z-.008)]),[.003,.014,.009],
                               ['a49788','958874','7a7064','70614d'][row],wing+3,n=6)
            w.tube('Tail curl',samples(edge([(-.192,.109,.022),(-.282,.147,.021),(-.299,.179,.016),
                        (-.275,.182,.012),(-.252,.163,.014)]),lod+1),[.006]*(4*(lod+1)+1),PEPPER,73,n=6)
        else:
            w.oval('Wing',flip((-.044,.125,.069)),(.07,.035,.019),'ac6c2d',wing,n=n)
            w.oval('Buff wing bar',flip((-.048,.127,.081)),(.037,.017,.01),'edc672',wing+7,n=n)
            w.tube('Hock',edge([(-.036,.077,.044),(-.04,.039,.041),(-.022,.011,.047)]),
                    [.012,.008,.006],'ae672c',leg+2,n=7)
            toes=edge([(-.028,.012,.048),(.033,.005,.019),(.025,.006,.038),
                (.054,.006,.052),(.031,.006,.062),(.038,.005,.084),(-.01,.012,.059)])
            w.loft('Web',[toes,[Vector(k)-Vector((0,.004,0)) for k in toes]],'d48038',leg+2)
            for k in (1,3,5):
                w.tube('Toe',[toes[0],Vector(toes[k])+Vector((0,.004,0))],[.004,.002],'d58a3b',leg+2,n=5)
    if lod:
        # Low tufts soften the head silhouette at close range.
        for i in range(16*lod):
            a=2.4*i
            h=(i/float(16*lod))**.5
            x,y,z=(.154,.341,.0) if adult else (.062,.282,0.)
            p=Vector((x+.047*h*cos(a),y-.015*h*h,z+.04*h*sin(a)))
            w.tube('Crown tuft',[p-Vector((0,.009,0)),p+Vector((-.009,.005+.002*cos(i),0))],
                    [.0035,.00036],'123e35' if adult else '71482a',14 if adult else 16,n=4)
    w.export()
if __name__=='__main__':
    for lod in range(3):
        fowl(lod,False)
        fowl(lod,True)
