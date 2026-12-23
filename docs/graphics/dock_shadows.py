"""Single-scale directional shadow geometry for the rigid dock assemblies.

Keep the spaces under lamps, between pipes and inside the safety rails.
Each shadow uses the base model's origin, in game metres. Blender exports
the silhouettes through the same coordinates and winding as the artwork.
"""
from math import cos, sin, pi
from metalwork import Machine, STEEL, COAT, X, Y, Z


def outline(name):
    w = Machine(name+'Shade', 0)

    def box(p, size, angle=0.):
        w.plate(name, p, size, STEEL, rot=angle, axis=Z)

    def beam(p, length, radius, axis=Y):
        w.flange(name, p, length, radius, STEEL, ax=axis, n=6)

    if name == 'CargoLong':
        # Set the walls inside the corrugations. The latch handles should
        # never produce a detached shadow at the next cascade.
        box((0, 0, 0), (3.08, 3.444, 7.978))
    elif name == 'PierKerb':
        # Trapezoidal cross section, with a sloped shoulder on the road.
        profile = [(-.517, .01), (-.301, .981), (.414, .981), (.506, .01)]
        w.loft(name, [[(x, y, z) for x, y in profile] for z in (-1.57, 1.57)], STEEL, COAT, flat=True)
    elif name == 'PierFender':
        beam((.803, -2., 0), 5.34, .554)
        beam((.803, -2.01, 0), 3.18, .798)
        box((.947, .953, 0), (.352, .556, .742))
        box((.041, 1.233, .793), (.246, .451, .23))
    elif name == 'PierLight':
        beam((0, 4.593, 0), 7.138, .093)
        box((-.697, 8.34, 0), (1.463, .139, .144), -.281)
        box((-2.022, 8.526, 0), (1.554, .33, .836), -.219)
    elif name == 'ControlGate':
        box((0, -.042, 0), (11.755, 9.54, .395))
        box((0, -.838, .434), (7.36, 7.92, .486))
        box((0, 3.845, .492), (8.49, 1.313, .536))
    elif name == 'FlueRail':
        # Retain the gap through the middle at the flue.
        for y in (.067, 1.178):
            path = [(3.75*cos(k*pi/8), y, 3.75*sin(k*pi/8)) for k in range(16)]
            w.tube(name, path, .054, STEEL, COAT, loop=True, n=3, ref=Y)
    elif name == 'StackCage':
        for x in (-.395, .395):
            box((x, 0, 0), (.068, 18., .118))
        for y in (-8., -4., 0., 4., 8.):
            box((0, y, .032), (.777, .043, .045))
    elif name == 'SteamRack':
        for i in range(4):
            beam((0, 1.279, (i-1.5)*.977), 13.912, .339, X)
    elif name == 'JettyBeacon':
        beam((0, 1.795, 0), 3.419, .143)
        beam((0, 3.974, 0), 1.154, .339)
    else:
        raise ValueError(name)
    w.export()


if __name__ == '__main__':
    for part in ('CargoLong', 'PierKerb', 'PierFender', 'PierLight', 'ControlGate',
                 'FlueRail', 'StackCage', 'SteamRack', 'JettyBeacon'):
        outline(part)
