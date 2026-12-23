"""Blender street shop building parts. Shared by the downtown retail shells."""
from foundry import kit, begin, export, turn, bpy, root
from parts import box, solid
from math import sin, cos, pi, tau
out=kit.out=root/'.build-tools'/'overnight'/'shopfront'
out.mkdir(exist_ok=True,parents=True)

# These named paint and metal finishes become tint channels in Godot. The
# Blender palette shows the navy and aged gold of the tailoring shop.
paint,accent,liner='243d4c','b89158','28434d'
enamel,iron,chrome,bronze='192d39','28282c','a7a49a','786044'
marble,plinth,black='e4d7ba','6a655e','101a20'
canvas,stripe,stitch='284352','dfd7bd','bbac8b'
light,led='ffdf9e','dfbb74'
oak='6c4d35'
shelf='82776b'
origin=4.5

def post(x,y,z,depth,span,finish):
    box((x,y,z),(span[0],span[1],depth),finish)

def fascia(x,y,z,w,h,d,tint):
    box((x,y,z),(w,h,d),tint,min(.011,d*.2))

def rail(x,y,z,width,height,d,tint):
    box((x,y,z),(width,height,d),tint)

def reveal(x,y,z,w,h,thick,d,tint):
    # Framed profile without duplicated caps or overlapping mitres.
    vs=[]
    for dz,inset in [(0.,0.),(d*.83,.003),(d,.009),(d,thick*.72),(.66*d,thick),(.0,thick)]:
        for sx,sy in ((-1,-1),(1,-1),(1,1),(-1,1)):
            vs.append((x+sx*(w*.5-inset),y+sy*(h*.5-inset),z+dz))
    faces=[]
    for i in range(0,len(vs),4):
        j=(i+4)%len(vs)
        for k in range(4):
            faces.append((i+k,i+(k+1)%4,j+(k+1)%4,j+k))
    solid(vs,faces,tint)

def bay():
    begin()
    for side in (-1,1):
        x=side*2.61
        rail(x,.328,4.506,3.52,.409,.241,paint)
        rail(x,.188,4.609,3.491,.129,.132,plinth)
        rail(x,.492,4.609,3.51,.046,.123,iron)
        rail(x,.536,4.613,3.529,.061,.166,accent)
        for k in (.915,4.24):
            rail(side*k,1.163,4.553,.192,2.09,.212,paint)
            rail(side*k,.303,4.608,.213,.332,.139,liner)
            rail(side*k,1.272,4.662,.052,1.964,.024,accent)
    rail(0,2.194,4.61,8.974,.154,.53,paint)
    export('shop',(0,origin,0))

def panel():
    begin()
    for side in (-1,1):
        x=side*2.61
        for i in range(3):
            centre=x+(i-1)*1.047
            rail(centre,.375,4.629,.993,.174,.014,liner)
            reveal(centre,.375,4.627,1.008,.194,.026,.016,paint)
            rail(centre,.287,4.645,.969,.007,.007,bronze)
        for k in (.915,4.24):
            a=side*k
            reveal(a,1.301,4.652,.15,1.574,.022,.019,paint)
            for y in (.221,.458,.492,1.796,2.036):
                rail(a,y,4.614,.226,.029,.161,bronze if y in [.458,2.036] else paint)
        # Steel glazing channels and the projecting end caps of the stone sill.
        for y,d in ((.585,.098),(1.888,.062),(2.034,.064)):
            rail(x,y,4.565,3.232,.036,d,iron)
            rail(x,y+.014,4.616,3.193,.008,.008,chrome)
        for d in (-1,1):
            rail(x+d*1.594,1.29,4.554,.027,1.495,.06,black)
        rail(x,.51,4.702,3.47,.011,.014,chrome)
    export('moulding',(0,origin,0))

def mullions(n):
    begin()
    for sign in (-1,1):
        for k in range(1,n):
            x=sign*(1.+3.2*k/n)
            rail(x,1.338,4.567,.055,1.576,.057,paint)
            rail(x,1.338,4.597,.016,1.572,.012,bronze)
    export('crossbars%d'%n,(0 if n==4 else -9.9,origin,0))

