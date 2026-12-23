"""Six-metre tower interiors. Render with Blender 4.5 and Cycles in metres.

Every composition has two depth planes. Camera visibility changes between
passes, but shadow rays and reflections still see the whole room.
"""
import sys
from math import pi, cos, sin
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'docs/overnight'))
from displays import (w, bpy, kit, scene, block, cord, lathe, area, lamp, rail,
                      pendant, set_finish, rnd, WHITE, TILE, LIGHT, TEAK, GOLD,
                      STEEL, INK, METAL, WOOD, WALNUT, GLOW, CLOTH, CUT)
from upstairs import seat, houseplant, cup

HERE = ROOT / '.build-tools/graphics/skyline'
HERE.mkdir(parents=True, exist_ok=True)
w.WORK = HERE
COOL = (.662, .844, 1.)
WARM = (1., .619, .338)


def shell(name, plaster, tone, pools):
    """A service wall and separate pools of overhead light, leaving dark pockets."""
    key = 6173 + len(w.sets)
    rnd.seed(key)
    w.randomizer = Random(key)
    w.plane = 0
    kit.start(name)
    w.sets.append(kit.group)
    block('Plaster', 0, 1.5, -1.6, 6.4, 3.38, .13, plaster, CUT)
    block('Floor', 0, -.07, .05, 6.31, .14, 3.4, WALNUT, WOOD)
    block('Ceiling', 0, 3.07, .05, 6.31, .14, 3.4, WHITE, CUT)
    for x in (-3.11, 3.11):
        block('Partition', x, 1.5, 0, .18, 3.06, 3.35, plaster)
    block('Kick plate', 0, .07, -1.51, 6.14, .137, .053, INK)
    block('Air return', 0, 2.91, -1.46, 6.14, .17, .181, INK)
    for i in range(3):
        block('Grille', 0, 2.867+i*.041, -1.36, 6.14, .017, .016, STEEL, METAL)
    for x, width in pools:
        block('Suspended lighting', x, 2.79, -.66, width+.083, .083, .37, STEEL, METAL)
        block('Diffuser', x, 2.738, -.66, width, .029, .335, WHITE, GLOW)
        for side in [-1., 1.]:
            rail((x+side*width*.414, 2.81, -.66), (x+side*width*.414, 3., -.66), .006)
        area(x, 2.685, -.69, width*84., width, .37, tone, (x, 1.22, -1.49))
    # Cool fill from the street and a bounce off the floor.
    area(.31, 2.51, 2.961, 43., 5.7, 1.53, (.36, .574, 1.), (0., 1.2, -.6))
    area(-.41, 2.88, .03, 84., 4.71, 1.23, tone, (.14, .1, -.31))


def pilaster(x, z, width=.24):
    block('Box section', x, 1.5, z, width, 3.1, .353, INK, METAL, .025)
    block('Cover plate', x, 1.5, z+.181, width*.733, 3.12, .019, '444f59', METAL)


def swivel(x, z, dye=INK):
    lathe('Gas lift', x, .04, z, [(0, .044), (.18, .044), (.21, .026), (.39, .026)], STEEL, METAL)
    for i in range(5):
        a = (x+.29*sin(i*pi*.4), .067, z+.29*cos(i*pi*.4))
        cord('Spoke', (x, .137, z), a, .023, STEEL, METAL)
        lathe('Caster', a[0], 0., a[2], [(0., .024), (.031, .04), (.066, .027)], INK)
    block('Seat', x, .456, z, .543, .112, .479, dye, CLOTH, .051)
    block('Lumbar pad', x, .869, z+.24, .513, .59, .132, dye, CLOTH, .063, -.132)
    for side in (-.243, .243):
        block('Arm', x+side, .672, z, .047, .042, .346, INK)
        rail((x+side, .47, z), (x+side, .658, z), .018, STEEL)
    block('Back strap', x, .682, z+.318, .076, .462, .066, STEEL, METAL, .023, -.132)


