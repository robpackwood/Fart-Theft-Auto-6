"""Mill, apartment and office profiles for the outer island.
All profiles run along X. +Y in Blender is toward the glass. The opening
lies on the centreline of the extrusion. +Z faces out of the building.
"""
from pathlib import Path
import sys
import bpy
import numpy as np
from scipy.ndimage import uniform_filter, gaussian_filter
from emboss import project_mesh
root=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'docs/detail'))
import parts as kit
from parts import box,solid
out=kit.out=root/'.build-tools/overnight/profile'
out.mkdir(parents=True,exist_ok=True)
# sRGB swatches in the editable models. The delivered linear data contains
# relative brightness and a mask for stone / exposed metal vs dark paint.
width=2.048
mill='433d35'
black='141717'
rolled='777a79'
zinc='928b7f'
steel='4b555d'
iron='363b3e'
brass='aa8448'
caulk='252527'
yellow='c19c75'
sand='ae997a'
cement='9c9082'
limestone='d0bea1'
mortar='695b4d'
ivory='e3d9bf'
wood='5d3c2d'
bronze='846945'
dull='74787c'
trim='748a93'
dark='354754'
seal='171925'
alloy='a0b5b8'
# Relative albedo for the two finish families. The city supplies the hue.
finishes={
    mill:(.86,.07),black:(.49,.0),rolled:(1.18,.12),zinc:(1.2,.16),steel:(.93,.056),
    iron:(.79,.0),brass:(1.43,.26),caulk:(.6,.0),yellow:(.94,.92),sand:(.898,.95),
    cement:(.84,.86),limestone:(1.,1.),mortar:(.56,.79),ivory:(1.19,1.),
    wood:(.86,.09),bronze:(1.23,.21),dull:(.94,.237),trim:(1.02,.339),
    dark:(.89,.0),seal:(.56,.0),alloy:(1.31,.43)}
def rail(v,h,w,d,coat,r=.002):
    box((0,h,v),(width+.08,d,w),coat,r,segments=2)

def shape(coat,profile,r=.0015):
    n=len(profile)
    verts=[(u,h,v) for u in (-1.06,1.06) for v,h in profile]
    faces=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    solid(verts,faces,coat,r,2)

def screws(v,h,r,count,shade):
    for k in range(count):
        x=width*((k+.5)/count-.5)
        kit.lathe([(-.003,0,''),(-.003,r,black),(.002,r,steel),(.005,.86*r,shade),
                   (.006,.69*r,shade),(.006,0,shade)],10,(x,h,v),'y')
        box((x,h+.006,v),(r*1.13,.0012,r*.2),iron,.00029)

def stops(v,depth,color):
    for x in (-.83,-.287,.287,.83):
        box((x,depth,v),(.087,.012,.014),color,.003)

def section(which,part):
    # The glazing bead and shoulder run past the aperture. Steel factory
    # jambs have a shallow clip and weather bars at head and sill.
    if which==0:
        rail(-.009,.021,.132,.032,mill)
        rail(-.067,.031,.03,.027,caulk)
        rail(-.048,.045,.023,.026,rolled,.004)
        shape(iron,[(-.041,.029),(-.041,.054),(-.029,.062),(.018,.062),(.022,.049),(.03,.043),(.03,.029)])
        rail(.042,.032,.027,.023,zinc)
        screws(-.015,.062,.012,7,steel)
        if part==0:
            rail(.061,.018,.028,.036,iron)
            rail(.065,.035,.008,.014,rolled)
        elif part==1:
            rail(.106,.021,.122,.038,mill)
            for v in (.057,.155):
                rail(v,.05,.028,.057,iron,.004)
                rail(v,.079,.023,.008,steel)
            screws(.103,.04,.014,8,rolled)
            shape(zinc,[(.164,.0),(.164,.075),(.184,.075),(.19,.059),(.183,.0)])
        else:
            rail(.116,.044,.153,.087,cement,.007)
            shape(sand,[(.046,.026),(.046,.093),(.061,.117),(.139,.117),(.159,.102),(.159,.028)])
            rail(.18,.087,.025,.038,limestone)
            stops(.019,.064,black)
    elif which==1:
        rail(-.008,.02,.143,.039,wood)
        rail(-.069,.037,.018,.018,black,.004)
        rail(-.049,.045,.034,.022,bronze,.004)
        rail(-.012,.048,.048,.044,wood,.005)
        rail(.02,.061,.013,.012,bronze)
        rail(.024,.041,.033,.024,black)
        if part==0:
            rail(.084,.02,.1,.04,mortar)
            for k in range(4):
                x=(k-1.5)*.512
                box((x,.026,.086),(.5,.063,.091),cement if k==1 else sand,.008,segments=3)
                box((x,.059,.058),(.503,.036,.036),limestone,.006,segments=3)
        elif part==1:
            rail(.143,.023,.226,.046,cement)
            rail(.067,.058,.056,.053,limestone,.006)
            rail(.107,.046,.033,.023,mortar)
            for k in range(8):
                x=(k-3.5)*.256
                box((x,.051,.158),(.246,.038,.098),sand if k in (2,6) else limestone,.005,segments=2)
                box((x,.074,.158),(.121,.022,.059),yellow,.007,segments=2)
            rail(.213,.071,.046,.076,sand,.005)
            shape(ivory,[(.212,.04),(.212,.11),(.235,.134),(.259,.134),(.276,.118),(.276,.0)])
        else:
            rail(.113,.039,.161,.079,cement)
            shape(limestone,[(.03,.033),(.03,.091),(.058,.155),(.092,.155),(.111,.123),(.122,.123),
                              (.142,.105),(.153,.083),(.155,.04)])
            rail(.092,.139,.017,.039,ivory,.005)
            rail(.167,.083,.032,.026,sand,.005)
            stops(.012,.07,iron)
    else:
        rail(.0,.026,.106,.044,dark)
        rail(-.057,.032,.021,.024,seal)
        rail(-.042,.041,.015,.027,alloy)
        shape(dull,[(-.029,.045),(-.029,.107),(-.022,.113),(.027,.113),(.033,.109),(.033,.033)])
        rail(-.026,.113,.012,.011,alloy)
        rail(.001,.113,.039,.01,dark)
        rail(.029,.111,.012,.011,alloy)
        rail(.052,.032,.024,.047,seal)
        if part==0:
            rail(.097,.04,.088,.064,trim,.004)
            rail(.073,.074,.014,.014,alloy)
            screws(.109,.072,.008,5,steel)
        elif part==1:
            rail(.134,.026,.157,.051,dark)
            for k in range(5):
                v=.071+.03*k
                shape(trim,[(v-.011,.037),(v-.011,.091),(v+.001,.091),(v+.013,.046),(v+.013,.037)])
            rail(.208,.06,.025,.073,dull,.003)
            rail(.201,.098,.011,.009,alloy)
        else:
            shape(trim,[(.031,.017),(.031,.094),(.09,.126),(.117,.126),(.117,.01)])
            rail(.106,.126,.018,.009,alloy)
            rail(.141,.017,.051,.034,dark,.003)
            stops(.073,.119,seal)