def columns(full):
    begin()
    for sign in (-1,1):
        for k in (1.24,3.95):
            x=sign*k
            if full:
                turn([(.134,0,''),(.134,.197,iron),(.179,.197,plinth),(.187,.186,marble),
                      (.273,.177,marble),(.282,.183,marble),(.297,.181,accent),
                      (.307,.16,bronze),(.347,.15,marble),(.361,.153,accent),
                      (.376,.149,marble),(1.973,.121,marble),(1.988,.132,bronze),
                      (2.004,.132,accent),(2.033,.157,marble),(2.051,.18,marble),
                      (2.067,.18,accent),(2.075,.169,bronze),(2.112,.192,marble),
                      (2.155,.192,marble),(2.155,0,iron)],16,(x,4.94))
                box((x,2.164,4.94),(.386,.059,.376),accent,.008)
            else:
                turn([(.14,.178,''),(.29,.169,plinth),(.336,.144,accent),(2.,.126,marble),
                      (2.083,.186,accent),(2.17,.197,marble)],8,(x,4.94))
    export('colonnade' if full else 'colonnade_mid',(0,origin if full else origin-16,0))

def canopy():
    begin()
    rail(0,2.171,4.933,8.748,.164,1.176,paint)
    rail(0,2.133,5.503,8.789,.076,.104,iron)
    rail(0,2.235,5.544,8.821,.043,.061,accent)
    rail(0,2.157,5.555,8.697,.016,.019,led)
    export('canopy',(-9.9,origin,0))
    begin()
    for n in range(12):
        x=(n-5.5)*.711
        rail(x,2.085,5.046,.7,.019,.862,plinth)
        rail(x,2.206,5.526,.004,.086,.009,iron)
        if n%3!=0:
            turn([(2.102,0,''),(2.102,.067,black),(2.072,.067,iron),
                  (2.068,.063,chrome),(2.068,.053,chrome),(2.072,.051,iron),(2.072,0,light)],10,(x,5.118))
    for sign in (-1,1):
        for f in range(4):
            z=4.72+.223*f
            rail(sign*4.297,2.081,z,.146,.034,.173,iron)
    export('canopy_lamps',(-9.9,origin,0))

def awning(full):
    begin()
    # A tensioned cloth roll over rails. Each scallop continues the colour
    # above its seam and curls around a shallow sewn hem.
    count=19
    width=.411
    for j in range(count):
        center=(j-9)*width
        pigment=canvas if j%2==0 else stripe
        verts=[]
        sections=8 if full else 2
        for i in range(sections+1):
            t=i/sections
            x=center+width*(t-.5)
            hem=2.159-.076*sin(t*pi)
            tuck=.010*sin(t*pi)
            sag=.0086*sin(t*pi)
            lip=5.617+tuck
            if full:
                path=[(2.464,4.626),(2.401-sag,4.903),(2.311-sag,5.417),(2.287,5.575),
                      (2.263,lip),(2.226,lip+.009),(hem+.041,lip-.008),
                      (hem+.008,lip+.007),(hem,lip+.004),(hem+.004,lip-.006),
                      (hem+.028,lip-.012),(2.225,lip-.006),(2.251,lip-.016),
                      (2.268,5.565),(2.291-sag,5.417),(2.383-sag,4.903),(2.446,4.626)]
            else:
                path=[(2.463,4.626),(2.276,lip),(hem,lip),(hem,lip-.012),(2.255,lip-.012),(2.446,4.626)]
            verts.extend((x,y,z) for y,z in path)
        m=len(path)
        faces=[]
        for i in range(sections):
            for k in range(m):
                idx=m*i+k
                right=m*i+(k+1)%m
                faces.append((idx,idx+m,right+m,right))
        faces.extend((tuple(range(m)),tuple(range(m*sections,m*(sections+1)))))
        solid(verts,faces,pigment)
    rail(0,2.24,5.541,7.88,.042,.054,iron)
    for x in (-3.86,-1.906,1.906,3.86):
        rail(x,2.255,5.078,.042,.044,.947,iron)
        rail(x,2.217,4.793,.066,.15,.077,bronze)
    export('cloth' if full else 'cloth_mid',(0.,origin if full else origin-20,0))

def signboard(w,label):
    begin()
    rail(0,2.64,4.755,w,.78,.546,paint)
    reveal(0,2.64,5.022,w+.026,.797,.033,.027,accent)
    rail(0,2.99,5.037,w-.093,.009,.008,bronze)
    rail(0,2.29,5.037,w-.093,.009,.008,bronze)
    export(label,(-9.9 if w>5 else .0,origin,0))

if __name__=='__main__':
    bay()
    panel()
    for n in (2,4):mullions(n)
    for full in (False,True):
        columns(full)
        awning(full)
    canopy()
    signboard(5.53,'marquee')
    signboard(4.7,'signboard')
    bpy.context.scene.unit_settings.system='METRIC'
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Storefront.blend'),compress=True)
