"""A porcelain-enamel counter, fluted booths and a stainless kitchen pass."""
from displays import *
from tableware import cup,plate,urn,shakers,napkins,cruet

OX='88272a'
LIP='d8af89'
PINE='1a4740'

def booth(x,z,n=10):
    # Vertical channels, rolled top and contrasting welt on the seat back.
    w=.165
    block('Back board',x,.77,z-.045,n*w+.036,.768,.167,'511815',2,.058,-.095)
    for i in range(n):
        ax=x+(i-(n-1)*.5)*w
        def channel(u,v):
            dx=u-.5
            thickness=.043*max(.001,1.-(2*dx)**2)**.399
            sag=.019*sin(v*pi)+.006*cos(v*9.)
            return ax+w*dx,.474+.671*v+.009*sin(pi*u)*v,z+.108+thickness+sag-.064*v
        grid('Leather roll',channel,15,14,OX,2,.009)
        curve('Rolled seam',[channel(u/16,.994) for u in range(17)],.004,LIP,2)
        if i<n-1:
            curve('Stitched seam',[channel(.974,j/10) for j in range(11)],.002,'55231d',2)
    block('Seat cushion',x,.434,z+.21,n*w+.042,.155,.485,OX,2,.061)
    rail((x-n*w*.49,.417,z+.456),(x+n*w*.49,.417,z+.456),.004,LIP)
    block('Kick',x,.197,z+.177,n*w,.369,.388,WALNUT,WOOD,.032)
    for s in (-1,1):
        block('End cap',x+s*n*w*.5,.772,z-.008,.041,.737,.14,OX,2,.019,-.09)
    rail((x-n*w*.51,1.145,z-.01),(x+n*w*.51,1.145,z-.01),.012,STEEL)

def table(x,z,flip):
    lathe('Pedestal',x,0,z,[(0,.29),(.03,.291),(.066,.233),(.085,.124),(.11,.062),(.67,.06),(.718,.17)],STEEL,METAL)
    block('Laminate',x,.781,z,1.252,.068,.724,'efe6ce',PORCELAIN,.031)
    block('Chrome bullnose',x,.742,z,1.26,.049,.731,STEEL,METAL,.024)
    for h in (.735,.748):
        block('Pressed ridge',x,h,z+.365,1.203,.005,.006,INK,METAL,.002)
    x0=x-flip*.312
    napkins(x0,.815,z-.126)
    cruet(x0+flip*.105,.815,z-.156,'b52314')
    cruet(x0+flip*.19,.815,z-.156,'f6ad1e')
    shakers(x0+flip*.22,.815,z+.029)
    plate(x+flip*.048,.815,z+.068,.71)
    cup(x+flip*.048,.826,z+.068,WHITE,flip)
    plate(x+flip*.314,.815,z+.099)
    # A short stack complete with syrup and a pat of butter.
    for j in range(3):
        lathe('Pancakes',x+flip*.314+.005*cos(j*3),.827+j*.018,z+.099,
            [(0,.078),(.003,.084),(.014,.085),(.018,.077)],'ce7a33',CUT)
    bead('Maple syrup',x+flip*.314,.882,z+.099,(.07,.009,.059),'964116',2)
    block('Butter',x+flip*.307,.894,z+.112,.048,.016,.036,'ffe79a',2,.006)

def pass_through():
    tiling(1.,2.83,('8eaa9c','9ab4a5','b4c3b8','91ada1'),.271)
    counter(.922,-1.061)
    # Heated shelf with a shadowed opening behind it.
    block('Stainless surround',0,1.732,-1.389,1.824,1.223,.147,STEEL,METAL,.028)
    block('Service opening',0,1.723,-1.304,1.739,1.134,.059,'17201f',0,.024)
    for j in range(19):
        block('Baffle',(j-9)*.088,2.128,-1.256,.052,.251,.079,'4f5352',METAL,.01,.331)
    for h in (1.211,1.731,2.3):
        block('Kitchen pass',0,h,-1.162,1.789,.052,.547,STEEL,METAL,.012)
        for i in range(2):
            block('Serving edge',0,h+.016*i,-.889,1.768,.006,.009,'6d787f',METAL)
        if h>1.61:
            block('Heat lamps',0,h-.033,-.96,1.65,.014,.052,'ffbe78',GLOW)
            area(0,h-.057,-.96,17.,1.55,.099,(1.,.493,.196),(0,h-.239,-1.181))
    for i in range(-2,3):
        for j in range(rnd.randint(5,13)):
            plate(i*.334+rnd.uniform(-.007,.007),1.24+j*.016,-1.102)
        if i%2==0:
            for j in range(2):
                cup(i*.32,1.76+j*.095,-1.023)
    for x in (-1.313,1.313):
        if x<0:
            urn(x,.95,-.958)
        else:
            urn(x-.21,.95,-1.01,'b0723d')
            urn(x+.21,.95,-1.01)
        shelf(x,1.968,.698)
        for i in range(3):
            for j in range(2+i%2):
                cup(x+(i-1)*.179,1.997+j*.092,-1.205)
    for x in (-.836,.836):
        shakers(x,.95,-.829)
        napkins(x+.124,.95,-.958)
    for i in range(4):
        lathe('Tea pots',-.42+i*.28,.95,-.954,[(0,.074),(.11,.097),(.163,.047),(.172,.055)],PINE,2)
        bead('Tea knob',-.42+i*.28,1.136,-.954,(.022,.021,.022),STEEL,METAL)

def diner():
    shell('Diner',11,'49544c')
    pass_through()
    w.plane=1
    for s in (-1,1):
        x=.887*s
        booth(x,.164)
        # Vary the two settings, including a second coffee in the left booth.
        table(x,.995,s)
        if s<0:
            plate(x+.118,.815,1.205,.688)
            cup(x+.118,.827,1.205,PINE)
        pendant(x,1.775,.944,'7c1712',1.08,'ffe3b2')
    for x in (-1.81,1.81):
        area(x,2.53,1.246,23.,.648,.26,(1.,.677,.436),(x*.722,.91,.301))

if __name__=='__main__':shoot({11:diner})
