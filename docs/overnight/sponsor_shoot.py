"""Compose each collection in a square orthographic frame. Leave 4% bleed."""
import sponsor as s
from sponsor import scene, kit, out, bpy, xyz, Vector, sys

PRODUCTS={
    0:('Fartisan','coffee',(.12,.72,1.),-.127),
    1:('The Draft','broadcast',(-.454,.167,1.),.205),
    2:('Butt Mufflers','muffler',(.961,.592,1.),-.131),
    3:('Silent but Deadly','club',(-.511,.42,1.),.077),
    4:('Gas City Transit','bus',(.911,.363,1.),.087),
    5:('Dent and Denial','wheel',(-.652,.312,1.),.0),
    6:('Breeze Market','beans',(.34,.73,1.),-.261),
    7:('Air Miles','taxi',(.99,.396,1.),.039),
    8:('Dots Cakes','cupcake',(-.318,.299,1.),.105),
    9:('Second Wind','piggy',(.717,.51,1.),-.191),
    10:('Windy Inn','bell',(-.52,.305,1.),.1),
    11:('Crop Dusting','duster',(.797,.636,1.),.365),
    12:('Toot Class','jet',(-.262,.791,1.),.627),
}

def compose(i):
    name,fn,angle,tilt=PRODUCTS[i]
    kit.start('%02d '%i+name)
    s.rng.seed(417+i)
    getattr(s,fn)()
    bpy.context.view_layer.update()
    props=list(kit.group.objects)
    # Use the projected bounds of the product. Depth never changes its size.
    points=[obj.matrix_world@Vector(p) for obj in props for p in obj.bound_box]
    view=bpy.data.cameras.new(name)
    eye=bpy.data.objects.new(name,view)
    kit.group.objects.link(eye)
    view.type='ORTHO'
    eye.rotation_euler=xyz(*angle).to_track_quat('Z','Y').to_euler()
    eye.rotation_euler.rotate_axis('Z',tilt)
    axes=eye.rotation_euler.to_matrix()
    local=[axes.transposed()@p for p in points]
    lo=Vector(min(p[j] for p in local) for j in range(3))
    hi=Vector(max(p[j] for p in local) for j in range(3))
    view.ortho_scale=1.076*max(hi.x-lo.x,hi.y-lo.y)
    center=axes@((lo+hi)*.5)
    eye.location=center+axes@Vector((0,0,4))
    for offset,power,width,height,tint in [
            ((-1.41,1.76,1.31),137,1.51,1.821,(1.,.878,.742)),
            ((1.42,.427,1.76),85,.832,1.77,(.7,.856,1.)),
            ((.51,1.1,-1.49),174,1.066,.397,(1.,.786,.526)),
            ((-1.03,-1.39,.223),28,1.2,.34,(.824,.757,.686))]:
        pos=center+axes@Vector(offset)
        s.area(pos.x,pos.z,-pos.y,power,width,height,tint,(center.x,center.z,-center.y))
    kit.group.hide_viewport=kit.group.hide_render=True
    print('DATA',kit.group.name,len(props),'objects',round(view.ortho_scale,3),flush=True)
    return kit.group,eye

def shoot(ids):
    scene.render.resolution_x=scene.render.resolution_y=640
    scene.cycles.samples=32
    scene.cycles.max_bounces=6
    scene.cycles.glossy_bounces=3
    scene.cycles.diffuse_bounces=3
    scene.cycles.use_denoising=True
    scene.cycles.seed=327
    scene.view_settings.exposure=.095
    scene.world.color=(.164,.184,.216)
    shots={i:compose(i) for i in ids}
    s.set_finish()
    for i,(collection,eye) in shots.items():
        collection.hide_viewport=collection.hide_render=False
        scene.camera=eye
        scene.render.filepath=str(out/('print%02d.png'%i))
        bpy.ops.render.render(write_still=True)
        collection.hide_viewport=collection.hide_render=True
    if len(ids)==len(PRODUCTS):
        shots[0][0].hide_viewport=shots[0][0].hide_render=False
        scene.camera=shots[0][1]
        scene.render.filepath='//print00.png'
        source=str(out/'Roadside Studio.blend')
        bpy.ops.wm.save_as_mainfile(filepath=source,compress=True)
        bpy.ops.wm.open_mainfile(filepath=source,load_ui=False)
        assert sum(obj.type=='CAMERA' for obj in bpy.data.objects)==13
    print('PASS studio',ids,flush=True)

if __name__=='__main__':
    shoot([int(k) for k in sys.argv[1:]] or list(PRODUCTS))
