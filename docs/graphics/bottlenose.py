"""Tursiops, 2.66 m long. Nose toward -Z, local origin at the rib cage."""
from sculpt import *

# Keep a long, nearly rigid thorax. Concentrate the flexion between the
# dorsal fin and narrow peduncle. The flukes hinge at the end of the stock.
bones=[
    ('Ribs',-1,(0,0,-.41),(0,0,.035)),
    ('Loin',0,(0,0,.035),(0,0,.39)),
    ('Lumbar',1,(0,0,.39),(0,.015,.735)),
    ('Stock',2,(0,.015,.735),(0,.04,1.092)),
    ('Flukes',3,(0,.04,1.092),(0,.04,1.45)),
    ('Port',0,(-.188,-.13,-.381),(-.526,-.257,-.026)),
    ('Starboard',0,(.188,-.13,-.381),(.526,-.257,-.026))]
def spine(p):
    for i,z in enumerate([.035,.39,.735,1.092]):
        if p[2]<z+.17:
            t=smooth(z-.17,z+.17,p[2])
            return [(i,1.-t),(i+1,t)]
    return [(4,1.)]

# z, upper and lower profile heights, half-width, lateral bulge height
stations=[
 (-1.171,-.017,-.039,.014,-.028),(-1.163,-.007,-.047,.036,-.028),
 (-1.135,.001,-.064,.057,-.029),(-1.077,.006,-.076,.069,-.031),
 (-.969,.013,-.092,.084,-.037),(-.905,.016,-.104,.096,-.036),
 (-.867,.039,-.116,.108,-.033),(-.837,.093,-.124,.119,-.018),
 (-.777,.149,-.139,.148,.008),(-.654,.202,-.175,.178,.016),
 (-.515,.236,-.202,.203,.011),(-.367,.255,-.233,.23,.008),
 (-.186,.271,-.254,.253,.003),(.047,.262,-.247,.249,.004),
 (.245,.238,-.213,.219,.007),(.446,.199,-.167,.171,.01),
 (.634,.162,-.109,.118,.021),(.795,.136,-.059,.077,.032),
 (.943,.114,-.031,.053,.041),(1.053,.091,-.004,.046,.042),
 (1.145,.083,.006,.062,.043),(1.259,.064,.018,.101,.042),
 (1.318,.049,.033,.067,.041),(1.344,.044,.038,.014,.041)]
def paint(p):
    x,y,z=p
    blaze=-.082+.027*sin(6*z)-.021*cos(9*z+.47)+.092*smooth(.29,.98,z)
    blaze+=(-.034-blaze)*smooth(-.7,-.94,z)
    slate=mix(rgb("879ea8"),rgb("3b5264"),smooth(-.017,.22,y))
    flank=mix(slate,rgb("ccdad6"),1-smooth(blaze-.063,blaze+.016,y))
    # Shaded bridle passes through eye and blends toward the flipper joint.
    line=-.07-.12*sin((z+.575)*6.)
    mask=(1-smooth(.004,.05,abs(y-line)))*smooth(-.866,-.678,z)*(1-smooth(-.59,-.36,z))
    return mix(flank,rgb("405566"),mask*.72)
