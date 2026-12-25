"""Night apartment and workshop inserts. Blender 4.5 / Cycles, two depth planes."""
import sys
from math import pi, sin, cos, tau
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0,str(ROOT/'docs/overnight'))
from upstairs import (bpy, kit, w, scene, block, lathe, rail, lamp, pendant, area,
                      kitchen, bedroom, piano, studio, set_finish, GLOW, METAL,
                      TEAK, WOOD, WALNUT, STEEL, WHITE, GOLD, INK, curve, bead)
OUT = ROOT/'.build-tools/graphics/skyline/evening'
OUT.mkdir(parents=True,exist_ok=True)
w.WORK = OUT
WARM = (1.,.563,.291)
TV = (.253,.51,1.)
JADE = (.277,.821,.736)
TUBE = 'b0edff'
ENAMEL = '325152'
RUBBER = '181819'
SIGN = 'ef4c31'


def soften(group, index):
    # Preserve the interior design and all the original fixture positions.
    # The first three area lights are the daylight fill, broad skylight and
    # cove bounce. After dark, let individual fittings do most of the work.
    sources = [o.data for o in group.objects if o.type=='LIGHT' and o.data.type=='AREA']
    assert len(sources)>=3
    room_light = (29,19,11,21,46,17,18,41,11,31,37,27)[index]
    for source, energy, tint in zip(sources[:3],(8.,room_light,8.),(TV,WARM if index<8 else JADE,WARM)):
        source.energy=energy
        source.color=tint
    for o in group.objects:
        if o.type=='LIGHT' and o.data.type=='POINT':
            o.data.energy*=1.85
        if o.name.startswith('Cove strip'):
            o.hide_render=True


def home(index):
    if index<4:
        w.apartment(index)
    else:
        [kitchen,bedroom,piano,studio][index-4]()
    soften(kit.group,index)
    if index==0:
        # Small brass picture light next to the bookcase.
        w.plane=0
        for s in (-1,1):
            rail((.492+s*.317,2.53,-1.504),(.492+s*.317,2.53,-1.252),.009)
        block('Art light',.492,2.52,-1.25,.981,.05,.102,GOLD,METAL,.019)
        block('Lamp glass',.492,2.501,-1.24,.914,.029,.069,'ffdeb1',GLOW)
        area(.492,2.491,-1.176,13.,.914,.08,WARM,(.492,1.623,-1.425))
    if index in (1,3,5):
        area(-1.537,1.41,1.27,24.,1.05,.583,TV,(.31,1.08,-1.14))
    if index==2:
        # Receiver with illuminated tuning dial and two VU meters.
        w.plane=0
        block('Receiver',-.37,.993,-1.15,1.23,.203,.431,'2c2522',WOOD)
        block('Tuner',-.37,.983,-.927,1.19,.163,.018,STEEL,METAL)
        block('Dial glass',-.33,.993,-.914,.811,.067,.007,'5899ac',GLOW)
        for i in range(27):
            block('Frequency mark',-.69+i*.027,.985,-.906,.004,.029+.021*(i%4==0),.008,INK)
        for x in (-.846,.126):
            bead('Wheel',x,.971,-.898,(.054,.051,.032),WALNUT)
        area(-.18,1.57,.67,19.,.89,.53,(.75,.16,.28),(0,.94,-1.04))
    if index==7:
        area(-.95,2.68,1.113,23.,.55,.45,(1.,.927,.819),(-.749,1.4,.48))


