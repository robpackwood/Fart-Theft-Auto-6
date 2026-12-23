"""Upper floors for the apartments, waterfront hotels and office towers.
Shoot each ID individually to keep editable Blender sources per address.
"""
from displays import *
from vendor import houseplant, COBALT, WINE, PINE
from tableware import plate, cup, urn, cruet

RUST='993d25'
INDIGO='31406b'
PALE='e6cfa9'
FLAX='d4b384'
PLUM='513552'


def room(index,label,paint):
    rnd.seed(382500+index)
    w.open_set(label,index,paint,index>=32)


def seat(x,z,dye,left=False):
    """An upholstered dining chair, with a curved frame behind the seat."""
    for a in [-1,1]:
        for b in [-1,1]:
            cord('Tapered leg',(x+a*.224,.01,z+b*.215),(x+a*.16,.424,z+b*.177),.022,WALNUT,WOOD)
    block('Squab',x,.448,z,.51,.095,.491,dye,CLOTH,.042)
    back=-1 if left else 1
    for a in [-1,1]:
        cord('Bentwood',(x+a*.184,.41,z+back*.173),(x+a*.203,1.,z+back*.233),.018,TEAK,WOOD)
    block('Back pad',x,.868,z+back*.199,.488,.293,.095,dye,CLOTH,.046)


def kitchen():
    room(28,'Ocean View Kitchen','477572')
    tiling(.862,1.817,(PALE,WHITE,'d6ddd2','f2eee1'),.168)
    for i in range(5):
        x=(i-2)*.77
        w.cabinet(x,.76,.854)
        block('Shaker doors',x,2.18,-1.264,.762,.934,.41,SAGE)
        block('Frame',x,2.174,-1.042,.734,.893,.043,'517668')
        block('Panel',x,2.174,-1.017,.636,.794,.027,SAGE)
        rail((x+.259,1.82,-.98),(x+.259,1.954,-.98),.01)
        block('Task light',x,1.706,-1.12,.719,.024,.076,LIGHT,GLOW)
    area(0,1.681,-1.113,28.,3.65,.106,(1.,.761,.448),(0,.91,-1.45))
    for i in range(7):
        cruet(-1.47+.13*i,.913,-1.14,[WINE,TEAK,PINE][i%3])
    for x in (.85,1.17):
        for i in range(6):plate(x,.914+i*.016,-1.14)
    houseplant(1.59,.912,-1.185,.815,RUST)
    curve('Faucet',[(-.273+.129*cos(i*pi/20),.91+.324*sin(i*pi/20),-1.279) for i in range(16)],.017,STEEL,METAL)
    w.plane=1
    w.desk(.036,.843,.43,2.3)
    for x in [-.654,.654]:
        pendant(x,2.093,.402,TEAK,1.087)
        seat(x,1.061,WINE)
        plate(x,.886,.573)
        cup(x+.24,.886,.516)
    houseplant(.097,.886,.38,.71,WHITE)


def bedroom():
    room(29,'Harbour Guest Suite','3c5966')
    # Bent throws and rolled hems sit over a mattress, with hand-stitched
    # channels catching the two bedside lights.
    for i in range(22):
        block('Channel',-.975+.093*i,.722,-1.351,.091,1.358,.141,'a47246',CLOTH,.044)
    w.picture(0,2.061,1.461,.922,'dd713c')
    for s in [-1,1]:
        w.cabinet(s*1.411,.61,.566,-1.184)
        pendant(s*1.411,1.27,-1.129,GOLD,1.08)
    w.plane=1
    block('Bed',0,.251,.023,1.989,.412,2.048,WALNUT,WOOD,.031)
    block('Duvet',0,.581,.023,2.041,.372,2.064,WHITE,CLOTH,.136)
    for s in [-1,1]:
        block('Pillow',s*.463,.88,-.746,.874,.257,.468,PALE,CLOTH,.124,-.22)
    def quilt(u,v):
        t=u*2.-1.
        return (1.091*t,.811-.286*abs(t)**14-.222*v**9+.013*sin(82*t+v*7.),.324+.813*v)
    grid('Bed runner',quilt,201,24,INDIGO,CLOTH,.017)
    w.standing_lamp(1.573,0,.789)
    houseplant(-1.421,.012,.54,1.68,WHITE)


