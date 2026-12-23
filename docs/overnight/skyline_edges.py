"""Cast string courses, panel joints and mechanical floor screening.
One 2.048m module. The local Z direction faces out from the building.
"""
import numpy as np
import bpy
from scipy.ndimage import gaussian_filter, uniform_filter
from emboss import project_mesh
import skyline_trim as window
from skyline_trim import root,kit,shape,rail,screws,width,box
out=kit.out=root/'.build-tools/overnight/edges'
out.mkdir(exist_ok=True,parents=True)

light='ded4b8'
stone='baad99'
sand='b39d7e'
joint='605849'
seal='26242c'
zinc='929ca0'
cool='647583'
paint='48697e'
bronze='b0965c'
steel='485962'
nickel='afb8ae'
black='171a21'
dark='2a3238'
# relative tone, metalness, and fraction of neutral grey in the wash
finish={
    light:(1.13,.04,.26),stone:(1.,.04,.24),sand:(.89,.05,.13),joint:(.52,.06,.24),
    seal:(.18,.0,.68),zinc:(1.,.58,.46),cool:(.59,.51,.56),paint:(.69,.32,.07),
    bronze:(1.19,.61,.31),steel:(.54,.46,.57),nickel:(1.31,.63,.57),
    black:(.16,.0,.87),dark:(.34,.4,.67),window.black:(.16,.0,.87),
    window.steel:(.54,.46,.57),window.iron:(.35,.37,.51)}

def stone_band():
    rail(.0,.02,.54,.034,joint)
    rail(-.225,.065,.13,.13,light)
    shape(stone,[(-.192,.024),(-.19,.128),(-.164,.138),(-.135,.104),(-.126,.104),(-.123,.081),(-.121,.02)])
    rail(-.104,.05,.034,.052,sand)
    rail(-.078,.06,.026,.054,light)
    for k in range(4):
        x=(k-1.5)*.512
        box((x,.04,.012),(.503,.061,.139),sand if k==1 else stone,.005,segments=2)
        for j in range(-1,2):
            box((x+.171*j,.067,.007),(.088,.063,.118),light,.005,segments=3)
    shape(sand,[(.077,.031),(.077,.11),(.089,.115),(.107,.115),(.118,.094),(.118,.03)])
    rail(.132,.042,.031,.067,joint)
    rail(.153,.059,.019,.073,light)
    rail(.213,.05,.104,.091,stone)
    rail(.228,.093,.026,.023,sand)

def concrete():
    rail(.0,.016,.54,.024,joint)
    for k in [-1,1]:
        x=k*.512
        box((x,.038,.005),(1.012,.056,.492),stone,.01,segments=2)
        box((x,.067,-.182),(1.011,.022,.074),light,.005)
        box((x,.077,.041),(1.015,.064,.171),sand,.008,segments=2)
        box((x,.109,-.014),(1.009,.013,.013),light)
        for s in (-1,1):
            u=x+s*.463
            for z in (.093,-.003):
                kit.lathe([(.0,0,''),(.0,.017,joint),(.003,.017,sand),(.006,.014,joint),
                           (.006,.011,seal),(.004,0,joint)],12,(u,.108,z),'y')
    rail(-.104,.067,.027,.013,joint)
    rail(.154,.071,.035,.028,dark)
    rail(.182,.085,.018,.023,zinc)
    rail(.226,.078,.064,.029,paint)

def aluminum():
    rail(.0,.015,.54,.029,seal)
    for k in range(4):
        x=(k-1.5)*.512
        box((x,.046,.0),(.503,.058,.51),paint,.009,segments=2)
    rail(-.213,.081,.071,.037,zinc)
    rail(-.151,.074,.031,.016,dark)
    rail(-.096,.09,.061,.052,cool)
    rail(-.121,.116,.013,.009,nickel)
    rail(.056,.074,.113,.024,dark)
    for i in range(3):
        u=.003+.036*i
        shape(cool,[(u,.082),(u,.119),(u+.013,.119),(u+.031,.092),(u+.031,.082)])
    rail(.13,.101,.038,.058,zinc)
    rail(.169,.086,.042,.018,black)
    rail(.187,.094,.007,.016,nickel)
    screws(-.042,.077,.011,8,steel)

