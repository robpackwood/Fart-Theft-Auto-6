"""Bespoke jackets and shirts. The camera sees the mannequins at street level."""
from displays import *

def jacket(x,z,y,base,trim,tie,angle):
    first=len(kit.group.objects)
    w.plane=1
    def section(u):
        # Fit the side seam between the shoulder, the waist and an open hem.
        def shape(h,values):
            i=next((i for i in range(1,len(h)) if h[i]>=u),len(h)-1)
            s=(u-h[i-1])/(h[i]-h[i-1])
            return values[i-1]*(1.-s)+values[i]*s
        levels=(0.,.08,.31,.48,.66,.81,.89,.935,.984,1.)
        return (shape(levels,(.226,.218,.198,.194,.222,.246,.247,.218,.132,.081)),
                shape(levels,(.154,.151,.147,.145,.161,.164,.154,.141,.117,.091)))
    def point(u,v):
        a=(u-.5)*tau
        ax,az=section(v)
        belly=sin(pi*v)**.5
        rip=.0037*cos(a*15+v*2.6)+.004*sin(a*9-v*5)+.0044*sin(a*6+v*29)*belly
        gap=.071*exp(-v*15.)*exp(-abs(a)*9)
        return (x+sin(a)*(ax+rip),y+v*.846+gap,z+cos(a)*(az+rip))
    grid('Waisted coat',point,84,64,base,CLOTH,.006)
    def front(dx,v,raised=.011):
        ax,az=section(v)
        return (x+dx,y+.846*v,z+az*sqrt(max(.05,1.-(dx/ax)**2))+raised)
    def pattern(label,pts,c,high=.018):
        # Cut pieces traced over the front, tessellated to wrap the chest.
        def pt(u,v):
            t=v*(len(pts)-1)
            i=min(len(pts)-2,int(t))
            w=t-i
            a,b=pts[i:i+2]
            left=a[0]*(1-w)+b[0]*w
            right=a[1]*(1-w)+b[1]*w
            return front(left+(right-left)*u,a[2]*(1-w)+b[2]*w,high+.004*sin(pi*u))
        grid(label,pt,12,12*(len(pts)-1),c,CLOTH,.003)
    pattern('Poplin',[(0,.002,.47),(-.114,.114,.934),(-.07,.07,.998)],WHITE)
    pattern('Silk tie',[(-.018,.018,.54),(-.031,.031,.64),(-.012,.012,.912)],tie,.032)
    pattern('Knot',[(-.011,.011,.90),(-.028,.028,.947),(-.018,.018,.974)],tie,.036)
    for s in (-1,1):
        def section_side(rows):
            return [(s*a,s*b,t) for a,b,t in rows]
        pattern('Collar',section_side([(.058,.06,.832),(.018,.089,.948),(.063,.078,.996)]),'ede3cc',.042)
        pattern('Notched lapel',section_side([(.0,.004,.424),(.031,.098,.651),(.091,.171,.856),(.103,.132,.877)]),trim,.031)
        pattern('Lapel gorge',section_side([(.084,.157,.843),(.086,.171,.901),(.065,.09,.992)]),trim,.038)
        curve('Hand rolled edge',[front(s*d,u,.038) for d,u in [(0,.431),(.031,.651),(.09,.856),(.081,.93)]],.0026,base,CLOTH)
        pattern('Hip flap',section_side([(.089,.187,.201),(.077,.19,.217),(.076,.185,.267)]),trim,.014)
        curve('Flap piping',[front(s*d,.265,.022) for d in (.077,.1,.13,.16,.18)],.002,trim,CLOTH)
        def sleeve(u,v):
            a=tau*u
            size=.065+.022*v+.009*sin(pi*v)-.011*exp(-((v-.41)/.07)**2)
            size+=.004*cos(a*6+v*34)
            size*=min(1.,max(.01,(1.-v)/.093)**.5)
            center=.222+.061*(1-v)+.013*sin(v*pi)
            return (x+center*s+size*sin(a),y+.059+.70*v,z+.046*(1-v)**4+size*cos(a))
        grid('Set sleeve',sleeve,36,49,base,CLOTH,.006)
        curve('Cuff hem',[sleeve(i/32,.022) for i in range(33)],.003,trim,CLOTH)
        for j in range(4):
            bolt(x+s*.321,y+.092+j*.022,z+.092,.0087,'73563c')
        lathe('French cuff',x+s*.284,y+.039,z+.044,[(.0,.058),(.026,.057)],WHITE,CLOTH)
    for j in (0,.09):
        bolt(*front(.008,.405+j,.022),.014,'5f4531')
    curve('Overlap',[front(.014-.045*exp(-u*7),u,.010) for u in (.066,.08,.12,.23,.30,.416,.498)],.0021,trim,CLOTH)
    pattern('Welt pocket',[(.106,.2,.681),(.106,.2,.702)],trim,.029)
    pattern('Pocket square',[(.123,.184,.701),(.127,.178,.713),(.152,.156,.742)],WHITE,.025)
    rail((x,.21,z),(x,y+.527,z),.024)
    lathe('Neck block',x,y+.779,z,[(0,.108),(.04,.097),(.125,.086)],'b68e68',CLOTH)
    lathe('Brass finial',x,y+.902,z,[(0,.091),(.014,.09),(.021,.037),(.067,.022)],GOLD,METAL)
    bead('Turned top',x,y+.978,z,(.035,.027,.035),WALNUT,WOOD)
    turn_group(first,x,z,angle)