def piano():
    room(30,'Upright Piano','a35b41')
    w.picture(-.511,2.02,1.628,1.059,INDIGO)
    w.library(1.391,.996)
    block('Upright',-.512,.646,-1.273,1.64,1.285,.417,'231714',WOOD,.037)
    for y in [.252,1.22]:
        block('Moulding',-.512,y,-1.036,1.637,.028,.059,GOLD,METAL)
    block('Keyslip',-.512,.729,-.916,1.627,.157,.342,WALNUT,WOOD)
    for j in range(52):
        x=-1.234+j*.0283
        block('Ivory',x,.823,-.897,.0265,.042,.217,WHITE)
        if j%7 in [0,1,3,4,5]:
            block('Ebony',x+.011,.861,-.927,.0161,.038,.151,INK)
    for s in [-1,1]:
        block('Sheet music',-.512+.12*s,1.031,-.993,.221,.273,.018,WHITE)
        for r in range(6):
            block('Staff',-.512+.12*s,.961+.032*r,-.978,.18,.006,.006,INK)
    w.plane=1
    pendant(-.575,2.404,.061,WINE,1.433)
    seat(-.533,-.224,RUST)
    w.standing_lamp(-1.581,0,.357)
    houseplant(.965,.01,.927,2.163,PALE)


def studio():
    room(31,'Painter Studio','92795f')
    w.picture(1.,1.923,1.246,1.317,PLUM)
    w.picture(-.126,2.234,.707,.624,WINE)
    w.cabinet(.769,2.114,.73)
    for i in range(7):
        x=.18+.21*i
        lathe('Pigment jar',x,.792,-1.127,[(0,.075),(.144,.071),(.166,.062)],w.DYES[i])
        for s in [-1,0,1]:
            cord('Brush',(x,.826,-1.116),(x+s*.067,1.204+.043*s,-1.107),.006,TEAK,WOOD)
    w.plane=1
    for i in [-1,1]:
        cord('Easel',(-.762+i*.55,0,.747),(-.762,2.35,.317),.039,TEAK,WOOD)
    block('Strut',-.762,1.17,.358,.092,2.394,.067,TEAK,WOOD)
    block('Rack',-.762,.863,.512,1.189,.069,.262,WALNUT,WOOD)
    block('Canvas',-.762,1.407,.572,.983,.991,.052,PALE,CLOTH)
    for i in range(7):
        bead('Gouache',-1.031+.09*i,1.382+.13*sin(i*1.493),.61+.008*i,
             (.123+.061*sin(i*2.614),.14+.103*cos(i*2.31),.012),w.DYES[i+1])
    w.standing_lamp(.746,0,.64)
    seat(1.392,.472,INDIGO)


def boardroom():
    room(32,'Gasdaq Boardroom','4d6169')
    for k in range(18):
        block('Slats',-1.767+.207*k,1.469,-1.47,.195,2.728,.134,TEAK if k%3 else WALNUT,WOOD)
    block('Bezel',.017,1.781,-1.34,2.141,1.26,.143,INK)
    block('Panel',.017,1.781,-1.252,2.08,1.207,.037,INDIGO)
    for i in range(23):
        x=-.874+i*.079
        y=.171+.022*i+.141*cos(i*.715)+.072*sin(i*3.13)
        block('Earnings',x,1.323+y*.5,-1.218,.058,y,.018,PALE if i<9 else '97e0d6',GLOW)
    for s in [-1,1]:
        houseplant(s*1.562,0,-.873,1.816,INK)
    w.plane=1
    block('Conference table',0,.759,.3,2.71,.099,1.013,WALNUT,WOOD,.044)
    for s in [-1,1]:
        block('Chromed foot',s*.93,.354,.3,.108,.714,.692,STEEL,METAL)
        block('Light strip',s*.741,2.214,.394,1.376,.084,.236,INK)
        block('Downlight',s*.741,2.169,.394,1.346,.016,.197,WHITE,GLOW)
        for side in [-1,1]:rail((s*.741+side*.544,2.246,.394),(s*.741+side*.544,3.,.394),.006,INK)
    for i in [-1,0,1]:
        seat(i*.89,.968,INK)
        seat(i*.89,-.39,INDIGO,True)
        cup(i*.89+.226,.812,.487)


