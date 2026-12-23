"""Gas City metro stations. Dimensions in metres with local Y up.
The lift always opens toward -X at the top. The installed mesh rotates
for the opposite sidewalk, retaining the street doors on both ends.
"""
import viaduct as v
from viaduct import s,kit,site,casting,box,post,solid,points_profile,plate,button,washer
from math import sqrt,cos,sin,pi

out=s.out=kit.out=site.out=casting.out=s.root/'.build-tools/overnight/concourse'
out.mkdir(parents=True,exist_ok=True)
INK='152330'
BLUE='1b3646'
WEB='304452'
RIB='415868'
SEAM='263846'
SOOT='101b20'
GLASS='23445a'
SILL='7d8886'
STEEL='959e9d'
CHROME='c8cbc1'
LEAD='697577'
BRONZE='bc9a5b'
ZINC='718185'
TILE='c7beaa'
GROUT='958e80'
STONE='adaca0'
PALE='dfd6bc'
CREAM='eadebf'
ROUTE='ebeee5'
TINT='bec6c8'
GREEN='74ffd0'
WARM='ffe2ab'
LAMP='e5f6ff'
GOLD='ffc455'
YELLOW='e7ac39'
GROUND='d5c8ad'
DECK='bcb49f'
ROOF='638090'
COVER='436071'
CHAIR='c3c6c4'
PAN='dfdfdb'

for mark,group in [(0,[INK,BLUE,WEB,RIB,SEAM,SOOT,CREAM]),
                   (1,[SILL,STEEL,CHROME,LEAD,BRONZE,ZINC]),(2,[TILE,GROUT,STONE,PALE]),
                   (3,[ROUTE,TINT]),(4,[GREEN,WARM,LAMP,GOLD]),(5,[YELLOW,GROUND,DECK]),
                   (7,[ROOF,COVER,GLASS]),(8,[CHAIR,PAN])]:
    site.labels.update({shade:mark for shade in group})

def call(end,side):
    x=.722*side
    plate((x,1.298,1.06*end),(.134,.412,.039),SEAM,.011)
    plate((x,1.298,1.086*end),(.121,.392,.026),STEEL,.009)
    plate((x,1.406,1.103*end),(.096,.093,.013),SOOT,.004)
    if s.lod==2:
        for k in [-1,1]:
            plate((x+k*.011,1.41,1.111*end),(.012,.038,.005),GOLD,.002,k*.671)
        for h in [1.122,1.471]:
            for j in [-1,1]:washer((x+.042*j,h,1.099*end),.003*end,.004,LEAD,n=6)
        for j in range(3):
            for k in range(6):
                if (j*k+k)%4:
                    washer((x+(k-2.5)*.011,1.324-j*.015,1.098*end),.004*end,.003,LEAD,n=5)
        kit.lathe([(end*d,r,c) for d,r,c in [
            (1.097,0,''),(1.097,.041,LEAD),(1.11,.041,LEAD),
            (1.116,.037,CHROME),(1.116,.032,GOLD),(1.111,.028,SOOT),
            (1.112,.027,STEEL),(1.117,.021,CHROME),(1.117,0,SILL)]],20,(x,1.208,0),'z')
    else:
        post((x,1.208,1.098*end),(x,1.208,1.114*end),.037,GOLD,8)

