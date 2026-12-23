"""Finish the animated Gas City meshes with Blender's triangle BVH and NumPy.

Run after contours.cjs. Inputs are immutable. Positions are in metres, Y up.
"""
from pathlib import Path
import sys
import json
import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
import studio

RAW = Path(__file__).resolve().parents[2] / '.build-tools' / 'portraits'
OUTPUT = RAW / 'sculpt'
OUTPUT.mkdir(exist_ok=True)
SAMPLES = 48
CAST = json.loads((RAW/'data.json').read_text())['cast']


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t*t*(3-2*t)


def sculpt(p, part, actor):
    """Fit tissue to the skull and pass each expression through the same field."""
    x, y, z = p.T * 1000
    u = np.abs(x)
    side = np.sign(x)
    front = smooth(47, 89, z)
    skin = (part == 0) | (part == 7)
    heart = actor == 'singer'
    finger = actor == 'finger'

    def pad(cx, cy, width, height):
        return np.exp(-((u-cx)/width)**2 - ((y-cy)/height)**2) * front

    # Broad cheek, small buccal hollow and the pad under the lower lip.
    # Leave the inner rim of the lips free to roll during speech.
    cheek = pad(41, 82, 22, 13)
    jaw = pad(48, 35, 19, 24)
    chin = pad(0, 15, 21, 12)
    groove = pad(0, 28, 15, 3)
    nose = pad(0, 74, 9, 8)
    wing = pad(11, 69, 4, 5)
    ridge = pad(4, 58, 2.3, 6) * smooth(92, 101, z)
    eye_bag = pad(34, 101 + .008*(u-32)**2, 14, 3.2)
    trough = pad(32, 97 + .008*(u-32)**2, 16, 2.5)
    chin_length = .4 if heart else 1.4 if finger else .85
    dx = side*(.65*cheek - (.95 if heart else .44)*jaw + .38*wing)*skin
    dy = (.58*cheek - chin_length*chin - .65*nose)*skin
    dz = (1.16*cheek - .81*jaw + .94*chin - .55*groove + .32*ridge
          + .43*eye_bag - .34*trough + .51*wing + .96*nose)*skin
    # Seat the nose and temples without pulling the eyelids off the eyeball.
    # The small differences on the two sides soften mirrored highlights.
    dz += (.24*pad(27, 127, 19, 6) + side*.22*cheek) * ((part == 2) | skin)
    # Model the turn from the malar fat pad down to the corner of the
    # mouth. The fold follows the cheek when projected into the smile.
    fold = 15.5 + .72*(68-y) - .009*(68-y)**2
    smile_line = pad(fold, 57, 2.6, 12)
    mound = pad(fold+6.5, 63, 6.8, 13)
    depth = 1.0 if finger else .72 if heart else .63
    dz += skin*(depth*(1.5*mound - .84*smile_line)
                + .83*pad(12, 71, 5, 4) - .58*pad(16, 69, 2, 6)
                + .45*pad(6, 57, 2, 4) - .31*pad(0, 57, 2.4, 5)
                + .64*pad(43, 91, 16, 7) - .39*pad(20, 99, 6, 3))
    # Broader jaw and shorter chin on the man, a softer transition
    # from cheek to temple on the woman. Preserve the neck and eyewear.
    if finger:
        dx += skin*side*(3.6*pad(53, 39, 23, 24) + 1.4*cheek)
        dy += skin*(3.6*chin - .87*pad(0, 75, 16, 8))
        dz += skin*(1.85*pad(45, 46, 18, 22) - 2.7*chin
                    + 1.1*pad(0, 82, 10, 13) - .36*pad(0, 16, 3.1, 5))
    elif heart:
        dx += skin*side*(1.75*jaw - 2.35*pad(58, 93, 21, 16))
        dz += skin*(.95*pad(38, 65, 13, 18) + .45*chin)
    else:
        dz += skin*(.68*pad(21, 80, 9, 13) - .34*pad(0, 27, 12, 3))
    return p + np.stack((dx, dy, dz), axis=1) * .001


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def pose_normals(p, faces, deltas):
    """Area-weighted normal changes including the welded eyelids and lips."""
    def normals(points):
        a, b, c = points[faces].transpose(1, 0, 2)
        weighted = np.cross(c-a, b-a)  # Godot front faces wind clockwise.
        out = np.zeros_like(points)
        for corner in faces.T:
            np.add.at(out, corner, weighted)
        return unit(out)

    base = normals(p)
    result = np.zeros((len(p), 4), '<f4')
    for i, delta in enumerate(deltas):
        change = normals(p+delta) - base
        # Three signed 8-bit components fit exactly in a float's mantissa.
        # Keep zero exact, and leave the underlying smooth normals intact.
        encoded = np.rint(np.clip(change, -1., 1.)*127.) + 128
        result[:, i] = encoded @ np.array([65536, 256, 1])
    # Signed curvature of a small patch. A concave crease occludes more
    # light than a convex ridge, even at the same angle to the sky.
    left, right = faces.ravel(), np.roll(faces, -1, axis=1).ravel()
    edge = p[right]-p[left]
    weight = np.linalg.norm(edge, axis=1)
    bend = np.sum(edge*base[left], axis=1)
    curve = np.bincount(left, weights=bend, minlength=len(p))
    curve /= np.maximum(1.e-9, np.bincount(left, weights=weight, minlength=len(p)))
    result[:, 3] = np.clip(7*curve, -1, 1)
    return result