def antique():
    rail(.0,.018,.54,.036,dark)
    for s in (-1,1):
        rail(s*.192,.059,.122,.08,paint)
        rail(s*.152,.111,.048,.056,bronze)
        rail(s*.126,.111,.014,.025,steel)
    for i in range(8):
        x=(i-3.5)*.256
        box((x,.052,.0),(.244,.05,.25),paint,.01)
        box((x,.082,.0),(.203,.021,.199),steel,.008)
        box((x,.099,.0),(.151,.04,.144),cool,.014,segments=2)
        box((x,.112,.0),(.113,.027,.096),bronze,.01,segments=2)
        box((x,.124,.0),(.077,.017,.073),paint,.005)

def grille(which):
    rail(.0,.012,.54,.022,black)
    count=4 if which else 6
    for i in range(-1,count+1):
        centre=((i+.5)/count-.5)*.512
        section=[(-.43,.027),(-.35,.041),(.21,.111),(.34,.111),(.43,.098),(-.21,.027)]
        shape(cool if which else steel,[(centre+p*.512/count,h) for p,h in section])
        rail(centre+.243*.512/count,.111,.014,.011,zinc)
    for x in (-.996,-.512,.0,.512,.996):
        edge=abs(x)>.9
        box((x,.087,.0),(.054 if edge else .04,.079,.54),paint if edge else dark,.003)
        box((x,.129,.0),(.046 if edge else .026,.026,.54),zinc if edge else cool,.003)
    rail(.181,.122,.043,.024,steel)
    if which:screws(.177,.137,.011,8,zinc)

def bake(name,layer):
    raw=np.fromfile(out/(name+'.tri'),dtype='<f4').reshape(-1,3,9)
    keys=np.array([kit.rgb(k) for k in finish],'f')
    match=np.argmin(np.square(raw[:,0,6:9,None]-keys.T).sum(axis=1),axis=1)
    assert np.allclose(keys[match],raw[:,0,6:9])
    raw[:,:,6:9]=np.array(list(finish.values()))[match,None,:]
    h,c=project_mesh(raw,width,.512,(4096,1024))
    assert h.min()>.0
    dust=np.random.default_rng(62+layer).standard_normal(h.shape,dtype='f')
    grain=gaussian_filter(dust,1.51,mode='wrap')*5.31
    marks=gaussian_filter(grain,(14.,3.78),mode='wrap')*4.48
    roll=uniform_filter(h,27)
    wear=np.clip((h-roll)*67,0,1)
    oxid=np.clip((marks+.31*grain-.85)*.38,0,1)
    ao=np.ones_like(h)
    for size,strength in ((8,107.),(24,38.),(82,11.),(167,4.1)):
        low=uniform_filter(h,size,mode=('nearest','wrap'))
        ao*=np.clip(1.-np.maximum(0,low-h)*strength,.721,1.)
    stone=1.-np.minimum(c[:,:,1]*1.92,1.)
    film=1.-.27*oxid+.28*wear+grain*(.051+.095*stone)
    c[:,:,0]*=film*ao*.54
    h+=.00051*grain*stone-.0015*oxid
    pixels=np.concatenate([c,h[:,:,None]/.162],axis=-1)
    final=pixels.reshape(256,4,1024,4,4).mean(axis=(1,3))
    assert np.isfinite(final).all()
    np.uint8(np.clip(final*255+.5,0,255)).tofile(out/(str(layer)+'.rgba'))
    print('DATA',name,np.round(final.mean(axis=(0,1)),3),flush=True)

items=[('Dentils',stone_band),('Precast',concrete),('Fascia',aluminum),
       ('Bronze frieze',antique),('Aluminium screen',lambda:grille(0)),('Hooded vents',lambda:grille(1))]
for n,(label,fn) in enumerate(items):
    kit.begin()
    fn()
    part=kit.export(label,((n%2-.5)*2.318, .631-(n//2)*.642,0))
    part['layer']=n
    part['module_m']=width
    bake(label,n)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Parapets.blend'),compress=True)
print('PASS parapets')
