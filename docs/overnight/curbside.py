"""Breakaway boxes. All lettering and the paper remain live in the city."""
from math import pi,cos,sin
import streetkit as s
from streetkit import (kit,site,points_profile,washer,post,box,cylinder,
                       IRON,BAND,BLACK,SHOE,ZINC,NUT,CAP,EDGE,BRASS,METAL)
GLOSS='40665e'
MOSS='507d72'
PAINT='a83f30'
VERMILION='c95734'
WHITE='ece0c8'
TEAL='1d3939'
RAIL='28333c'
RUBBER='262529'
DARK='191e20'
STEEL='6d7b7e'
SITE='a46f41'
site.labels.update({GLOSS:0,MOSS:0,PAINT:0,VERMILION:0,WHITE:0,TEAL:0,
                    RAIL:0,RUBBER:7,DARK:7,STEEL:1,SITE:1})

def bin_casting():
    # Foot and folded housing. Keep the opening deeper than the
    # exposed rolled edge so the bag is visible from a walking camera.
    if s.lod==0:
        box((0,.201,0),(.46,.102,.45),RAIL)
        box((0,.522,0),(.448,.546,.45),GLOSS)
        box((0,.84,0),(.509,.106,.53),MOSS)
        box((0,.895,.058),(.345,.01,.19),DARK)
        box((0,.935,-.163),(.416,.088,.108),GLOSS)
        box((0,.62,.232),(.334,.158,.011),TEAL)
        return
    points_profile((0,0,0),[(.15,.435,.446,.023,BLACK),(.161,.466,.465,.026,RUBBER),
        (.216,.466,.465,.026,RAIL),(.234,.452,.46,.03,BAND),
        (.244,.444,.45,.028,DARK),(.27,.444,.45,.028,GLOSS),
        (.775,.46,.46,.037,GLOSS),(.804,.468,.469,.038,IRON)],'y')
    points_profile((0,0,0),[(.783,.472,.476,.037,BLACK),(.802,.475,.481,.039,DARK),
        (.809,.516,.53,.048,STEEL),(.819,.518,.54,.053,EDGE),
        (.862,.518,.54,.053,MOSS),(.898,.488,.526,.046,MOSS),
        (.902,.478,.512,.045,GLOSS),(.906,.381,.219,.052,GLOSS,.066),
        (.914,.366,.209,.045,CAP,.066),(.913,.34,.182,.042,STEEL,.066),
        (.895,.324,.165,.038,EDGE,.066),(.888,.324,.165,.038,BLACK,.066),
        (.813,.356,.199,.043,DARK,.066)],'y')
    # Access strip with ash tray, raised cowl and chrome rim.
    points_profile((0,.0,-.161),[(.896,.446,.137,.05,IRON),(.93,.446,.137,.05,MOSS),
            (.964,.398,.114,.043,GLOSS),(.976,.357,.099,.039,GLOSS),
            (.979,.297,.066,.025,NUT),(.977,.282,.054,.022,CAP),(.949,.262,.04,.016,BLACK)],'y')
    # The printed notice remains at z=.241, separate from its metal plate.
    points_profile((0,.62,0),[(.219,.357,.171,.018,GLOSS),(.232,.353,.165,.018,EDGE),
          (.237,.345,.161,.017,METAL),(.237,.336,.151,.015,TEAL),(.238,.329,.145,.012,TEAL)])
    for side in [-1,1]:
        x=.172*side
        post((x-.049,.809,-.246),(x+.049,.809,-.246),.024,STEEL,10)
        for k in range(5):
            z=(k-2)*.069
            points_profile((side*.222,.51,z),[(side*-.009,.039,.414,.016,GLOSS),
                          (side*.009,.033,.399,.014,MOSS),(side*.014,.019,.383,.009,GLOSS)],'x',2 if s.lod==2 else 1)
        for y in [.308,.744]:
            washer((x,y,.222),.012,.013,NUT)
        if s.lod==2:
            box((x,.766,-.237),(.074,.108,.018),STEEL,.004)
            box((x,.773,-.248),(.014,.078,.009),NUT,.003)
            for z in [-.181,.181]:
                washer((side*.219,.279,z),side*.011,.011,CAP,'x',6)
    if s.lod==2:
        for i in range(-6,7):
            post((i*.018,.969,-.182),(i*.018,.969,-.138),.0046,ZINC,5)
        for i in range(4):
            y=.354+i*.032
            box((0,y,.227),(.268,.017,.007),TEAL,.003)
            box((0,y+.008,.233),(.277,.011,.015),BAND,.003)
        for t in [-1,1]:
            for y in [.556,.684]:
                washer((t*.154,y,.237),.003,.0056,CAP,n=6)
            points_profile((t*.194,.524,0),[(.211,.018,.47,.008,GLOSS),(.231,.011,.46,.005,BAND)])
            points_profile((t*.194,.524,0),[(-.211,.018,.47,.008,GLOSS),(-.231,.011,.46,.005,BAND)])
        # Drain scoops on the back sheet.
        for y in [.295,.352,.409]:
            box((0,y,-.231),(.284,.023,.009),IRON,.004)
            box((0,y+.009,-.238),(.292,.013,.022),BAND,.003)
        washer((0,.67,-.228),-.019,.032,STEEL)
        washer((0,.67,-.244),-.008,.021,BLACK)
        box((0,.67,-.252),(.016,.026,.004),CAP)