def make(lod):
    w=Workshop("Bottlenose",lod,bones)
    m=[16,32,64][lod]
    rows=[]
    for z,top,bottom,r,mid in samples(stations,[1,2,4][lod]):
        row=[]
        for i in range(m):
            a=tau*i/m
            y=mid+(top-mid if sin(a)>0 else mid-bottom)*sin(a)
            socket=.006*np.exp(-((z+.625)**2/.003+(y+.025)**2/.002))
            row.append(((r-socket)*cos(a),y,z))
        rows.append(row)
    w.loft("Countershaded body",rows,"8197a4",1,weight=spine,shade=paint)
    # Falcate dorsal fin, a soft root and swept tip.
    blade=[(.188,.044,-.085,.432),(.24,.05,-.008,.39),(.281,.039,.082,.35),
           (.373,.024,.162,.33),(.448,.016,.231,.351),(.508,.01,.319,.391),
           (.536,.005,.386,.415),(.541,.002,.417,.424)]
    def fin(row):
        y,thick,a,b=row
        return ring((0,y,(a+b)/2),(thick,0,0),(0,0,(b-a)/2),m//2)
    w.loft('Dorsal',[fin(row) for row in samples(blade,[1,2,4][lod])],'445e70',1,weight=lambda p:[(1,1.)])
    for side,label in [(-1,'Left'),(1,'Right')]:
        def wing(p):
            t=smooth(.17,.29,abs(p[0]))
            return [(0,1.-t),(5 if side<0 else 6,t)]
        # Each span station sets the leading and trailing edges independently.
        for name,prof,weight in [
            ('pectoral',[(.125,-.127,-.474,-.17,.052),(.212,-.156,-.456,-.163,.045),
              (.291,-.183,-.403,-.164,.035),(.39,-.224,-.317,-.143,.025),
              (.493,-.257,-.183,-.079,.015),(.543,-.267,-.075,-.017,.009),
              (.553,-.264,-.024,-.013,.003)],wing),
            ('fluke',[(0,.04,1.101,1.338,.031),(.056,.043,1.092,1.374,.038),
              (.129,.046,1.097,1.37,.034),(.255,.048,1.154,1.368,.026),
              (.37,.045,1.246,1.411,.018),(.459,.03,1.38,1.473,.009),
              (.487,.023,1.467,1.488,.002)],lambda p:[(4,1.)])]:
            rows=[]
            for x,y,a,b,d in samples(prof,[1,2,3][lod]):
                rows.append([(side*x,y+d*sin(t)*(1.-.54*cos(t)),.5*(a+b+(b-a)*cos(t))) for t in np.arange(m//2)*tau/(m//2)])
            w.loft(label+' '+name,rows,'617b89',1,weight=weight,
                   shade=lambda p:mix(rgb("506b7b"),rgb("84989d"),smooth(.0,-.18,p[1])*.56))
        # Small eye with a dark lid and recessed commissure. Separate jaw and
        # brow surfaces keep the expression legible from the swimming camera.
        w.oval(label+' lid',(.165*side,-.023,-.629),(.013,.023,.041),'384959',1)
        w.oval(label+' iris',(.175*side,-.024,-.63),(.007,.014,.02),'282021',2)
        if lod:
            w.oval(label+' cornea',(.18*side,-.024,-.632),(.004,.010,.012),'09141c',2)
            w.oval(label+' catchlight',(.184*side,-.021,-.637),(.0016,.0024,.0033),'c3e1e3',2,10)
            w.oval(label+' ear',(.209*side,-.022,-.481),(.002,.003,.003),'405260',1,10)
        smile=[(.012,-.031,-1.17),(.053,-.035,-1.141),(.071,-.047,-1.063),(.087,-.053,-.96),
               (.111,-.055,-.852),(.142,-.046,-.779),(.157,-.032,-.743),(.166,-.035,-.703)]
        path=[Vector((x*side,y,z)) for x,y,z in samples(smile,1+lod)]
        w.tube(label+' jaw seam',path,.0031,'374350',1,ref=(1,0,0))
        if lod:
            w.tube(label+' lip',[(x*.992,y-.006,z+.002) for x,y,z in path],.0041,'889da0',1,ref=(1,0,0))
    w.oval('Blowhole valve',(0,.256,-.368),(.035,.004,.025),'344550',1)
    if lod:
        w.tube('Blowhole crescent',[(.031*cos(t),.259,-.369-.013*sin(t)) for t in np.linspace(.05,pi-.05,17)],.0033,'111f2a',1,ref=(0,1,0))
    w.export()

if __name__=='__main__':
    for level in range(3):make(level)
