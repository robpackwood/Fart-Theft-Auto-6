"""Riveted elevated railroad. The support origin is the street,
the crosshead origin is its top and the track datum is the car floor.
One indexed assembly per instancing group, with three distance levels.
"""
from math import sin,cos,pi,atan2,hypot
import streetkit as s
from streetkit import casting,site,kit,box,post,points_profile,washer,solid

out=s.out=kit.out=site.out=casting.out=s.root/'.build-tools/overnight/viaduct'
out.mkdir(parents=True,exist_ok=True)
BLUE='465768'
WEB='384858'
RIB='536376'
EDGE='637280'
DARK='273645'
SEAT='27313a'
JOINT='212935'
GASKET='1b212c'
ZINC='9c9f9a'
IRON='767775'
STEEL='888b8c'
CAP='aaa896'
SLATE='757b80'
STONE='a39f96'
LIGHT='b7afa2'
SEAL='777570'
STRIPE='edb740'
AMBER='ffa922'
WORN='aba89d'
RUST='865b43'
TRACK='745a4a'
SHINY='c1c4c6'
FISH='826750'
GRIT='635d53'
WOOD=['685043','695849','715a49','5f4f44','6d5544']
for slot,tints in [(0,[BLUE,WEB,RIB,EDGE,DARK,SEAT,JOINT,GASKET]),
                   (1,[ZINC,IRON,STEEL,CAP,WORN,SHINY,SLATE,TRACK,FISH,RUST]),
                   (2,[STONE,LIGHT,SEAL]),(3,[STRIPE]),(4,[AMBER]),(5,WOOD),
                   (7,[GRIT])]:
    site.labels.update({dye:slot for dye in tints})

def plate(at,size,paint,r=.0,angle=.0):
    box(at,size,paint,r if s.lod==2 else .0,angle)

def panel(path,z,depth,paint):
    # Sheared web or gusset cut from a plate normal to Z.
    k=len(path)
    v=[(x,y,z+edge*depth) for edge in (-.5,.5) for x,y in path]
    faces=[list(range(k)),list(range(2*k-1,k-1,-1))]
    faces.extend((i-1 if i else k-1,i,i+k,i+k-1 if i else 2*k-1) for i in range(k))
    solid(v,faces,paint)

def button(at,direction,color=RIB,r=.025,axis='z'):
    # Hot rivet with a shallow dome, sunk into its plate.
    d=r*direction
    kit.lathe([(.0,.0,''),(.0,r,color),(.38*d,.91*r,color),(.68*d,.0,color)],7,at,axis)

def brace(a,b,width,depth,paint,z=0.):
    dx,dy=b[0]-a[0],b[1]-a[1]
    length=hypot(dx,dy)
    ux,uy=-dy/length,dx/length
    angle=atan2(dy,dx)
    center=((a[0]+b[0])*.5,(a[1]+b[1])*.5)
    box((*center,z),(length,width,depth if not s.lod else .088),paint,0.,angle)
    if not s.lod:return
    for end in (-1,1):
        x=center[0]+ux*end*width*.467
        y=center[1]+uy*end*width*.467
        plate((x,y,z),(length,.051,depth),RIB,.006,angle)
    if s.lod==2:
        for end in (-1,1):
            box((*center,z+end*.045),(length,width*.27,.029),EDGE,0.,angle)
            for t in [-.61,-.25,.11,.47]:
                button((center[0]+dx*t/length,center[1]+dy*t/length,z+end*.058),end,EDGE)