def newspaper():
    if not s.lod:
        box((0,.214,0),(.73,.128,.522),RAIL)
        box((0,.715,0),(.681,.878,.454),PAINT)
        box((0,1.125,0),(.731,.073,.531),VERMILION)
        box((0,.84,.235),(.589,.384,.034),RAIL)
        box((0,.43,.237),(.552,.163,.028),RAIL)
        return
    near=s.lod==2
    r=.003 if near else 0.
    points_profile((0,0,0),[(.15,.712,.506,.016,DARK),(.18,.734,.522,.021,RUBBER),
            (.259,.734,.522,.021,RAIL),(.272,.723,.519,.022,STEEL),
            (.277,.699,.475,.021,RAIL),(.301,.67,.454,.022,RAIL),
            (1.13,.67,.454,.022,PAINT)],'y')
    # Folded rain hood and drip return above the newspaper door.
    points_profile((0,0,0),[(1.091,.675,.494,.029,DARK),(1.099,.726,.528,.037,STEEL),
                   (1.102,.732,.536,.039,VERMILION),(1.132,.732,.536,.039,PAINT),
                   (1.151,.705,.514,.037,VERMILION),(1.163,.653,.451,.026,PAINT)],'y')
    # Door surround, glazing gasket and jamb. The city's printed paper
    # sits inside the rebate at +.262, leaving its letters unobstructed.
    points_profile((0,.84,0),[(.222,.603,.396,.027,RAIL),(.245,.603,.396,.027,RAIL),
            (.255,.59,.389,.023,STEEL),(.264,.584,.38,.021,ZINC),
            (.269,.57,.368,.018,RAIL),(.269,.531,.34,.013,RAIL),
            (.265,.52,.329,.009,DARK),(.257,.508,.319,.009,BLACK),(.248,.504,.315,.007,BLACK)])
    # The quarter slot, lever, coin return and front sticker.
    points_profile((.121,.578,0),[(.218,.255,.113,.018,RAIL),(.245,.255,.113,.018,STEEL),
             (.26,.241,.102,.013,CAP)])
    box((.14,.59,.26),(.104,.015,.005),DARK,r*.4)
    box((.14,.6,.264),(.108,.006,.009),ZINC)
    washer((.038,.578,.26),.006,.022,NUT)
    washer((.038,.578,.264),.008,.017,VERMILION)
    box((.153,.55,.273),(.108,.009,.032),STEEL,r*.61)
    points_profile((0,.43,0),[(.222,.568,.158,.016,BLACK),(.238,.568,.158,.016,RAIL),
         (.246,.562,.152,.016,STEEL),(.248,.553,.143,.009,CAP),(.25,.545,.137,.008,RAIL)])
    box((-.157,.583,.236),(.177,.045,.019),RAIL,r)
    box((-.157,.581,.246),(.156,.026,.01),BLACK)
    # Hinges and pull handle. The lock cylinder remains clear of the paper.
    for y in [.712,.968]:
        box((-.289,y,.254),(.072,.061,.024),STEEL,r)
        cylinder(-.297,y,.274,[(-.042,0,''),(-.041,.012,NUT),(-.021,.012,ZINC),
                   (-.019,.014,RAIL),(.019,.014,EDGE),(.021,.012,RAIL),
                   (.042,.012,STEEL),(.042,0,CAP)],10 if near else 6)
        if near:
            for dx in [-.019,.024]:
                washer((-.297+dx,y,.266),.004,.005,CAP,n=6)
    for y in [.744,.918]:
        post((.28,y,.26),(.28,y,.292),.009,ZINC,8)
    post((.28,.732,.292),(.28,.929,.292),.011,NUT,10)
    washer((.276,.67,.261),.012,.012,METAL)
    box((.276,.669,.274),(.003,.01,.003),BLACK)
    # Weather hood above the switchable reading light.
    box((0,1.078,.243),(.323,.04,.062),RAIL,r*2)
    box((0,1.076,.276),(.298,.024,.013),VERMILION,r)
    if not near:return
    for side in [-1,1]:
        for x in [.258,.317]:
            for y in [.308,1.054]:
                washer((x*side,y,.224),.009,.007,ZINC,n=6)
        for z in [-.193,.193]:
            post((.334*side,.317,z),(.334*side,1.055,z),.005,VERMILION)
        for y in [.344,.384,.424,.464,.504]:
            box((.334*side,y,.0),(.008,.019,.254),RAIL,.002)
            box((.34*side,y+.007,.0),(.016,.013,.26),PAINT,.003)
        points_profile((side*.334,.788,0),[(side*-.002,.273,.261,.025,PAINT),
              (side*.007,.257,.248,.021,VERMILION),(side*.007,.239,.231,.017,WHITE),
              (side*.009,.231,.223,.014,PAINT)],'x',2)
        for j in range(4):
            # Pressed folded-paper insignia on the end cheeks.
            z=(.061+.014*(j%2))*side
            post((side*.345,.745+j*.023,-z),(side*.345,.745+j*.023,z),.0045,WHITE,6)
        post((side*.345,.854,-.079),(side*.345,.854,.079),.009,WHITE)
        box((side*.297,.69,-.23),(.026,.746,.01),RAIL,.002)
        for h in [.344,.731,1.043]:
            washer((side*.297,h,-.233),-.007,.008,NUT)
        for h in [.329,1.03]:
            box((side*.315,h,.231),(.009,.05,.013),STEEL,.003)
        for y in [.649,1.031]:
            washer((side*.283,y,.254),.005,.007,CAP)
    for h in [.366,.436,.506]:
        box((0,h,-.232),(.373,.022,.011),RAIL,.003)
        box((0,h+.009,-.24),(.39,.018,.026),PAINT,.005)

if __name__=='__main__':
    s.bake([('Litter',bin_casting),('EveningDraft',newspaper)],'Evening Draft and Street Bins')