def doors(end):
    box((0,.073,1.02*end),(1.59,.145,.227),LEAD)
    box((0,1.258,.976*end),(1.297,2.378,.062),SOOT)
    for side in [-1,1]:
        x=.323*side
        plate((x,1.271,1.022*end),(.628,2.331,.069),STEEL,.007)
        plate((.718*side,1.237,.994*end),(.162,2.462,.135),PALE,.01)
        if not s.lod:
            box((x,1.754,1.071*end),(.631,.827,.056),INK)
            continue
        plate((x,1.746,1.074*end),(.622,.838,.062),BLUE,.013)
        plate((x,1.743,1.107*end),(.609,.789,.013),INK,.005)
        plate((x,1.259,1.059*end),(.624,.105,.039),TINT,.005)
        plate((x,.251,1.062*end),(.616,.198,.028),LEAD,.004)
        plate((x,2.33,1.083*end),(.615,.066,.066),WEB,.007)
        box((side*.631,1.269,end*1.034),(.032,2.352,.096),SILL)
        if s.lod==2:
            for h in (.163,.304):
                for j in (-1,1):button((x+j*.259,h,1.074*end),end,STEEL,.009)
            for h in (1.379,2.119):
                box((x,h,1.114*end),(.578,.013,.006),BRONZE)
            for k in (0,1):
                box((x,.147,(1.042+.055*k)*end),(.627,.006,.016),SOOT)
        call(end,side)
    if not s.lod:
        box((0,2.777,1.114*end),(1.756,.569,.221),TINT)
        box((0,2.482,1.282*end),(1.81,.089,.559),RIB)
        return
    # Recessed illuminated panel under a rolled zinc weather hood.
    points_profile((0,2.799,0),[(end*z,w,h,r,c) for z,w,h,r,c in [
        (.881,1.72,.683,.048,WEB),(1.144,1.785,.689,.042,WEB),
        (1.204,1.775,.678,.043,SILL),(1.222,1.742,.646,.038,STEEL),
        (1.222,1.709,.611,.032,INK),(1.218,1.687,.589,.025,TINT)]],n=s.lod)
    plate((0,2.45,end*1.284),(1.83,.105,.579),BLUE,.024)
    plate((0,2.511,end*1.281),(1.886,.036,.626),TINT,.008)
    plate((0,2.423,end*1.534),(1.817,.071,.096),WEB,.007)
    plate((0,2.398,end*1.326),(1.359,.036,.177),SOOT,.005)
    plate((0,2.38,end*1.326),(1.314,.022,.141),WARM,.004)
    if s.lod==2:
        for j in range(-6,7):
            box((.096*j,2.369,1.327*end),(.006,.006,.147),STEEL)
        for side in [-1,1]:
            for h in [2.581,3.01]:button((side*.847,h,1.22*end),end,CHROME,.009)
            post((side*.879,2.514,end*1.534),(side*.869,2.786,end*1.171),.015,STEEL)
        box((0,3.096,1.215*end),(1.604,.017,.016),GREEN)

def upper(h):
    # One real upper doorway. The back is a ventilated panel.
    plate((0,h+1.36,0),(1.503,2.873,1.969),BLUE,.028)
    plate((0,h+2.799,0),(1.773,.112,2.127),ROUTE,.016)
    plate((0,h+2.923,0),(1.841,.153,2.158),RIB,.023)
    box((-.788,h+1.186,0),(.078,2.365,1.405),INK)
    for side in [-1,1]:
        plate((-.837,h+1.192,.346*side),(.057,2.341,.666),STEEL,.007)
        plate((-.804,h+1.321,.838*side),(.183,2.717,.24),TILE,.014)
        if s.lod:
            plate((-.871,h+.121,.342*side),(.033,.195,.663),LEAD,.008)
            plate((-.874,h+1.225,.342*side),(.032,.085,.663),TINT,.003)
            plate((-.91,h+1.241,.828*side),(.045,.316,.127),STEEL,.007)
            post((-.926,h+1.231,.828*side),(-.951,h+1.231,.828*side),.041,GOLD,10)
    plate((-.809,h+2.589,0),(.235,.413,1.755),INK,.012)
    if s.lod:
        plate((0,h+3.024,0),(1.702,.082,1.988),ZINC,.014)
        plate((-.914,h+2.743,0),(.049,.037,1.72),GREEN,.006)
        plate((.752,h+1.49,0),(.069,1.394,1.03),INK,.011)
        for j in range(11):
            box((.794,h+1.025+.093*j,0),(.086,.041,.985),RIB,0.,-.36)
        for end in [-1,1]:
            plate((0,h+1.34,.99*end),(1.391,2.497,.037),WEB,.008)
            for side in [-1,1]:
                plate((.617*side,h+1.361,1.007*end),(.061,2.521,.052),SILL,.006)
            for j in range(5):
                box((0,h+.366+.493*j,end*1.016),(1.181,.46,.037),COVER)
            for j in [-1,1]:
                plate((.728*j,h+1.361,.955*end),(.106,2.72,.122),SILL,.01)