def rail_coat(x,y,z,tone,side):
    first=len(kit.group.objects)
    # A row of blazers in three-quarter profile, with space above the hooks.
    path=[(x+.044*cos(j*.61),y+.037*sin(j*.61),z) for j in range(9)]
    curve('Hook',path+[(x,y-.119,z)],.006,STEEL,METAL)
    curve('Beech hanger',[(x+dx,y-.105-.32*abs(dx),z) for dx in (-.228,-.14,0.,.14,.228)],.018,TEAK,WOOD)
    def drape(u,t):
        a=tau*u
        depth=.061+.009*sin(12*a+t)+.008*cos(6*a+2*t)
        r=.229*(1.-.09*sin(pi*t))
        return (x+r*sin(a),y-.96+.85*t-.075*abs(sin(a))*t**4,z+depth*cos(a))
    grid('Wool',drape,24,12,tone,CLOTH)
    for sign in (-1,1):
        curve('Sleeve',[(x+.197*sign,y-.2,z),(x+.213*sign,y-.49,z+.017),(x+.214*sign,y-.916,z+.012)],.046,tone,CLOTH)
    curve('Collar',[(x-.17,y-.161,z+.032),(x-.02,y-.14,z+.066),(x+.05,y-.373,z+.064)],.019,tone,CLOTH)
    turn_group(first,x,z,1.167*side)

def tailor():
    shell('Tailor',13,'455263')
    block('Panelled alcove',0,1.52,-1.454,3.92,2.74,.166,'563728',WOOD)
    for j in range(13):
        block('Stile',(j-6)*.298,1.56,-1.36,.022,2.6,.028,TEAK,WOOD)
    for j in (-1,1):
        x=j*.91
        for y in (.752,2.42):
            shelf(x,y,1.77,.56)
        for end in (-1,1):rail((x+end*.831,2.41,-.953),(x+end*.831,2.137,-.953),.009)
        rail((x-.84,2.145,-.953),(x+.84,2.145,-.953),.016)
        colors=['302f32','3b3c43','585b62','606062','22404e','1a3041','b1b1ab','bda98e','a57a51','71302c','532622','382126']
        for i in range(12):
            rail_coat(x+(i-5.5)*.129,2.146,-.966+rnd.uniform(-.021,.024),colors[i],j)
    w.plane=1
    for x in (-1.36,.06,1.37):
        pendant(x,2.089,.37,'272934',.89)
    block('Raised display',0,.375,.746,3.92,.747,1.03,TEAK,WOOD)
    block('Plinth',0,.752,.746,3.96,.041,1.09,'92714d',WOOD)
    jacket(-.685,.655,.97,'28313f','354454','922b24',-.264)
    jacket(.654,.598,.94,'a9805c','987052','253647',.248)
    for i,color in enumerate(['3d5262','712a25','ded4bf','29323e']):
        x=-.054+rnd.uniform(-.018,.018)
        y=.806+i*.069
        block('Folded cotton',x,y,1.01,.333,.071,.396,color,CLOTH,.034)
        block('Hem',x,y+.01,1.204,.289,.007,.008,color,CLOTH,.002)
        block('Paper band',x-.057,y,1.01,.042,.076,.401,'dfd2b8',0,.009)
    for j in [-1.,1.]:
        x=j*1.31
        lathe('Blocked crown',x,.781,.737,[(0,.22),(.022,.206),(.023,.152),(.124,.126),(.173,.115),(.189,.11),(.165,.074),(.174,.001)],'baa388' if j==1. else '604e41',CLOTH)
        lathe('Ribbon',x,.81,.737,[(0,.151),(.048,.14)],INK,CLOTH)
        area(x,2.39,1.51,21.,.48,.54,(1.,.823,.63),(x*.45,1.26,.64))

if __name__=='__main__':shoot({13:tailor})