def footing():
    # The sidewalk datum varies slightly. The concrete reaches into
    # the street and the four anchor nuts sit outside the web.
    if not s.lod:
        box((0,.328,0),(.616,.683,.782),STONE)
        box((0,.7,0),(.652,.084,.814),BLUE)
        return
    points_profile((0,0,0),[
        (-.03,.608,.785,.046,SEAL),(.197,.608,.785,.046,SEAL),
        (.217,.608,.785,.046,STONE),(.566,.592,.768,.045,STONE),
        (.591,.591,.767,.046,LIGHT),(.633,.534,.703,.046,LIGHT),
        (.65,.534,.703,.046,SEAL)],'y',s.lod)
    plate((0,.651,0),(.565,.044,.718),GASKET,.008)
    plate((0,.699,0),(.653,.074,.818),BLUE,.009)
    if s.lod<2:return
    box((0,.745,0),(.496,.031,.568),RIB,.008)
    for side in (-1,1):
        for end in (-1,1):
            x=.249*side
            z=.336*end
            washer((x,.735,z),.011,.049,IRON,'y',12)
            washer((x,.744,z),.045,.041,EDGE,'y',6)
            washer((x,.786,z),.018,.021,RUST,'y',9)
        for z in [-.169,.169]:
            panel([(0,.75),(.301*side,.736),(.301*side,.793),(.079*side,1.128),(0,1.128)],z,.038,RIB)
        for y in [.262,.531]:
            for z in [-.236,.236]:
                post((side*.293,y,z),(side*.305,y,z),.019,SEAL,8)

def marker(end):
    if not s.lod:
        box((0,1.352,.279*end),(.426,1.072,.034),STRIPE)
        return
    plate((0,1.344,.285*end),(.482,1.183,.047),JOINT,.012)
    plate((0,1.35,.31*end),(.459,1.124,.017),IRON,.006)
    points_profile((0,1.35,.318*end),[
        (0,.442,1.103,.023,JOINT),(.012*end,.442,1.103,.023,JOINT),
        (.016*end,.431,1.092,.021,STRIPE)],n=2)
    if s.lod<2:return
    for side in [-1,1]:
        for h in [.831,1.869]:
            washer((side*.184,h,.333*end),.012*end,.016,CAP,n=8)
            box((side*.184,h,.345*end),(.018,.003,.002),JOINT,0.,side*.38)
        for y in [1.962,2.061]:
            button((side*.181,y,.272*end),end,EDGE,.023)
    box((0,2.31,end*.279),(.296,.171,.014),GASKET,.006)
    box((0,2.31,end*.289),(.275,.155,.009),SLATE,.003)
    for k in range(5):
        box((.0,2.268+.019*k,end*.295),(.186 if k else .099,.008,.004),SEAT)

def pier(height):
    # The support is drawn at +X. At -X it turns half a revolution
    # with its two identical reflective warning plates.
    footing()
    high=height-.466
    y=(high+.701)*.5
    box((0,y,0),(.111 if s.lod else .285,high-.686,.484),WEB)
    for end in (-1,1):
        plate((0,y,.236*end),(.497,high-.691,.076),BLUE,.008)
        marker(end)
        if s.lod:
            for side in (-1,1):
                plate((.069*side,y,.164*end),(.045,high-.71,.121),RIB,.004)
                if s.lod==2:
                    # Riveted angles tie the flange to the central web.
                    for k in range(1,round((high-1.)/.407)):
                        button((.09*side,.937+.407*k,.163*end),side,EDGE,.019,'x')
            if height>10:
                plate((0,6.641,.291*end),(.503,.502,.041),RIB,.005)
                if s.lod==2:
                    for dy in [-.167,0,.167]:
                        for x in [-.184,.184]:button((x,6.641+dy,.309*end),end)
    plate((0,high-.032,0),(.617,.141,.73),BLUE,.011)
    if s.lod:
        plate((0,high-.123,0),(.55,.068,.615),RIB,.008)
        for end in [-1,1]:
            panel([(-.611,high-.08),(.244,high-.08),(.244,high-.416),
                   (-.204,high-.632),(-.611,high-.298)],.293*end,.049,BLUE)
            panel([(-.725,high-.973),(-.244,high-1.675),(.21,high-1.803),
                   (.21,high-1.103),(-.496,high-.719)],.297*end,.049,RIB)
            if s.lod==2:
                for x,y in [(-.471,.208),(-.211,.208),(.077,.208),(.077,.352),(-.211,.485),
                            (-.566,.956),(-.436,.843),(-.281,1.337),(-.109,1.343),
                            (.094,1.213),(.094,1.448),(.094,1.663)]:
                    button((x,high-y,.315*end),end,EDGE,.032)
    brace((-.085,high-1.481),(-1.943,high-.012),.326,.416,WEB)
    plate((-1.924,high-.014,0),(.674,.104,.594),RIB,.014)
    if s.lod:
        for end in [-1,1]:
            panel([(-2.19,high-.02),(-1.404,high-.02),(-1.348,high-.341),
                   (-1.571,high-.547),(-2.19,high-.114)],.223*end,.031,BLUE)
            if s.lod==2:
                for i in range(4):button((-2.051+.181*i,high-.098,.236*end),end,EDGE,.024)
                for i in range(2):button((-1.726+.196*i,high-.269-i*.113,.236*end),end,EDGE,.024)

