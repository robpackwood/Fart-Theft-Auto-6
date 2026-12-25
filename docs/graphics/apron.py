"""Gas City street kitchens. Fit the bibs over the resident T-shirt.
All coordinates in metres. Metalwork uses the familiar Y-up, +Z front.
"""
from math import cos, sin, pi, exp
import json
import bpy
from metalwork import Machine, X, Y, Z, FABRIC, BRASS, COAT, DARK, CHROME
from sculpt import smooth, source, out

# Variant, citizen_tailor build, fitted T-shirt pattern.
# Rechecked against the resident body and skin by pack_apron.gd.
STAFF=[(435,0,1),(436,-2,0),(438,-1,0),(433,-2,1),(440,0,0),(445,1,1)]
TWILL, TAPE, PIPING, WEB, TAN = '333e46','55616a','b39160','8c5a37','b68454'
GOLD='c49355'


def apron(w,build,fitted):
    size=min(1.32,max(-1.23,build))
    taper={1:1.,2:-1.,-1:-.55}.get(build,0.)
    bulk=.014*size-.004
    width=.166+.011*size+.005*fitted
    chest=.173+.012*size-.01*fitted+.009*taper
    waist=.145+.017*size-.013*fitted-.011*taper
    # Height, horizontal radius, projection from body centre, wrap angle.
    # Extra ease bridges the waistband, thigh and front of the shirt.
    rows=[(.657,width+.041,.187+bulk,1.19),(.669,width+.04,.186+bulk,1.2),
          (.709,width+.039,.182+bulk,1.235),(.767,width+.033,.177+bulk,1.31),
          (.823,width+.031,.169+bulk,1.39),(.867,width+.031,.166+bulk,1.47),
          (.911,width+.034,.166+bulk,1.56),(.947,max(width+.023,waist+.034),.168+bulk,1.64),
          (.985,waist+.039,.166+bulk-.008*taper,1.7),(1.012,waist+.031,.159+bulk-.007*taper,1.73),
          (1.046,waist+.022,.148+bulk-.006*taper,1.7),(1.078,waist+.021,.141+bulk,1.42),
          (1.129,(waist+chest)*.51+.018,.145+bulk+.008*fitted,1.009),
          (1.183,chest+.014,.154+bulk+.019*fitted+.004*taper,.778),
          (1.224,chest+.013,.159+bulk+.02*fitted+.006*taper,.715),
          (1.268,chest+.018,.152+bulk+.013*fitted+.006*taper,.659),
          (1.303,chest+.022,.141+bulk+.006*fitted+.003*taper,.623),
          (1.319,chest+.023,.134+bulk+.003*fitted,.632)]
    def point(h,u,d=.0):
        for a,b in zip(rows,rows[1:]):
            if h<=b[0]:
                break
        l=(h-a[0])/(b[0]-a[0])
        rx,rz,span=[x+(y-x)*l for x,y in zip(a[1:],b[1:])]
        theta=u*span
        side=sin(theta)
        x=(rx+d)*side
        low=1.-smooth(.68,.97,h)
        drape=.004*sin(u*15+3*h)+.0021*sin(23*u+7*h)
        drape+=.006*low*sin(theta*7+1.8*h)
        drape+=.005*sin(86*h-7*side+4*side**2)*exp(-((h-1.052)/.155)**2)
        y=h+.004*sin(u*4+.3)*low+.008*(1.-cos(theta))*low
        return x,y,(rz+d+drape)*cos(theta)
    def panel(name,heights,a,b,d,c,role=FABRIC,n=22):
        cols=n if w.lod else min(8,n)
        pts=[point(h,a+(b-a)*j/cols,d) for h in heights for j in range(cols+1)]
        faces=[]
        for i in range(len(heights)-1):
            for j in range(cols):
                k=i*(cols+1)+j
                faces.append((k,k+1,k+cols+2,k+cols+1))
        w.add(name,pts,faces,c,role)
    all_heights=[a[0] for a in rows]
    heights=all_heights if w.lod else all_heights[::2]+[all_heights[-1]]
    panel('Cut twill',heights,-1.,1.,0.,TWILL,n=30)
    panel('Waist tape',[.997,1.013,1.032],-1.,1.,.005,TAPE,n=30)
    # Continue the ties around the back. The shader shades both cloth faces.
    tie=[]
    for i in range(17):
        a=1.66+i*(2.*pi-3.32)/16
        for h in [1.003,1.035]:
            tie.append(((waist+.035)*sin(a),h+.006*sin(3*a),(.152+bulk)*cos(a)))
    w.add('Strap behind waist',tie,[(i,i+1,i+3,i+2) for i in range(0,32,2)],TWILL,FABRIC)
    # Rolled rib-knit collar. It covers the throat cut as the cook looks
    # down. Mount the band on the same chest bones as the neck opening.
    sections=[]
    for y,rx,rz in [(1.392,.104,.113),(1.414,.105,.111),(1.418,.102,.108),
                    (1.423,.087,.095),(1.422,.08,.086),(1.409,.067,.061)]:
        sections.append([(sin(a)*rx,y-.041*max(0.,cos(a))**2,cos(a)*rz-.006) for a in w.loop(32 if w.lod else 12)])
    w.loft('Rib binding',sections,'ac9e89',FABRIC,loop=True)
    for s in [-1,1]:
        # Heavy tape sits flat against the neck. The buckle is attached
        # to the front panel with leather and a headed brass pin.
        head=point(1.298,s*.82,.004)
        path=[head,(s*.101,1.365,.088+bulk*.73),(s*.102,1.398,.058+bulk*.47),
              (s*.093,1.427,.019),(s*.089,1.428,-.025),(s*.076,1.416,-.076),
              (s*.046,1.398,-.11),(.0,1.395,-.119)]
        strap=[]
        for i,(x,y,z) in enumerate(path):
            for k in [-1,1]:
                strap.append((x+.012*k*s*(1.-smooth(4.,7.,i)),y+.012*k*smooth(4.,7.,i),z))
        w.add('Leather neck strap',strap,[(i,i+1,i+3,i+2) for i in range(0,len(strap)-2,2)],WEB,FABRIC)
        if not w.lod:
            continue
        panel('Hem tape',heights,s*.968,s,.0016,TAPE,n=1)
        w.tube('Stitched piping',[point(h,s*.966,.002) for h in heights],.00135,PIPING,FABRIC,n=5)
        p=point(1.293,s*.82,.006)
        w.plate('Leather tab',p,(.026,.059,.011),WEB,FABRIC,.004,.39*s,Y)
        p=point(1.311,s*.82,.014)
        w.bead('Strap ring',p,.014,.0032,GOLD,BRASS,(s*.38,0,1),14,6)
        w.rivet(point(1.276,s*.82,.012),.0055,(s*.42,0,1),GOLD,BRASS)
        w.pipe('Tie ends',[(0.,1.022,-.15-bulk),(.051*s,.994,-.176-bulk),
               (.079*s,.907,-.163-bulk),(.09*s,.814,-.179-bulk)],.009,TAPE,FABRIC,3,n=5)
    if not w.lod:
        return
    pocket=[.756,.791,.844,.891,.926,.95]
    panel('Partition pocket',pocket,-.67,.67,.01,TWILL,n=22)
    panel('Pocket fold',[.934,.95],-.67,.67,.012,TAPE,n=22)
    for u in [-.652,-.125,.65]:
        w.tube('Pocket seam',[point(h,u,.012) for h in pocket],.0014,PIPING,FABRIC,n=4)
    for h,d,span in [(.671,.002,1.),(1.31,.002,.99),(.944,.013,.66),(.764,.012,.66)]:
        w.tube('Topstitch',[point(h,span*i/15,d) for i in range(-15,16)],.00112,PIPING,FABRIC,n=4)
    chest_pocket=[1.125,1.152,1.181,1.212,1.232]
    panel('Order book',chest_pocket,-.78,-.134,.009,TAPE,n=9)
    panel('Order book trim',[1.216,1.231],-.78,-.134,.012,WEB,n=10)
    for j in range(2):
        p=point(1.241,-.282-.157*j,.006)
        w.flange('Pencil',p,.067 if j else .086,.005,'cc902d' if j else '212425',COAT,Y,7)
        w.flange('Clip',(p[0],p[1]+.025,p[2]+.004),.029,.002,'dcc9a5',CHROME,Y,6)
    panel('Hide patch',[1.211,1.23,1.25],.135,.747,.004,TAN,n=8)
    for u in [.214,.669]:
        w.rivet(point(1.232,u,.006),.003,(.21,0,1),GOLD,BRASS)
    for j in [-1,0,1]:
        # A small stamped steam mark.
        w.tube('Steam stamp',[point(1.231+.015*k,.44+.113*j+.022*sin(k*3.),.006)
               for k in [-.73,-.35,0.,.35,.73]],.00158,'583320',DARK,n=5)


def build():
    (out/'Apron.json').write_text(json.dumps(STAFF))
    for lod in [0,2]:
        w=Machine('Apron',lod)
        for i,(id,cut,fit) in enumerate(STAFF):
            w.name='Bib%d'%id
            w.parts=[]
            apron(w,cut,fit)
            w.contact(.032,.52)
            # Keep one library of editable patterns.
            w.lod=1 if lod else 0
            w.export()
            w.lod=lod
            if lod:
                coll=bpy.data.collections.new('Vendor %d'%id)
                bpy.context.scene.collection.children.link(coll)
                for ob,_,_ in w.parts:
                    bpy.context.collection.objects.unlink(ob)
                    coll.objects.link(ob)
                    ob.location=(i*.61,0.,0.)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(source/'Apron.blend'),compress=True)


if __name__=='__main__':
    build()