def shed(index):
    label=('Neon repair','Parts department','Late shift','Bottling line')[index]
    w.open_set(label,49+index,('313d4f','936a46','424446','326459')[index])
    soften(kit.group,8+index)
    # Riveted columns, horizontal cable tray and conduit dropping to the workbench.
    for x in (-1.853,1.853):
        block('Channel',x,1.49,-1.465,.153,2.97,.123,INK,METAL)
        for y in range(12):
            bead('Rivet',x,.148+.229*y,-1.393,(.022,.022,.022),STEEL,METAL)
    for y in (2.705,2.763):
        rail((-2.,y,-1.244),(2.,y,-1.244),.025,STEEL)
    for x in (-1.68,1.62):rail((x,2.73,-1.241),(x,.15,-1.241),.028,STEEL)
    for i in (-1,1):
        w.cabinet(.849*i,1.671,.843)
    if index==0:
        # Bent glass outline of a sliced pizza at the sign shop.
        for offset,paint in [(.0,'ed551d'),(.067,'ed971d')]:
            curve('Crust',[(1.01*cos(.79+i*.078),1.594+.806*sin(.79+i*.078)-offset,-1.028)
                           for i in range(21)],.016,paint,GLOW)
        curve('Neon', [(-.712,2.12,-1.03),(0,1.135,-1.03),(.712,2.12,-1.03)],.018,'ffda41',GLOW)
        for x,y in ((-.284,1.989),(.246,1.94),(-.03,1.604)):
            curve('Neon',[(x+.094*cos(i*tau/28),y+.094*sin(i*tau/28),-1.028)
                          for i in range(29)],.018,SIGN,GLOW)
        for x in (-.43,.43):lamp(x,1.91,-1.149,38.,.38,(1.,.152,.034))
    if index==1:
        for j in range(4):
            y=1.023+.397*j
            block('Shelf',0,y,-1.23,3.11,.049,.541,TEAK,WOOD)
            for i in range(6):
                x=-1.244+.499*i
                h=(.227,.289,.196)[(i*2+j)%3]
                block('Carton',x,y+.033+h*.5,-1.227,.457,h,.432,
                      ('975627','b89058','a87248')[(i+j)%3])
                block('Shipping label',x-.064,y+h*.57,-1.006,.169,.109,.013,WHITE)
                block('Tape',x+.095,y+.042+h*.5,-1.227,.039,h+.014,.44,INK)
    if index==2:
        for x in (-1.034,-.345,.345,1.034):
            for i in range(8):
                block('Acoustic fin',x+(i-3.5)*.083,1.853,-1.313,.057,1.278,.22,ENAMEL)
        for x in (-.85,.85):
            w.display(x,.882,-1.05)
            area(x,1.284,-.929,23.,.58,.31,TV,(0,.433,.953))
        block('Mic live',0,2.198,-1.171,.867,.217,.062,SIGN,GLOW)
        lamp(.0,2.166,-1.016,12.,.196,(1.,.056,.016))
    if index==3:
        for s in (-1,1):
            x=s*.848
            lathe('Vessel',x,.87,-.861,[(0,.23),(.16,.491),(1.233,.491),
                  (1.411,.311),(1.553,.166),(1.584,.177)],STEEL,METAL)
            for y in (1.134,1.91):
                lathe('Band',x,y,-.861,[(0,.496),(.043,.498),(.047,.489)],GOLD,METAL)
            rail((x,2.26,-.86),(x,2.753,-.86),.069,STEEL)
        rail((-.85,2.747,-.86),(.85,2.747,-.86),.076,STEEL)
    w.plane=1
    w.desk(-.04,.884,.63,3.542)
    for i in (-1,1):
        pendant(i*1.072,2.203,.22,INK,1.29,TUBE if index>0 else 'ff9b59')
    if index==2:
        for i in range(3):
            x=(i-1)*1.12
            w.display(x,.929,.527,i)
            for j in range(7):
                block('Level',x-.339+j*.115,.965,.993,.047,.075,.036,GOLD,METAL)
    elif index==3:
        for i in range(17):
            lathe('Bottle',-1.63+.194*i,.928,.68,[(0,.077),(.244,.08),(.298,.026),
                  (.376,.027),(.391,.033)],('215436','de9034','7e3511')[i%3],2)
    else:
        for j in range(3):
            x=(-1.223,.07,1.137)[j]
            block('Toolbox',x,1.043,.579,.66,.224,.327,SIGN if j%2 else ENAMEL)
            for s in (-1,1):
                block('Clasp',x+s*.215,1.094,.751,.043,.095,.021,STEEL,METAL)


def main():
    for source in (kit.quilt,kit.cushion,kit.palm):source()
    for group in kit.groups.values():group.hide_render=group.hide_viewport=True
    for i in range(12):
        if i<8:home(i)
        else:shed(i-8)
        kit.group.hide_render=kit.group.hide_viewport=True
    set_finish()
    eye=bpy.data.cameras.new('Room elevation')
    eye.type='ORTHO'
    eye.ortho_scale=4.
    camera=bpy.data.objects.new(eye.name,eye)
    scene.collection.objects.link(camera)
    camera.location=(0.,-6.,1.5)
    camera.rotation_euler.x=pi*.5
    scene.camera=camera
    scene.world.color=(.012,.022,.063)
    scene.view_settings.exposure=.84
    scene.cycles.samples=40
    scene.cycles.adaptive_threshold=.019
    scene.cycles.max_bounces=6
    scene.cycles.diffuse_bounces=3
    scene.cycles.seed=477
    scene.cycles.use_adaptive_sampling=True
    w.sets[0].hide_render=w.sets[0].hide_viewport=False
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Evening.blend'),compress=True)
    w.sets[0].hide_render=w.sets[0].hide_viewport=True
    for i in [int(s) for s in sys.argv[1:]] or range(12):
        w.render(i)
    print('PASS rooms',flush=True)


if __name__=='__main__':
    main()