def crosshead(short):
    # A single-column cantilever is installed 1.5 m off the road axis.
    # Keep the bearing centres under the same two main stringers.
    w=7.431 if short else 10.431
    shift=-1.5 if short else .0
    plate((0,-.248,0),(w,.334,.163 if s.lod else .531),WEB,.008)
    plate((0,-.434,0),(w+.058,.091,.823),RIB,.011)
    plate((0,-.086,0),(w+.071,.073,.81),EDGE,.012)
    for side in [-1,1]:
        seat=shift+1.277*side
        box((seat,-.017,0),(.742,.068,.69),JOINT)
        if not s.lod:continue
        plate((seat,.006,0),(.697,.033,.713),IRON,.006)
        plate((seat,-.038,0),(.81,.028,.738),SLATE,.005)
        plate(((w*.5-.028)*side,-.25,0),(.063,.352,.798),BLUE,.006)
        for end in [-1,1]:
            plate((0,-.367,.115*end),(w,.048,.111),BLUE,.005)
            plate((0,-.14,.115*end),(w,.051,.111),BLUE,.006)
            for x in [seat+.252,seat-.252]:
                plate((x,-.242,.231*end),(.068,.318,.316),RIB,.005)
            plate((seat,-.24,.334*end),(.546,.261,.033),DARK,.004)
            if s.lod==2:
                for x in [seat-.221,seat,seat+.221]:
                    for y in [-.31,-.174]:
                        button((x,y,.349*end),end,SLATE,.024)
    if not s.lod:return
    n=7 if short else 10
    for j in range(n):
        x=(j-(n-1)*.5)*(w-.559)/(n-1)
        if abs(abs(x-shift)-1.277)<.388:continue
        for end in (-1,1):
            plate((x,-.26,end*.234),(.052,.337,.312),BLUE,.006)
            plate((x,-.251,end*.381),(.13,.298,.028),RIB,.005)
            if s.lod==2:
                for dy in (-.086,.086):button((x,dy-.25,end*.393),end,EDGE,.025)
    if s.lod==2:
        for end in [-1,1]:
            for i in range(n*2):
                button(((i-n+.5)*(w/n*.49),-.369,.169*end),end,RIB,.024)

def bake(jobs,scene):
    for i,(key,fn,args,offset) in enumerate(jobs):
        for level in range(3):
            site.detail=casting.lod=s.lod=level
            s.begin()
            fn(*args)
            obj=casting.finish(key,offset)
            obj['installed']=key
            obj['distance_level']=level
    casting.save(scene,len(jobs)*3)

def supports():
    bake([('Windward',pier,(9.463-2.35,),(-5,0,0)),
          ('Crosstown',pier,(15.834-2.35,),(5,0,0)),
          ('Crosshead',crosshead,(False,),(0,4,7.099)),
          ('Cantilever',crosshead,(True,),(0,7,7.099))],
         'Railway Columns')

if __name__=='__main__':supports()