def datacenter():
    room(33,'Gas City Exchange','263a43')
    for col in range(5):
        x=.701*(col-2)
        block('Server',x,1.267,-1.202,.687,2.494,.566,INK)
        for s in [-1,1]:block('Side rail',x+s*.303,1.233,-.898,.018,2.389,.047,STEEL,METAL)
        for j in range(12):
            y=.283+j*.177
            block('Rack unit',x,y,-.861,.586,.16,.092,'465362' if j%3 else '222834',METAL)
            for k in range(5):
                block('Module',x-.221+.112*k,y,-.801,.097,.112,.032,INK)
                block('Status lamp',x-.243+.112*k,y+.032,-.78,.022,.012,.009,
                      rnd.choice(['17ca76','25aa89',INK,INK,'2582c4',GOLD]),GLOW)
    w.plane=1
    w.desk(-.684,.779,.624,2.057)
    for s in [-1,1]:w.display(-.684+s*.424,.82,.621)
    block('Trolley',1.097,.662,.411,.91,.962,.47,'3b5159',METAL,.031)
    for j in range(5):
        block('Drawer',1.097,.294+.174*j,.667,.873,.154,.056,INDIGO,METAL)
        block('Handle',1.097,.294+.174*j,.704,.356,.029,.054,STEEL,METAL)
    for s in [-1,1]:
        block('Light',s*.898,2.477,-.035,1.496,.074,.151,'b1e2ff',GLOW)
        lamp(s*.898,2.334,-.045,24.,.46,(.43,.72,1.))