def plan(x, y, z, width=1.7):
    block('Presentation rail', x, y, z, width+.06, .99, .057, INK)
    block('Onyx panel', x, y, z+.039, width, .93, .022, '112743')
    for j in range(6):
        block('Reference', x, y-.334+j*.13, z+.054, width*.864, .004, .004, '368aa8', GLOW)
    for j in range(16):
        h = .35+.09*sin(j*.71)+.24*cos(j*.332+1.)
        u = x+(j-7.5)*width*.053
        block('Volume', u, y-.381+h/2, z+.059, width*.041, h, .009,
              '6cd6ec' if j % 3 else 'de9359', GLOW)
    lamp(x, y, z+.26, 6., .38, (.18, .57, .98))


def exchange():
    shell('Late trading', '859fa9', COOL, [(-2.04, 1.39), (1.33, 2.52)])
    plan(-1.51, 1.879, -1.442, 2.451)
    plan(1.51, 1.879, -1.442, 2.451)
    w.desk(0, .75, -.83, 5.624)
    for i in range(6):
        w.display(-2.29+i*.918, .792, -.922, i)
    w.plane = 1
    for x in (-1.92, 1.073):
        w.desk(x, .757, .526, 2.096)
        for k in (-1., 1.):
            w.display(x+k*.37, .796, .444)
        cup(x+.891, .799, .581)
        swivel(x-.17, 1.259)
    pilaster(-.466, 1.161, .224)
    houseplant(2.602, 0., .845, 1.634)


def library():
    shell('Law library', 'ccd1bd', WARM, [(-1.11, 2.14), (1.361, 1.423)])
    for x in (-2.457, 2.457):
        w.library(x, .967)
    for x in (-1.597, 1.597):
        block('Panelling', x, 1.398, -1.446, .653, 2.787, .156, WALNUT, WOOD)
        for j in range(12):
            block('Moulding', x+(j-5.5)*.055, 1.39, -1.369, .025, 2.774, .054, TEAK, WOOD)
    w.picture(0., 1.706, 1.818, 1.135, 'b7773d')
    w.cabinet(0, 2.37, .833)
    houseplant(.927, .885, -1.11, .633)
    w.plane = 1
    w.desk(.024, .794, .244, 4.42)
    for i in range(5):
        seat(-1.857+i*.91, .901, '52291e')
        if i % 2 == 0:
            pendant(-1.857+i*.91, 1.889, .329, INK, 1.243)
            cup(-1.649+i*.91, .834, .471, WHITE)
    w.standing_lamp(2.66, .01, .19)
    houseplant(-2.653, 0., .83, 2.134)

def studio():
    shell('Model shop', 'e7dccc', COOL, [(-1.6, 2.256), (.741, .948)])
    w.picture(-1.467, 1.74, 2.344, 1.29, '77acc6')
    w.cabinet(-1.481, 2.481, .817)
    for i in range(2):
        w.picture(.667+1.231*i, 2.051, 1.148, .78, 'b8815b')
        w.desk(.667+1.231*i, .83, -.862, 1.216)
        w.display(.667+1.231*i, .873, -1.012)
    houseplant(2.682, 0., -.312, 2.018)
    w.plane = 1
    w.desk(-.562, .817, .636, 4.264)
    # Physical paper model of a waterfront district.
    block('Plot', -.5, .898, .632, 3.22, .076, .664, '5b7c88')
    for i in range(14):
        for j in range(3):
            if rnd.random() < .24:
                continue
            h = rnd.uniform(.108, .526) * (1.71 if i in (2, 4, 10) else .646)
            block('Balsa model', -1.953+i*.222, .94+h*.5, .419+.211*j,
                  .161, h, .154, WHITE, CUT, .002)
    for x in (-1.747, 1.265):
        pendant(x, 1.962, .818, '305259', 1.22)
    pilaster(1.903, 1.247, .27)
    swivel(2.316, .936, '823f37')


