"""Calibrate paired windscreen wipers against actual exported glass."""
from pathlib import Path
from math import sin,cos
import bpy
from mathutils.bvhtree import BVHTree
from mathutils import Vector
import numpy as np
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates
from metalwork import Machine, X,Y,Z, BARE,DARK,RUBBER

OUT=Path(__file__).resolve().parents[2]/'.build-tools/graphics/blades'
W,H=192,96
axes=[]
fits=[]
layers=[]
# Station spacing, sweep radius and peak rotation. Allow a little extra
# room at the outer pillar. The wide low 4x4 has three smaller assemblies.
radii=[.612,.562,.567,.715,.718,.681,.451,.589,.585,.57,.648,.604,.602,.567,.553]
pivots=[-.55,-.537,-.533,-.656,-.656,-.621,-.655,-.556,-.562,-.551,-.628,-.547,-.547,-.553,-.537]
for i in range(15):
    points=np.fromfile(OUT/('pane%02d.f32'%i),'<f4').reshape((-1,3,3))
    a,b,c=points.transpose((1,0,2))
    normals=np.cross(b-a,c-a)
    normals/=np.maximum(np.linalg.norm(normals,axis=1)[:,None],1e-9)
    front=(points.mean(1)[:,2]<-.19)&(abs(normals[:,0])<.64)&(abs(normals[:,2])>.19)
    pts=points[front].reshape((-1,3)).astype(np.float64)
    band=pts[abs(pts[:,0])<.164]
    foot=band[band[:,1].argmin(),1:]
    top=band[band[:,1].argmax(),1:]
    tangent=(top-foot)/np.linalg.norm(top-foot)
    normal=tangent[::-1]*np.array([1.,-1.])
    plane=np.column_stack([pts[:,0],(pts[:,1:]-foot)@tangent,(pts[:,1:]-foot)@normal])
    tree=BVHTree.FromPolygons(plane.tolist(),np.arange(len(pts)).reshape((-1,3)).tolist(),all_triangles=True)
    # Wiper space stores signed distance from a plane through the
    # centre of the laminated panel. Retain the frontmost intersection.
    def hit(x,s):
        point=tree.ray_cast(Vector((x,s,.258)),Vector((0,0,-1)),.519)[0]
        return point.z if point else np.nan
    lift=np.array([[hit((u+.5)*2./W-1.,(v+.5)/H-.086) for u in range(W)] for v in range(H)])
    holes=np.isnan(lift)
    nearest=distance_transform_edt(holes,return_indices=True,return_distances=False)
    lift=gaussian_filter(lift[tuple(nearest)],.761)
    dy,dx=np.gradient(lift,1/H,2/W)
    data=np.stack([lift,dx,dy,1.-holes],axis=-1).astype('<f2')
    layers.append(data)
    axes.append([*foot,*tangent])
    count=3 if i==6 else 2
    length=radii[i]
    pitch=.455 if count==3 else (.586 if i in (7,9,13) else .948*length)
    angle=1.629
    pivot=pivots[i]
    fits.append([pivot,pitch,length,angle])
    # Probe the contact strip, including the near and far rubber ends.
    offsets=[]
    misses=[]
    for arm in range(count):
        for sweep in np.linspace(.071,angle,41):
            for t in np.linspace(.109,.994,30):
                x=pivot+arm*pitch+cos(sweep)*length*t
                s=.003+sin(sweep)*length*t
                h=hit(x,s)
                if np.isnan(h):
                    misses.append((x,s))
                    continue
                uv=[[(s+.086)*H-.5],[(x+1.)*W/2.-.5]]
                sample=map_coordinates(lift,uv,order=1,prefilter=False)[0]
                offsets.append((sample-h)*1000.)
    assert not misses and max(abs(np.array(offsets)))<.5, (i,misses[:3])
    print('SCREEN',i,'span',round(np.linalg.norm(top-foot),3),'air',len(misses),
          'rubber mm',np.percentile(offsets,[0,1,99,100]).round(2),
          'first',np.round(misses[:1],3),flush=True)

np.stack(layers).tofile(OUT/'slope.rgba16')
np.array(axes,dtype='<f4').tofile(OUT/'tilt.bin')
np.array(fits,dtype='<f4').tofile(OUT/'fit.bin')

# One deforming blade, modelled along positive X at a nominal radius
# of 640 mm. Z runs across the strip and Y measures lift off the glass.
BLACK='181e25'
MATT='252a2f'
STEEL='777e82'
SEAL='0f1418'
def strip(w,name,first,last,profile,ink,role):
    path=np.linspace(first,last,23 if w.lod else 10)
    w.loft(name,[[(x,h,z) for z,h in profile] for x in path],ink,role)

def assembly(w):
    # Wedge lip on the glass, two side rails and the rubber refill.
    strip(w,'Contact edge',.068,.64,[
        (-.00088,.0013),(.00088,.0013),(.0028,.0057),(-.0028,.0057)],SEAL,RUBBER)
    strip(w,'Blade spine',.069,.639,[
        (-.0051,.0056),(.0054,.0056),(.0064,.0114),(.0038,.0139),
        (-.004,.0139),(-.0056,.0117)],MATT,DARK)
    strip(w,'Aerofoil',.073,.636,[
        (-.0062,.012),(.0039,.012),(-.0058,.0211),(-.0081,.0216)],BLACK,RUBBER)
    if w.lod:
        for side in (-1,1):
            z=side*.00548
            strip(w,'Spring strip',.074,.636,[
                (z,.007),(z+.00086,.007),(z+.00086,.0084),(z,.0084)],STEEL,BARE)
        for x in (.074,.634):
            w.plate('Blade end',(x,.012,-.0004),(.0124,.0168,.0181),MATT,DARK,.0027)
    # Tapered folded-steel return arm and an elbow lifting the strip.
    spine=[(0,.038,.0),(.089,.039,-.005),(.15,.034,-.009),(.274,.031,-.011),(.329,.031,-.009),(.363,.029,.0)]
    rows=[]
    for x,y,z in spine:
        dx=1.-x*1.37
        rows.append([(x,y+h*dx,z+u*dx) for h,u in [
            (-.009,-.009),(.005,-.009),(.008,-.007),(.008,.007),(.005,.009),(-.009,.009)]])
    w.loft('Tension arm',rows,MATT,DARK)
    w.plate('Hinge shoe',(.357,.022,0.),(.054,.02,.023),BLACK,DARK,.0039)
    w.flange('Pivot bushing',(0,.021,0),.031,.016,BLACK,RUBBER,Y,16)
    w.flange('Lift cover',(0,.04,0),.015,.018,MATT,DARK,Y,16)
    if w.lod:
        w.flange('Pivot nut',(0,.048,0),.007,.0086,'747472',BARE,Y,6)
        w.flange('Clevis pin',(.354,.024,0),.025,.0045,'8b8a83',BARE,Z,12)
        w.flange('Hinge pin',(.092,.038,-.005),.022,.004,'666768',BARE,Z,10)
        for side in (-1,1):
            w.plate('Buckle',(.354,.024,.0109*side),(.029,.014,.003),MATT,DARK,.0017)
        w.plate('Hook',(.384,.026,.0),(.014,.013,.014),BLACK,DARK,.002)
        for x in (.335,.377):
            w.plate('Clamp',(x,.015,0.),(.0034,.014,.019),'4a5054',DARK,.0012)

for level in (0,2):
    model=Machine('Wiper',level)
    assembly(model)
    model.exports(distance=.028,amount=.39)
print('PASS 15 windscreen profiles and two blade assemblies')
