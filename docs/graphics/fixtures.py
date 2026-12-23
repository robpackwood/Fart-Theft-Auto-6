"""Small, original Blender fittings. Y up and +Z towards the customer.

Extend the game's existing Blender exporter. Keep parts separate in the .blend
and bake short-range occlusion between them on the evaluated vertex colours.
"""
from math import cos, pi, sin, sqrt, tau
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
import numpy as np
from containers import Prop
from sculpt import linear, normal_frame, root


class Fitting(Prop):
    def count(self, low, medium, high):
        return (low, medium, high)[self.lod]

    def loop(self, n):
        return (i*tau/n for i in range(n))

    def bevel(self, name, center, size, c, slot, radius=.002, edge=.001, upright=False):
        """Round along each outline and return over a small folded edge."""
        x, y, z = center
        width, height, depth = (size if upright else (size[0], size[2], size[1]))
        start = (z if upright else y) - depth/2
        r = min(radius, min(width, height)*.49)
        e = min(r*.85, depth*.46, edge)
        sections = [(start, width-2*e, height-2*e, r-e), (start+e, width, height, r),
                    (start+depth-e, width, height, r), (start+depth, width-2*e, height-2*e, r-e)]
        if not self.lod or edge == 0:
            sections = [(start, width, height, r), (start+depth, width, height, r)]
        self.slab(name, sections, c, slot, x=x, y=y if upright else 0., axis='z' if upright else 'y')
        if z and not upright:
            self.parts[-1][0].data.transform(Matrix.Translation((0, -z, 0)))

    def print_type(self, text, center, width, height, c, slot, face='front', curve=0.):
        """Convert the project's Barlow face into flat, one-sided printing."""
        font = bpy.data.curves.new('Press '+text, 'FONT')
        font.body = text
        font.space_character = 1.035
        font.font = bpy.data.fonts.load(str(root/'assets/type/BarlowCondensed-ExtraBold.ttf'), check_existing=True)
        font.resolution_u = self.count(1, 2, 4)
        ob = bpy.data.objects.new('Press', font)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.update()
        geo = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        points = np.array([tuple(v.co)[:2] for v in geo.vertices])
        pts = ((points-points.min(axis=0))/np.ptp(points, axis=0)-.5)*(width, height)
        world = []
        for u, v in pts:
            if face == 'up':
                p = (u, 0, -v)
            elif face == 'down':
                p = (u, 0, v)
            elif curve:
                p = (curve*sin(u/curve), v, curve*(cos(u/curve)-1.))
            else:
                p = (u, v, 0)
            world.append(Vector(center)+Vector(p))
        self.add('Screen print '+text, world, [list(f.vertices) for f in geo.polygons], c, slot, flat=True)
        bpy.data.objects.remove(ob, do_unlink=True)
        bpy.data.meshes.remove(geo)
        bpy.data.curves.remove(font)
        # No font dependency in the saved source.
        for data in list(bpy.data.fonts):
            if not data.users and data.filepath.endswith('.ttf'):
                bpy.data.fonts.remove(data)

    def contact(self, distance=.036, amount=.41, skip=()):
        """Cosine-weighted Blender BVH gather with a world-space cutoff.

        Evaluate one static occlusion field per rigid part and LOD. Do not bake
        contacts to dynamic neighbours such as a moving lid, tray or customer.
        """
        points, faces = [], []
        for ob, paint, slot in self.parts:
            if slot in skip:
                continue
            mesh = ob.data
            start = len(points)
            points.extend(v.co.copy() for v in mesh.vertices)
            mesh.calc_loop_triangles()
            faces.extend(tuple(start+i for i in t.vertices) for t in mesh.loop_triangles)
        tree = BVHTree.FromPolygons(points, faces, all_triangles=True)
        samples = self.count(8, 14, 24)
        rays = []
        for k in range(samples):
            v = (k+.5)/samples
            rays.append((sqrt(v)*cos(k*2.399963), sqrt(v)*sin(k*2.399963), sqrt(1.-v)))
        for ob, paint, slot in self.parts:
            if slot in skip:
                continue
            mesh = ob.data
            data = mesh.color_attributes['Pigment'].data
            for i, vertex in enumerate(mesh.vertices):
                normal = vertex.normal
                if normal.length_squared < .9:
                    continue
                start = vertex.co+normal*.00014
                u, v = normal_frame(normal, Vector((0, 0, 1)))
                cavity = 0.
                for x, y, z in rays:
                    hit = tree.ray_cast(start, u*x+v*y+normal*z, distance)[3]
                    if hit is not None:
                        cavity += 1.-hit/distance
                factor = 1.-amount*cavity/samples
                paint[i] = tuple(q*factor for q in paint[i])
                data[i].color = (*linear(paint[i]), 1.)
            mat = ob.data.materials[0]
            mat.use_nodes = True
            tree_nodes = mat.node_tree
            if not any(n.type == 'VERTEX_COLOR' for n in tree_nodes.nodes):
                tint = tree_nodes.nodes.new('ShaderNodeVertexColor')
                tint.layer_name = 'Pigment'
                shader = tree_nodes.nodes.get('Principled BSDF')
                tree_nodes.links.new(tint.outputs['Color'], shader.inputs['Base Color'])
                shader.inputs['Metallic'].default_value = mat.metallic
                shader.inputs['Roughness'].default_value = mat.roughness
