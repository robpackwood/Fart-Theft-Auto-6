"""Dormer and brick chimney details on Gas City's eleven slate roofs.
The dormer origin is on the eave at z=4.87. The face of the glass is
parallel to the wall. A continuous metal apron returns onto the slope.
"""
import streetkit as s
from streetkit import box,solid,kit,site,casting,washer,cylinder
out=s.out=site.out=kit.out=casting.out=s.root/'.build-tools/overnight/attic'
out.mkdir(parents=True,exist_ok=True)
SHADOW='171d28'
SLATE='394557'
IRON='263542'
MOSS='375450'
ALLOY='889c9a'
FLASH='72868a'
COPPER='9b6638'
LIP='d1a564'
FLAX='ecdaba'
WHITE='fff1cd'
TRIM='c6b08d'
CREAM='f4e3c7'
STONE='e1cba9'
SAND='ae9884'
BRICK='914c38'
GLASS='345064'
CLAY='a85034'
OXIDE='613527'
for i,row in enumerate([[SHADOW,SLATE,IRON,MOSS],[ALLOY,FLASH,COPPER,LIP],
        [FLAX,WHITE,TRIM,CREAM],[SAND,STONE],[BRICK],[GLASS],[],[CLAY,OXIDE]]):
    site.labels.update({color:i for color in row})

def board(p,d,hue,r=.004,angle=.0):
    box(p,d,hue,r if s.lod==2 else 0.,angle)

def bay():
    detail=s.lod==2
    # Both cheeks terminate inside the slate. The sill is a separate
    # piece, with a drip edge. Shadow and far meshes keep the real profile.
    shell=[(-.529,.227),(.529,.227),(.529,1.103),(0,1.412),(-.529,1.103)]
    verts=[(x,y,z) for z in (-.871,-.074) for x,y in shell]
    solid(verts,[(4,3,2,1,0),(5,6,7,8,9)]+[(i,(i+1)%5,(i+1)%5+5,i+5) for i in range(5)],STONE)
    board((0,.668,-.054),(.921,.862,.083),IRON)
    box((0,.675,-.006),(.857,.765,.021),GLASS)
    board((0,.258,-.038),(1.158,.081,.327),CREAM,.007)
    for a in (-1,1):
        board((a*.304,1.259,-.469),(.762,.088,1.149),SLATE,.005,-a*.529)
    if not s.lod:return
    board((0,.205,-.088),(1.19,.044,.418),FLASH,.005)
    board((0,.179,.118),(1.174,.03,.028),IRON)
    board((0,1.468,-.479),(.082,.052,1.153),FLASH,.009)
    board((0,.675,.032),(.051,.771,.06),WHITE)
    board((0,.748,.036),(.852,.048,.069),CREAM)
    board((0,1.101,.016),(1.173,.064,.167),TRIM)
    for a in (-1,1):
        board((a*.471,.676,.018),(.092,.821,.126),FLAX,.006)
        board((0,.675+a*.392,.021),(.934,.06,.092),FLAX)
        board((a*.301,1.238,.081),(.734,.097,.068),CREAM,.004,-a*.529)
        board((a*.541,.68,-.411),(.042,.824,.096),FLASH,.002)
        # Flashing steps follow the rake instead of projecting horizontally.
        if detail:
            cheek=[(a*.537,y,.081-(y-.042)*.6265) for y in (.289,.418,.56,.693,.835,.975,1.044)]
            for x,y,z in cheek:
                board((x,y,z),(.04,.134,.171),FLASH,.003)
            board((a*.464,.662,.088),(.047,.704,.023),WHITE)
            board((a*.55,.171,.02),(.087,.168,.145),TRIM,.008)
            for v in (.332,1.042):
                board((a*.47,v,.086),(.115,.111,.061),TRIM,.007)
                washer((a*.47,v,.116),.008,.024,FLAX,'z',10)
            board((a*.412,.675,.024),(.024,.769,.038),CREAM)
            board((a*.215,.907,.023),(.028,.296,.036),CREAM,.003)
            board((a*.293,1.303,.109),(.737,.026,.031),WHITE,.004,-a*.529)
            board((a*.296,1.28,-.475),(.79,.039,1.171),IRON,.002,-a*.529)
    if detail:
        board((0,1.146,.069),(1.207,.033,.099),CREAM)
        board((0,.296,.077),(1.187,.028,.144),WHITE)
        kit.lathe([(-.076,.0,''),(-.076,.107,TRIM),(.017,.102,TRIM),
           (.035,.097,WHITE),(.035,.074,FLAX),(.011,.072,TRIM),(.01,.0,SHADOW)],18,(0,1.253,0),'z')
        for k in range(-1,2):
            board((0,1.253+k*.033,.022),(.129-abs(k)*.012,.012,.019),MOSS,.002)

def stack():
    detail=s.lod==2
    board((0,.43,0),(.717,.902,.594),BRICK,.006)
    board((0,.897,0),(.861,.113,.755),STONE,.008)
    for side in (-1,1):
        x=side*.167
        if not s.lod:
            box((x,1.092,0),(.224,.287,.215),CLAY)
            continue
        cylinder(x,.945,0,[(0,.124,CLAY),(.035,.124,OXIDE),(.046,.115,CLAY),
                 (.069,.105,CLAY),(.231,.116,CLAY),(.247,.133,CLAY),(.291,.133,OXIDE),
                 (.307,.124,CLAY),(.307,.094,CLAY),(.281,.088,OXIDE),(.067,.083,SHADOW),
                 (.063,0,SHADOW)],16 if detail else 7)
        if detail:
            board((0,.854,side*.364),(.843,.042,.019),SAND)
            washer((side*.349,.171,.338),.009,.012,LIP,'z',8)
            for k in (-1,1):
                board((side*.341,.824,k*.26),(.091,.122,.149),OXIDE)
    if s.lod:
        board((0,.067,.0),(.853,.157,.692),FLASH)
        board((0,.138,0),(.889,.044,.729),IRON)
        board((0,.773,0),(.793,.064,.678),OXIDE)
        if detail:
            board((0,.179,0),(.741,.057,.67),COPPER)
            board((0,.938,0),(.876,.049,.784),TRIM)

if __name__=='__main__':s.bake([('Dormer',bay),('Flue',stack)],'Roof Windows')