def drawing_office():
    room(34,'City Planning','8d8d83')
    w.library(-1.423,.91)
    w.cabinet(.446,2.479,.771)
    # Architectural model of the island, with the train bridge between
    # blocks. The large terracotta volumes are the historic district.
    block('Island',.413,.869,-1.216,2.153,.087,.51,SAGE)
    for i in range(16):
        for j in range(3):
            y=(.055+(.127 if i<5 else .61)*rnd.random())*(1. if i<11 else .484)
            block('Tower',-.537+.129*i,.915+y*.5,-1.364+.15*j,.096,y,.098,RUST if i<5 else WHITE)
    w.picture(.554,2.153,1.652,.88,COBALT)
    w.plane=1
    w.desk(.31,.931,.59,2.422)
    for i in range(6):
        x=-.59+i*.296
        block('Plan',x,.979,.614,.261,.009,.35,PALE if i%2 else WHITE)
        for k in range(2):
            block('Detail',x,.986,.573+.068*k,.172,.005,.03,SAGE)
    for i in range(15):
        x=-1.486+(i%4)*.084
        z=.417+(i//4)*.093
        lathe('Drawings',x,0,z,[(0,.04),(.8+rnd.random()*.506,.04)],rnd.choice([FLAX,PALE,WHITE]))
    block('Roll carrier',-1.362,.349,.564,.449,.693,.471,INDIGO)
    for s in [-1,1]:pendant(s*.957,2.253,.658,SAGE,1.184)


def break_room():
    room(35,'Night Shift Kitchen','a6623c')
    for j in range(4):
        w.cabinet(-1.371+j*.914,.897,.87)
    urn(-1.34,.924,-1.163,STEEL)
    urn(-.921,.924,-1.163,STEEL)
    for j in range(3):
        y=1.325+.373*j
        shelf(.662,y,1.91)
        for i in range(7):cup(.014+.219*i,y+.03,-1.22,w.DYES[(i+j)%8])
    houseplant(1.55,.927,-1.1,.626,INK)
    w.plane=1
    for s in [-1,1]:
        x=.846*s
        lathe('Cafe table',x,0,.42,[(0,.264),(.039,.253),(.063,.061),(.749,.061),(.787,.43),(.828,.437)],TEAK,WOOD)
        pendant(x,2.016,.41,WHITE,1.19)
        seat(x+.467*s,.763,SAGE)
        cup(x,.835,.332)
        plate(x-.181*s,.833,.426)
    houseplant(0,.012,.941,1.179,RUST)


def reveal(office):
    """Face the camera with a ceiling and floor. The two full planes sit
    on opposite sides of their own area lights. Lamp positions match the
    power-aware ceiling masks in interior.gdshaderinc.
    """
    rnd.seed(618 if office else 52)
    kit.start('Office surfaces' if office else 'Apartment surfaces')
    w.sets.append(kit.group)
    w.plane=0
    block('Soffit',0,1.5,-1.5,4.03,3.03,.081,'78776e' if office else 'daceb8',CUT)
    if office:
        for j in range(4):
            for i in range(3):
                block('Acoustic panel',(i-1)*4./3.,(j+.5)*.75,-1.422,1.311,.728,.055,
                      rnd.choice(['c5c2b6','c7c5bf','c8c8c1']),CUT)
        block('Troffer',0,1.65,-1.332,1.336,1.48,.16,STEEL,METAL,.026)
        block('Reflector',0,1.65,-1.239,1.17,1.366,.052,WHITE)
        for i in range(9):
            block('Baffle',0,1.088+.141*i,-1.182,1.19,.021,.097,STEEL,METAL)
        for i in [-1,0,1]:
            block('Strip',i*.413,1.65,-1.191,.012,1.321,.089,STEEL,METAL)
        for side in [-1,1]:
            block('AC return',1.33*side,2.617,-1.381,.692,.34,.048,'928b83',METAL)
            for i in range(8):
                block('Grille',1.33*side,2.494+i*.035,-1.345,.633,.018,.053,DOVE,METAL)
    else:
        for x in (-1.,1.):
            for y in (.75,2.25):
                block('Shadow',x,y,-1.433,1.938,1.441,.137,'bcb3a3')
                block('Plaster',x,y,-1.395,1.811,1.353,.112,'ebe3d0',CUT,.043)
                for label,r,d,tint in [('Trim',.144,-1.329,TEAK),('Ring',.131,-1.293,GOLD),('Opal',.099,-1.271,WHITE)]:
                    bead(label,x,y,d,(r*1.32,r,.026),tint,METAL if label=='Ring' else PORCELAIN)
    area(-.176,1.54,.872,126.,3.7,2.7,(.87,.91,1.),(0.,1.52,-1.393))
    area(-1.88,2.97,-.829,41.,2.1,.28,(1.,.69,.41),(.33,1.4,-1.362))
    w.plane=1
    block('Underlay',0,1.5,1.45,4.081,3.043,.086,'394348' if office else '271a14')
    if office:
        for i in range(8):
            for j in range(6):
                block('Carpet',-1.75+.5*i,.25+.5*j,1.516,.497,.497,.048,
                      rnd.choice(['4f6277','455769','415164','4a6271']),CLOTH)
    else:
        for j in range(16):
            x=-2.632-(j%3)*.352
            while x<2.:
                width=rnd.uniform(.851,1.543)
                block('Tongue and groove',x+width*.5,.09375+j*.1875,1.514,width-.005,.184,.052,
                      rnd.choice(['6b402e','774832','7c5037','815639','64392a']),WOOD,.003)
                x+=width
        for i,tint in enumerate([WINE,PALE,PLUM,RUST,INDIGO]):
            block('Rug',0,1.579,1.551+.008*i,2.366-i*.081,1.759-i*.079,.009,tint,CLOTH)
        for i in range(11):
            for j in range(7):
                if (i+j)%2:continue
                x,y=(i-5)*.173,1.579+(j-3)*.173
                poly('Kilim',[(x+sx,y+sy,1.593) for sx,sy in [(.085,0),(0,.085),(-.085,0),(0,-.085)]],
                     [PALE,RUST,TEAK][(i+j)%3],CLOTH)
    area(.61,.374,3.016,181.,3.611,2.882,(1.,.78,.557),(0,1.39,1.543))


def domestic():
    reveal(False)


def commercial():
    reveal(True)


if __name__=='__main__':
    shoot({28:kitchen,29:bedroom,30:piano,31:studio,
           32:boardroom,33:datacenter,34:drawing_office,35:break_room,
           36:domestic,37:commercial})
