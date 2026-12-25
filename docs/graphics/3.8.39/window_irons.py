"""Blender 4.5. Graded stone and ironwork for the old centre, Y up in game."""
from pathlib import Path
import sys
from math import cos, sin

root = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(root/'docs/detail'))
import parts as kit
import blocks
from parts import bpy, box, solid

kit.out = root/'.build-tools/graphics/windows'
kit.out.mkdir(parents=True, exist_ok=True)
iron, bronze = '262a33', '91724e'


def faces():
    # parts.export recalculates volume normals. Give the single-sided
    # pressings an explicit front direction in Blender coordinates.
    return {f: kit.Vector((0,-1,0)) for f in kit.mesh.faces if all(e.is_boundary for e in f.edges)}


def panel(x, y, z, width, height, paint, angle=0.):
    u, v = width*.5, height*.5
    points = [(x+a*cos(angle)-b*sin(angle), y+a*sin(angle)+b*cos(angle), z)
              for a,b in [(-u,-v),(u,-v),(u,v),(-u,v)]]
    solid(points, [(0,1,2,3)], paint)


def guards(step):
    kit.begin()
    # Keep the projection of the brackets and the bronze rail even
    # when the entire guard is a dozen pixels high.
    for y in (-.528, -.412, -.043, .042):
        if step == 1:
            box((0,y,.315), (1.853,.026,.032), iron)
        elif step == 2 or y in (-.528,.042):
            panel(0,y,.331,1.853,.031 if step==2 else .053,iron)
    if step < 3:
        box((0,.063,.315),(1.865,.019,.046),bronze)
    else:
        panel(0,.073,.338,1.865,.03,bronze)
    for i in range(-7,8):
        x = i*.126
        if step == 1:
            box((x,-.247,.315),(.016,.575,.014),iron)
            panel(x,-.074,.328,.024,.026,bronze)
            if i%2==0:
                for j in (-1,1):
                    for k in (-1,1):
                        panel(x+j*.048,-.23+k*.074,.324,.012,.178,iron,j*k*.565)
                panel(x,-.23,.333,.039,.039,'b1946e',.785)
        elif (step==2 or i%2==0) and abs(i)<7:
            panel(x,-.247,.322,.021 if step==2 else .046,.575,iron)
    for s in (-1,1):
        if step < 3:
            for y in (.038,-.51):
                box((s*.89,y,.196),(.043,.046,.261),iron)
            box((s*.891,-.242,.314),(.036,.61,.036),iron)
        else:
            panel(s*.891,-.242,.332,.048,.61,iron)
    kit.export('railing'+str(step),(2.7*step,0,1.),faces())


def surround(step):
    kit.begin()
    stone, edge, metal = 'bfb09b','ded3bf','46423e'
    # Keep returns on the deep sill and cornice until the last level.
    if step < 3:
        box((0,-.639,.122),(1.972,.098,.352),stone)
        box((0,.622,.053),(1.914,.131,.18),stone)
    else:
        panel(0,-.639,.298,1.972,.116,stone)
        panel(0,.622,.143,1.914,.15,stone)
    if step == 1:
        box((0,-.596,.158),(1.998,.031,.349),edge)
        box((0,-.687,.126),(1.915,.028,.254),'786a59')
        box((0,.694,.093),(1.989,.038,.253),edge)
        box((0,.559,.077),(1.732,.023,.133),'2a292b')
    elif step == 2:
        panel(0,-.596,.333,1.998,.031,edge)
        panel(0,.694,.219,1.989,.038,edge)
    for s in (-1,1):
        if step < 3:
            box((.879*s,0,.029),(.123,1.194,.179),stone)
            panel(.823*s,0,.139,.029,1.158,metal)
        else:
            panel(.879*s,0,.118,.123,1.194,stone)
        if step == 1:
            panel(.891*s,0,.125,.018,1.112,edge)
            box((.754*s,-.742,.112),(.137,.113,.183),'837466')
            box((.754*s,-.706,.122),(.159,.041,.225),stone)
    kit.export('surround'+str(step),(2.7*step,0,0),faces())


blocks.surround()
blocks.railing()
for level in (1,2,3):
    guards(level)
    surround(level)
for obj in bpy.context.scene.objects:
    obj["distance_level"] = round(obj.location.x/2.7)
    obj["source"] = 'docs/detail/blocks.py'
    if obj["distance_level"] == 3:
        assert all(f.normal.y < -.99 for f in obj.data.polygons)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'docs/graphics/sources/WindowIrons.blend'),compress=True)