def divisions():
    # Three 66 mm profiles share one strip. The game uses the same bead
    # on both horizontal and vertical glazing bars, at the original width.
    for i,surface in enumerate((iron,wood,dark)):
        v=-.064+i*.16
        rail(v,.007,.066,.014,black)
        rail(v,.011,.059,.016,surface,.003)
        if i==0:
            rail(v,.024,.041,.026,mill,.004)
            rail(v,.038,.03,.006,steel)
            screws(v,.041,.006,6,zinc)
        elif i==1:
            shape(wood,[(v-.027,.012),(v-.024,.026),(v-.013,.045),(v+.013,.045),
                        (v+.024,.026),(v+.027,.012)])
            rail(v,.043,.026,.008,wood)
            rail(v-.009,.048,.005,.004,bronze,.001)
        else:
            rail(v,.027,.053,.023,dull,.002)
            rail(v,.039,.049,.01,dark,.002)
            rail(v+.021,.043,.005,.004,trim,.001)
            rail(v-.021,.043,.005,.004,trim,.001)

def bake(name,layer):
    # 0.5x0.5 mm samples, four samples per axis at the final 2mm pitch.
    raw=np.fromfile(out/(name+'.tri'),dtype='<f4').reshape(-1,3,9)
    raw[:,:,2]-=.096
    # Interpolate linear response coefficients, independent of the preview hue.
    keys=np.array([kit.rgb(k) for k in finishes],'f')
    match=np.argmin(np.square(raw[:,0,6:9,None]-keys.T).sum(axis=1),axis=1)
    assert np.allclose(raw[:,0,6:9],keys[match])
    raw[:,:,[6,7]]=np.array(list(finishes.values()))[match,None,:]
    h,c=project_mesh(raw,width,.512,(4096,1024))
    # Cavity shading around clips, seams and the roll on the cap.
    valid=(h>.0).astype('f')
    h=np.maximum(h,.0)
    mask=c[:,:,1]
    ao=np.ones_like(h)
    for radius,strength in ((9,82.),(32,24.),(92,8.5),(240,3.9)):
        neighbour=uniform_filter(h,radius,mode=('nearest','wrap'))
        ao*=np.clip(1.-np.maximum(0,neighbour-h)*strength,.67,1.)
    wear=np.clip((h-uniform_filter(h,18))*85.,0,1)
    dust=np.random.default_rng(221+layer).standard_normal(h.shape,dtype='f')
    grain=gaussian_filter(dust,2.,mode='wrap')*6.77
    weather=gaussian_filter(grain,(19.,4.),mode='wrap')*4.
    dull=np.clip((weather+grain*.35-.77)*.359,.0,1.)
    paint=c[:,:,0]*(1.+.18*wear-.21*dull+grain*(.022+.092*mask))*ao
    h=h+valid*(.0003*grain*mask-.001*dull)
    # Premultiplied linear masks keep the mips clean at thin edges.
    pixels=np.stack([h/.18,paint*.5,mask,valid],axis=-1)
    final=pixels.reshape(256,4,1024,4,4).mean(axis=(1,3))
    assert np.isfinite(final).all() and .083<valid.mean()<.9
    assert final[0,:,3].max()==0 and final[-1,:,3].max()==0
    assert np.max(np.abs(final[:,0,0]-final[:,-1,0]))<.016
    np.uint8(np.clip(final*255+.5,0,255)).tofile(out/(str(layer)+'.rgba'))
    print('DATA',name,round(float(valid.mean()),3),round(float(h.max())*1000,1),'mm',flush=True)

def main():
    for k,family in enumerate(['Mill','Apartment','Curtain wall']):
        for i,piece in enumerate(['jamb','head','sill']):
            name=family+' '+piece
            kit.begin()
            section(k,i)
            obj=kit.export(name,((k-1)*2.26,1.28-i*.5,0))
            obj['layer']=k*3+i
            obj['pitch_m']=width
            bake(name,k*3+i)
    kit.begin()
    divisions()
    obj=kit.export('Glazing bars',(0,-.35,0))
    obj['layer']=9
    obj['pitch_m']=width
    bake('Glazing bars',9)
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Window Profiles.blend'),compress=True)
    print('PASS profile')

if __name__=='__main__':main()