def transport(p, n, faces, samples=None):
    """Cosine-weighted sky visibility and short inward path lengths."""
    tree = BVHTree.FromPolygons(p.tolist(), faces.tolist(), all_triangles=True)
    # A partial rebake still needs the full mesh as the occluder.
    if samples is not None:
        p, n = p[samples], n[samples]
    axis = np.zeros_like(n)
    axis[:, 0] = 1
    axis[np.abs(n[:, 0]) > .9] = [0, 0, 1]
    tangent = unit(np.cross(n, axis))
    bitangent = np.cross(n, tangent)
    # A common low discrepancy sequence keeps the two sides of UV seams equal.
    s = (np.arange(SAMPLES)+.5)/SAMPLES
    angle = np.arange(SAMPLES) * 2.399963229728653
    x, y, z = np.sqrt(s)*np.cos(angle), np.sqrt(s)*np.sin(angle), np.sqrt(1-s)
    rays = tree.ray_cast
    obscured = np.zeros(len(n))
    transmission = np.zeros(len(n))
    for k in range(SAMPLES):
        direction = n*z[k] + tangent*x[k] + bitangent*y[k]
        origins = p + n*.00015
        hits = (rays(o, d, .049)[3] for o, d in zip(origins.tolist(), direction.tolist()))
        distances = np.fromiter((v if v is not None else .049 for v in hits), float, len(n))
        obscured += 1 - smooth(.0004, .049, distances)
        if k % 4 == 0:
            origins = p - n*.00013
            hits = (rays(o, d, .022)[3] for o, d in zip(origins.tolist(), (-direction).tolist()))
            depths = np.fromiter((v if v is not None else .022 for v in hits), float, len(n))
            transmission += np.exp(-depths/.0065)
    return np.column_stack((obscured/SAMPLES, transmission*4/SAMPLES))


def finish(file):
    name = file.stem
    data = np.fromfile(file, '<f4').reshape(-1, 10)
    faces = np.fromfile(file.with_suffix('.elements'), '<i4').reshape(-1, 3)
    channels = [np.fromfile(file.with_suffix('.channel'+str(k)), '<f4').reshape(-1, 4) for k in range(3)]
    part = data[:, 8]
    skin = part == 0
    p = data[:, :3].astype(float)
    shaped = sculpt(p, part, name)
    for channel in channels:
        # Hair uses a direction, not a displacement, in the first channel.
        delta = channel[:, :3]
        active = np.isin(part, [0, 2, 7])
        delta[active] = (sculpt(p+delta, part, name)-shaped)[active]
    # Transport the normals by the inverse transpose of the deformation.
    # This preserves the source's smooth shading across UV boundaries.
    axes = np.eye(3)*.00001
    jacobian = np.stack([(sculpt(p+h, part, name)-sculpt(p-h, part, name))/.00002 for h in axes], axis=1)
    data[:, 3:6] = unit(np.linalg.solve(jacobian, data[:, 3:6, None])[:, :, 0])
    data[:, :3] = shaped
    surface = faces[skin[faces].all(axis=1)]
    # Rejoin positions only for the filter. Keep the actual UVs split.
    _, first, index = np.unique(shaped[skin].round(7), axis=0, return_index=True, return_inverse=True)
    weld = np.full(len(p), -1)
    weld[skin] = index
    triangles = weld[surface]
    welded = shaped[skin][first]
    preset = CAST['lead' if name == 'finger' else name]
    shift, turn = studio.register(RAW, name, preset['skin'].endswith('_female'),
                                  welded, triangles, data[skin, 6:8][first])
    welded += shift
    data[skin, :3] = welded[index]
    data[skin, 3:6] = unit(data[skin, 3:6] + turn[index])
    studio.fit_whiskers(RAW, OUTPUT, name, p[skin][first], welded)
    changes = pose_normals(welded, triangles, [ch[skin, :3][first] for ch in channels])
    values = transport(welded, data[skin, 3:6][first], triangles)
    left = triangles.ravel()
    right = np.roll(triangles, -1, axis=1).ravel()
    degree = np.maximum(1, np.bincount(left, minlength=len(values)))
    for _ in range(2):
        for field in values.T:
            weighted = np.bincount(left, weights=field[right], minlength=len(field))
            field[:] = .48*field + .52*weighted/degree
    for i in (1, 2):
        assert not channels[i][skin, 3].any()
        channels[i][skin, 3] = values[index, i-1]
    assert np.isfinite(data).all() and all(np.isfinite(ch).all() for ch in channels)
    assert .0 <= values.min() and values.max() <= 1.00001
    extra = np.zeros((len(data), 4), '<f4')
    extra[skin] = changes[index]
    assert np.isfinite(extra).all()
    extra.tofile(OUTPUT / (name+'.channel3'))
    data.tofile(OUTPUT / file.name)
    faces.tofile(OUTPUT / (name+'.elements'))
    for i, channel in enumerate(channels):
        channel.tofile(OUTPUT / (name+'.channel'+str(i)))
    print(name, len(data), 'vertices, mean occlusion and transmission', values.mean(axis=0), flush=True)


if __name__ == '__main__':
    print('Blender', bpy.app.version, flush=True)
    for source in sorted((RAW/'detail').glob('*.vertices')):
        if len(sys.argv) == 1 or source.stem in sys.argv[1:]:
            finish(source)