def lift(h):
    box((0,h*.5,0),(1.471,h,1.851),STONE)
    for end in [-1,1]:
        doors(end)
        box((end*.744,h*.5,0),(.056,h,1.475),COVER)
        for side in (-1,1):
            plate((side*.721,h*.5,end*.904),(.162,h,.133),BLUE,.009)
        if s.lod:
            for k in [-1,1]:
                x=.662*k
                plate((x,(h+3.04)*.5,.945*end),(.047,h-3.04,.043),SILL,.005)
                post((end*.777,.242,.753*k),(end*.777,h,.753*k),.028,STEEL,8)
            for z in [-.594,.594]:
                plate((end*.795,(h+3.14)*.5,z),(.036,h-3.14,.051),SILL)
            count=4 if h<10 else 7
            spacing=(h-3.14)/count
            for k in range(count):
                y=3.139+(k+.5)*spacing
                box((0,y,end*.927),(1.261,spacing-.065,.031),TILE)
                box((end*.767,y,0),(.054,spacing-.056,1.365),GLASS)
                plate((end*.774,y-spacing*.5,.0),(.062,.065,1.423),LEAD,.006)
                if s.lod==2:
                    for x in [-.555,.555]:
                        for side in [-1,1]:
                            button((x,y+side*spacing*.398,end*.941),end,SILL,.016)
        plate((end*.739,.396,0),(.093,.511,1.47),SEAM,.014)
    upper(h)

def seat(z):
    # Moulded seat shell, from the rolled front lip to the head rail.
    # Each profile supplies the centre, half width and rise at the sides.
    if not s.lod:
        box((4.046,.487,z),(.534,.099,.555),PAN)
        box((4.267,.722,z),(.087,.51,.521),CHAIR,.0,-.088)
        return
    curve=[(3.785,.444,.242,.017),(3.788,.49,.255,.031),(3.814,.513,.27,.032),
           (3.874,.518,.278,.039),(4.026,.477,.281,.053),(4.144,.48,.279,.047),
           (4.197,.508,.274,.041),(4.216,.541,.271,.041),(4.223,.633,.273,.055),
           (4.207,.71,.275,.068),(4.223,.823,.267,.066),(4.261,.941,.249,.052),
           (4.271,.968,.235,.042),(4.278,.989,.204,.024)]
    if s.lod==1:curve=[curve[i] for i in (0,2,4,6,7,9,11,13)]
    cross=[-1.,-.87,-.59,-.24,.0,.24,.59,.87,1.] if s.lod==2 else [-1.,-.54,.0,.54,1.]
    upper=[]
    lower=[]
    for i,(x,y,w,d) in enumerate(curve):
        x0,y0,*_=curve[max(0,i-1)]
        x1,y1,*_=curve[min(i+1,len(curve)-1)]
        dx,dy=(x1-x0),(y1-y0)
        length=sqrt(dx**2+dy**2)
        u,r=-dy/length,dx/length
        bend=min(1.,max(.0,(i-.9)/(len(curve)-2)))
        row=[]
        rim=[]
        for t in cross:
            sweep=t*t*d
            row.append(s.v3((x-bend*sweep,y+(1.-bend)*sweep,z+t*w)))
            rim.append(s.v3((x-bend*sweep-u*.038,y+(1.-bend)*sweep-r*.038,z+t*w)))
        upper.append(row)
        lower.append(rim)
    def patch(a,b,paint):
        for i in range(1,len(a)):
            kit.mesh.faces.new([a[i-1],a[i],b[i],b[i-1]]).material_index=s.tint(paint)
    for layer,shade in [(upper,PAN),(lower,CHAIR)]:
        for i in range(1,len(curve)):patch(layer[i-1],layer[i],shade)
    for end in (0,-1):
        patch(upper[end],lower[end],CHAIR)
        patch([row[end] for row in upper],[row[end] for row in lower],CHAIR)
    if s.lod==2:
        # Support ribs and attachment screws on the back face.
        for side in [-1,1]:
            zz=z+side*.16
            post((4.096,.352,zz),(4.276,.544,zz),.024,LEAD,8)
            post((4.276,.544,zz),(4.273,.734,zz),.024,LEAD,8)
            post((4.259,.625,zz),(4.314,.625,zz),.033,STEEL,8)

def bench():
    for i in range(4):seat((i-1.5)*.609)
    plate((4.083,.362,0),(.168,.114,2.438),SILL,.012)
    for end in [-1,1]:
        z=.899*end
        plate((4.082,.044,z),(.504,.095,.239),WEB,.009)
        plate((4.094,.194,z),(.148,.326,.122),WEB,.009,-.153)
        if s.lod:
            plate((4.07,.391,z),(.477,.088,.148),LEAD,.011)
            plate((4.09,.208,z),(.253,.049,.095),STEEL,.009,.876)
        if s.lod==2:
            for x in (3.911,4.26):
                washer((x,.09,z),.024,.023,STEEL,'y',6)
            for sign in [-1,1]:
                button((4.074,.381,z+.079*sign),sign,STEEL,.021)
    if not s.lod:return
    for z in (-1.225,0.,1.225):
        post((4.154,.346,z),(4.116,.677,z),.031,STEEL,8)
        plate((4.03,.677,z),(.352,.055,.076),LEAD,.013)
        if s.lod==2:
            plate((4.019,.698,z),(.329,.039,.084),SEAM,.016)
            washer((4.12,.717,z),.008,.014,CHROME,'y',6)