def concourse():
    shell('Hotel elevator lobby', 'a16339', WARM, [(-2.221, .651), (.012, 1.636), (2.22, .651)])
    for x in (-1.71, 1.71):
        block('Lift recess', x, 1.17, -1.47, 1.726, 2.34, .221, WALNUT, WOOD)
        for s in (-1., 1.):
            block('Brushed door', x+.356*s, 1.109, -1.31, .705, 2.218, .127, STEEL, METAL)
            block('Jamb', x+.795*s, 1.14, -1.227, .127, 2.28, .118, GOLD, METAL)
        block('Direction panel', x, 2.516, -1.428, .27, .106, .123, INK)
        block('Level', x, 2.516, -1.349, .132, .051, .036, 'fd7332', GLOW)
    w.cabinet(0., 1.44, .873)
    w.picture(0., 1.712, 1.183, 1.26, 'cf692c')
    houseplant(.468, .93, -1.207, .747, WHITE)
    w.plane = 1
    for x in (-2.611, 2.611):
        pilaster(x, .527, .454)
        block('Sconce', x, 1.742, .754, .089, .873, .094, LIGHT, GLOW)
        lamp(x, 1.931, .834, 8., .18, WARM)
    for x in (-1.683, 1.683):
        houseplant(x, 0., .308, 2.493, '222934')
    for x in (-.57, .57):
        seat(x, 1.06, '314c43')
    for i in range(5):
        pendant((i-2)*.48, 2.072+abs(i-2)*.107, .748, GOLD, .728)


def broadcast():
    shell('Broadcast control', '334359', (.322, .651, 1.), [(-2.42, .711), (2.264, 1.032)])
    for i in range(5):
        for j in range(3):
            x, y = (i-2)*1.037, 1.013+.528*j
            block('Rack', x, y, -1.402, 1.024, .522, .235, INK)
            block('Video feed', x, y, -1.277, .966, .478, .023,
                  rnd.choice(['4d7a99', '7f446c', '212532', '416889', '888c7b']), GLOW)
            for k in range(7):
                width = rnd.uniform(.217, .679)
                block('Caption', x-.41+width*.5, y-.172+.048*k, -1.262, width, .014, .011,
                      '79e8ed' if k % 2 else 'efcd92', GLOW)
    w.plane = 1
    w.desk(0, .726, .193, 5.814)
    for i in range(8):
        w.display(-2.471+i*.708, .768, .043, i)
    for i in range(4):
        swivel(-2.283+1.381*i, 1.023)
    for x in (-2.763, 2.763):
        block('Monitor speaker', x, 2.042, .03, .423, .675, .456, INK)
        rail((x, 2.35, 0.), (x, 3., 0.), .043, INK)
        lamp(x, 1.078, .82, 8., .328, (.116, .732, 1.))


def loft():
    shell('Daybreak lounge', 'c29475', WARM, [(-1.79, 1.783), (2.01, 1.362)])
    for i in range(3):
        w.picture(-1.43+i*1.452, 1.897, 1.341, 1.43, ('944530', '3b7283', 'c69b5a')[i])
    for i in range(4):
        x = (i-1.5)*.914
        block('Sofa seat', x, .264, -.787, .909, .48, 1.048, 'eacf99', CLOTH, .096)
        block('Sofa back', x, .744, -1.053, .904, .517, .391, 'dac9a1', CLOTH, .106, .218)
        if i % 3 == 0:
            block('Scatter cushion', x, .68, -.679, .452, .42, .229, '397775', CLOTH, .092, .296)
    for x in (-2.237, 2.237):
        w.standing_lamp(x, 0., -.912)
    w.plane = 1
    for x in (-1.924, 1.924):
        seat(x, .986, '6e3d29')
        houseplant(x*1.38, 0., .531, 1.87)
    lathe('Pedestal', 0., 0., .677, [(0, .334), (.053, .349), (.14, .062), (.455, .077)], GOLD, METAL)
    lathe('Coffee table', 0., .452, .677, [(0, .716), (.057, .739)], WALNUT, WOOD)
    houseplant(.287, .51, .631, .744, WHITE)
    for i in range(3):
        pendant(.353*(i-1), 2.24-i*.184, .157, '6e685b', .887)

