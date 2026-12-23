"""The pickup family shares pressings, lid and printing construction."""
from containers import *
from math import exp

def can(lod,chili):
    w=Prop("Chili" if chili else "Beans",lod)
    scale=.947 if chili else 2.377
    bottom=.16 if chili else 0.
    n=[32,56,96][lod]
    steel='c4c3b9'
    # Work in can heights. Float datum remains at zero, concrete datum under
    # the rolled seam for beans. Set a slightly pinched shoulder on the sleeve.
    def groove(name,y,r,wire,c,slot):
        w.bead(name,(0,y,0),r,wire,c,slot)
    def press(name,edges,color,slot):
        w.lathe(name,edges,color,slot,sides=n)
    def print_ink(name,y,h,c,slot=7,r=.377):
        press(name,[(y-h/2,r-.001),(y-h/2+.0004,r),(y+h/2-.0004,r),(y+h/2,r-.001)],c,slot)
    def badge(side):
        # Screen-printed company bean with an ochre keyline, inset smile,
        # glints, two leaves and an enamel shadow.
        v=Vector((0,.634,.378*side))
        w.oval('Medallion',v,(.144,.139,.026),SUN,7)
        w.oval('Ink',v+Vector((0,0,.012*side)),(.128,.122,.019),INK,7)
        # Flatten the logo against the enamel. The face sits on the front
        # layer of the print, where its eyes and smile stay legible.
        shape=[(.54,-.026,.009),(.55,-.024,.042),(.57,-.016,.062),
               (.61,.012,.064),(.643,.019,.052),(.688,.0,.068),
               (.717,-.015,.054),(.73,-.021,.033),(.736,-.023,.007)]
        rows=[ring((side*x,y,.408*side),(r,0,0),(0,0,.013),[10,16,22][lod])
              for y,x,r in samples(shape,lod+1)]
        w.loft('House bean',rows,RED if chili else GOLD,7)
        for x in (-.019,.021):
            w.oval('Eye',(side*x,.67,.422*side),(.011,.019,.005),CREAM,7,10)
            w.oval('Iris',(side*(x+.002),.668,.426*side),(.0055,.012,.003),DARK,7,8)
        w.tube('Smile',[(x*side,y,.422*side) for x,y in [(-.02,.634),(-.007,.622),(.009,.619),(.028,.625),(.042,.641)]],.0056,CREAM,7,n=7)
        if lod:
            w.tube('Sprig',[(side*x,y,.415*side) for x,y in [(-.039,.728),(-.024,.744),(.003,.748)]],.0075,'8baa39',7)
    # Lid and base, double seams, the annular countersink, and a flush score.
    press('Tinplate',[(.007,.367),(.034,.376),(.054,.369),(.083,.368),(.916,.368),(.955,.373),(.97,.372),(.977,.335)],ALLOY,3)
    press('Crown',[(.963,.355),(.973,.355),(.984,.328),(.982,.312),(.978,.304),(.984,.268),(.984,.032),(.984,.001)],steel,3)
    for y in [.017,.979]:
        groove('Double rolled seam',y,.374,.0175,SILVER,3)
        if lod:
            groove('Compression line',y+.014 if y<.4 else y-.014,.372,.006,ALLOY,3)
    if lod:
        for r in [.314,.281]:groove('Countersink',.984,r,.0051,ALLOY,3)
        w.bead("Score",(0,.986,-.104),.104,.0038,'757779',3,1.38)
        w.bead("Tab",(0,1.007,.119),.068,.0156,steel,3,1.355)
        w.slab("Bridge",[(.991,.138,.088,.02),(.998,.142,.092,.02),(1.008,.127,.083,.02)],ALLOY,3,axis='y')
        press('Rivet',[(1.001,.024),(1.013,.023),(1.016,.018)],SILVER,3)
        if lod==2:
            w.bead("Tab return",(0,1.012,.119),.057,.0046,SILVER,3,1.412)
            groove("Rivet seat",1.01,.026,.0022,ALLOY,3)
    # The paper has an actual lap, a crushed edge and two shallow dents.
    rows=[]
    for j in range([6,16,45][lod]):
        u=j/([6,16,45][lod]-1)
        row=[]
        for k in range(n):
            a=tau*k/n
            r=.3745
            for cx,cy,s in [(1.38,.34,1.),(4.69,.74,.66)]:
                r-=.0055*s*exp(-((a-cx)*7.)**2-((u-cy)*11.)**2)
            if lod:r+=.00077*sin(a*26.+u*19.)*sin(u*7.1+a*4.)
            row.append((r*sin(a),.052+u*.894,r*cos(a)))
        rows.append(row)
    w.loft('Lithographed sleeve',rows,RED if chili else RUBY,6)
    for y in (.111,.884):
        print_ink('Cream stripe',y,.061,CREAM)
        print_ink('Gold edging',y+.041,.012,SUN)
        if lod:print_ink('Blue edging',y-.041,.009,INK)
    for y in (.05,.949):
        groove('Roll',y,.373,.0068,GOLD,3)
    if lod:
        for k in range(3):
            groove('Stiffening rib',.183+.016*k,.374,.0036,'ad1721',6)
        for k in range(18):
            ang=1.44+.015*k
            x,z=.377*sin(ang),.377*cos(ang)
            w.tube('Barcode',[(x,.48,z),(x,.62,z)],.0011+.0011*(k%3==0),CREAM,7,n=5)
    print_ink("Type band",.379,.205,INK,6,.378)
    for y in [.278,.48]:groove("Border",y,.378,.006,SUN,7)
    for side in [1,-1]:
        badge(side)
        w.stamp("CHILI" if chili else "BEANS",(0,.377,.392),.692,.145,.008,CREAM,side,.38,7,.017)
        if lod:
            w.stamp("JET  FUEL" if chili else "REGULAR",(0,.799,.381),.381,.034,.004,CREAM,side,.379,7,.012)
            w.stamp("GAS CITY",(0,.244,.38),.316,.028,.004,CREAM,side,.379,7,.011)
    for ob,_,_ in w.parts:
        for v in ob.data.vertices:
            v.co*=scale
            v.co.z+=bottom
        ob.data.update()
    if chili:
        w.lathe('Buoyancy collar',[(-.225,.286),(-.216,.36),(-.163,.435),(-.126,.456),(-.013,.473),
           (.094,.447),(.157,.398),(.177,.367),(.174,.203)],GRAPHITE,5,sides=n)
        groove("Rescue band",.022,.453,.035,SUN,8)
        groove("Rope",.114,.431,.018,HONEY,4)
        if lod:
            for i in range(12):
                u=tau*i/12
                w.tube('Reflective bar',[(.473*sin(u),-.048,.473*cos(u)),(.455*sin(u),.081,.455*cos(u))],.016,CREAM,7,n=7)
    w.export()

if __name__=='__main__':
    for kind in [True,False]:
        for lod in range(3):can(lod,kind)