def board():
    # Retain the original 3D station lettering on both sides.
    for end in [-1,1]:
        post((.663*end,.152,0),(.663*end,.607,0),.023,SILL,8 if s.lod else 4)
        if s.lod:
            plate((.663*end,.555,0),(.245,.065,.162),RIB,.008)
            box((.663*end,.229,0),(.171,.087,.127),LEAD)
    if not s.lod:
        box((0,0,0),(1.943,.466,.146),INK)
        box((0,.226,0),(1.935,.049,.147),ROUTE)
        return
    points_profile((0,0,0),[(d,w,h,r,c) for d,w,h,r,c in [
        (-.071,1.817,.362,.018,INK),(-.079,1.854,.397,.024,ZINC),
        (-.079,1.908,.444,.039,STEEL),(-.056,1.947,.484,.043,WEB),
        (.056,1.947,.484,.043,WEB),(.079,1.908,.444,.039,STEEL),
        (.079,1.854,.397,.024,ZINC),(.071,1.817,.362,.018,INK)]],n=1+s.lod)
    for end in [-1,1]:
        plate((0,.216,.077*end),(1.82,.038,.016),ROUTE,.005)
        plate((0,-.213,.079*end),(1.669,.011,.011),GREEN,.003)
        if s.lod==2:
            for side in [-1,1]:
                for y in [-.158,.158]:button((.935*side,y,.078*end),end,CHROME,.009)

def parapet():
    # A unit length of guardrail. Sections fit between the lift landings.
    box((0,.223,0),(.091,.481,1.),WEB)
    if not s.lod:
        box((0,1.079,0),(.127,.109,1.),STEEL)
        for z in (-.453,.0):box((0,.754,z),(.068,.654,.058),WEB)
        return
    plate((0,.466,0),(.102,.055,1.),LEAD,.008)
    post((0,1.081,-.501),(0,1.081,.501),.048,CHROME,8 if s.lod==2 else 5)
    plate((0,.554,0),(.047,.047,1.),RIB,.008)
    plate((0,.986,0),(.055,.055,1.),RIB,.006)
    for i in range(5):
        w=.061 if i==0 else .033
        height=.641 if i==0 else .461
        box((.0,.766,.2*i-.462),(w,height,w),BLUE)
    for side in [-1,1]:
        box((.046*side,.358,0),(.008,.064,1.),TINT)
        if s.lod==2:
            for z in (-.439,.444):button((side*.045,.186,z),side,STEEL,.019,'x')

def awning():
    box((4.234,1.407,0),(.126,2.823,.118),WEB)
    box((3.104,2.873,0),(2.504,.137,.127),RIB)
    box((3.862,2.438,0),(1.117,.109,.109),LEAD,.0,-.786)
    plate((2.67,2.783,0),(1.271,.107,.185),INK,.011)
    plate((2.67,2.731,0),(1.178,.051,.135),LAMP,.013)
    if not s.lod:return
    plate((4.234,.053,0),(.253,.111,.234),BLUE,.009)
    plate((4.234,.178,0),(.166,.17,.164),LEAD,.008)
    for end in (-1,1):
        box((4.234,1.614,end*.064),(.164,2.341,.029),RIB)
        box((3.084,2.931,end*.068),(2.497,.062,.044),LEAD)
        box((4.234,1.616,end*.082),(.092,.704,.013),TINT)
        if s.lod==2:
            for x in [2.111,3.229]:
                box((x,2.74,end*.069),(.056,.083,.043),ZINC,.006)
            v.panel([(4.132,1.921),(4.328,1.921),(4.328,2.326),
                     (3.887,2.489),(3.761,2.326)],end*.087,.028,RIB)
            v.panel([(3.176,2.762),(3.642,2.762),(3.681,2.593),
                     (3.556,2.498)],end*.089,.032,RIB)
            for x,y in [(4.172,2.054),(4.172,2.221),(3.962,2.31),(3.391,2.699),(3.55,2.641)]:
                button((x,y,end*.099),end,STEEL,.021)
            for x in (4.13,4.336):
                washer((x,.11,.083*end),.022,.019,STEEL,'y',6)
    if s.lod==2:
        for i in range(12):
            box((2.173+.091*i,2.706,0),(.008,.015,.148),STEEL)
        for x in [1.933,3.91]:
            plate((x,2.875,0),(.074,.171,.172),WEB,.011)