def canteen():
    shell('Night shift canteen', 'daebde', COOL, [(-.492, 4.589)])
    for x in (-1.532, 1.532):
        w.cabinet(x, 2.93, .932)
        for i in range(4):
            u = x+(i-1.5)*.732
            block('Cupboard', u, 2.141, -1.292, .728, .862, .442, '355765', WOOD)
            block('Pull', u, 1.809, -1.051, .171, .019, .048, GOLD, METAL)
        block('Work light', x, 1.689, -1.146, 2.906, .038, .052, LIGHT, GLOW)
        area(x, 1.65, -1.118, 18., 2.72, .107, WARM, (x, 1.061, -1.51))
    for x in (-1.561, 1.627):
        houseplant(x, .986, -1.173, .779, WHITE)
    block('Espresso machine', .253, 1.19, -1.222, .531, .399, .449, INK, METAL, .032)
    for i in range(7):
        cup(-1.197+.139*i, .99, -1.07)
    w.plane = 1
    for x in (-1.43, 1.43):
        w.desk(x, .79, .276, 2.153)
        pendant(x, 1.894, .214, 'cd5735', 1.283)
        for side in (-1, 1):
            seat(x+.43*side, 1.007, '763726')
            cup(x+.413*side, .831, .396)
    pilaster(.084, 1.226)


def strategy():
    shell('Strategy suite', 'acc0c1', (.915, .906, .81), [(-1.367, 1.846), (1.367, 1.846)])
    for i in range(16):
        x = (i-7.5)*.368
        block('Acoustic lining', x, 1.484, -1.472, .358, 2.716, .076, '596f79', CLOTH)
    plan(0., 1.741, -1.351, 2.06)
    for i in [-1, 1]:
        w.cabinet(i*1.712, 2.286, .69)
        houseplant(i*2.594, .742, -1.13, .89)
    w.plane = 1
    w.desk(.271, .78, .132, 4.396)
    for i in range(4):
        x = (i-1.5)*1.135
        swivel(x+.34, 1.019, '33474d')
        cup(x+.459, .824, .273)
        block('Tablet', x, .841, .382, .427, .019, .237, INK)
        block('Lid', x, .966, .269, .427, .27, .023, STEEL, METAL, .009, .252)
    houseplant(-2.538, 0., .529, 2.341)
    for x in (-.814, 1.237):
        block('Pendant', x, 2.104, .249, 1.948, .066, .091, INK)
        block('Luminous blade', x, 2.066, .249, 1.906, .023, .084, WHITE, GLOW)
        rail((x, 2.126, .249), (x, 3., .249), .008, INK)


def build():
    for make in (exchange, library, studio, concourse, broadcast, loft, canteen, strategy):
        make()
        kit.group.hide_render = kit.group.hide_viewport = True
    set_finish()
    camera = bpy.data.cameras.new('Panorama')
    camera.type = 'ORTHO'
    camera.ortho_scale = 6.
    lens = bpy.data.objects.new(camera.name, camera)
    scene.collection.objects.link(lens)
    lens.location = (0., -6., 1.5)
    lens.rotation_euler.x = pi*.5
    scene.camera = lens
    scene.render.resolution_x = 768
    scene.render.resolution_y = 384
    scene.cycles.samples = 32
    scene.view_settings.exposure = .55
    w.sets[0].hide_render = w.sets[0].hide_viewport = False
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / 'docs/graphics/sources/night_floors.blend'), compress=True)
    w.sets[0].hide_render = w.sets[0].hide_viewport = True
    for i in [int(value) for value in sys.argv[1:]] or range(len(w.sets)):
        w.render(i)


if __name__ == '__main__':
    build()