def roof():
    # Rolled weather roof, raised seams and eaves over the waiting area.
    # Roll the crown upward. The low edge clears the car and the lift.
    steps=[3,6,14][s.lod]
    def height(t):return 3.102+.164*(1.-(2*t-1.)**2)
    for i in range(steps):
        a=i/steps
        b=(i+1)/steps
        x=1.811+(a+b)*1.341
        y0=height(a)
        y1=height(b)
        width=2.682/steps
        theta=(y1-y0)/width
        box((x,(y0+y1)*.5,0),(sqrt(width**2+(y1-y0)**2)+.004,.079,33.511),
            ROOF,.0,theta)
        if s.lod==2:
            box((1.811+b*2.682,y1+.052,0),(.016,.043,33.52),ZINC)
    box((3.144,2.983,0),(2.647,.099,33.49),CREAM)
    for end in (-1,1):
        x=1.834 if end<0 else 4.424
        box((x,3.003,0),(.141,.215,33.544),ROUTE)
        box((x+.069*end,2.914,0),(.047,.033,33.527),LAMP)
        if not s.lod:continue
        box((x+.058*end,3.119,0),(.125,.079,33.55),SILL)
        box((x+.071*end,3.063,0),(.023,.014,33.524),CHROME)
        z=16.728*end
        path=[(1.814,2.94),(4.48,2.94)]
        for i in range(10):
            t=1.-i/9.
            path.append((1.814+t*2.67,height(t)+.047))
        v.panel(path,z,.056,TINT)
        box((3.161,2.969,16.76*end),(2.59,.042,.029),SILL)
    if s.lod:
        for j in range(11):
            box((1.991+.237*j,2.929,0),(.039,.033,33.491),SILL)
        for j in range(13):
            box((3.154,2.913,(j-6)*2.572),(2.609,.038,.05),RIB)

def platform():
    box((3.044,-.311,0),(2.895,.448,33.401),STONE)
    box((3.054,-.051,0),(2.878,.096,33.41),GROUND)
    box((1.879,.01,0),(.462,.022,33.401),YELLOW)
    box((1.618,-.189,0),(.068,.361,33.415),BLUE)
    box((4.47,-.241,0),(.114,.431,33.404),TINT)
    box((4.529,-.134,0),(.035,.048,33.402),WARM)
    if not s.lod:return
    box((1.628,-.024,0),(.061,.071,33.398),LEAD)
    box((2.145,-.001,0),(.045,.008,33.398),GROUT)
    box((4.489,-.488,0),(.104,.103,33.413),RIB)
    box((4.381,-.534,0),(.264,.082,33.403),BLUE)
    box((3.703,-.558,0),(.196,.108,33.412),WEB)
    box((1.905,-.548,0),(.324,.133,33.424),WEB)
    for j in range(9):
        z=(j-4)*4.073
        box((3.052,-.619,z),(2.734,.163,.154),WEB)
        box((2.886,-1.09,z),(2.552,.158,.214),RIB,.0,.363)
        if s.lod==2:
            box((3.01,-.697,z),(2.701,.048,.267),RIB)
            box((2.876,-1.165,z),(2.521,.055,.259),SILL,.0,.363)
            for end in [-1,1]:
                v.panel([(3.619,-.575),(4.357,-.575),(4.357,-.721),
                         (3.808,-.951)],z+end*.112,.043,BLUE)
                for k in range(3):
                    button((3.811+.161*k,-.689,z+end*.126),end,STEEL,.031)

if __name__=='__main__':
    v.bake([('WindwardLift',lift,(9.463,),(-5.5,0,0)),('CrosstownLift',lift,(15.834,),(-8.4,0,0)),
            ('Seats',bench,(),(0,0,0)),('StationBoard',board,(),(3.202,-5.45,2.364)),
            ('Guard',parapet,(),(4.416,0,0)),('CanopyPost',awning,(),(0,-2.6,0)),
            ('WeatherRoof',roof,(),(0,0,0)),('Platform',platform,(),(0,0,0))],
            'Metro Stations')
