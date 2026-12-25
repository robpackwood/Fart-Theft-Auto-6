"""Simulate spray on a 5.12 m x 1.28 m sill. Linear coverage, no colour.
R fine mist, G impacts, B drying rivulets, A mineral line at each edge.
"""
from pathlib import Path
import struct
import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter

W, H = 1024, 256
OUT = Path(__file__).resolve().parents[3] / '.build-tools/graphics/models'
z = (np.arange(W) + .5) / 200 - 2.56
y = (np.arange(H)[:, None] + .5) / 200
sat = lambda v: np.clip(v, 0, 1)


def spray(seed):
    rng = np.random.default_rng(seed)

    def noise(shape):
        a = gaussian_filter(rng.normal(size=(H, W)), shape)
        return a / a.std()

    # Accumulate droplets of increasing diameter tangentially behind
    # the tread. Gravity curves the envelope back towards the rocker.
    m = np.zeros((H, W))
    for axle in (-1.33, 1.33):
        d = z - axle
        r = np.hypot(d, y - .33)
        mist = np.exp(-((r - .386) / .114)**2)
        plume = sat((d - .24) * 14) * np.exp(-np.maximum(0, d - .42) * 1.04)
        plume = plume * np.exp(-((y - .24 - .37 * d + .062 * d**2) / (.132 + sat(d) * .128))**2)
        m += mist * .58 + plume * .89
    m += .33 * sat((.58 - y) * 4.7)
    m *= sat(.92 + .14 * noise(7) + .15 * noise((3.7, 1))) * sat((1.23 - y) * 5)
    m = sat(m)
    mist = sat(m * (.71 + .15 * noise(1.6) + .24 * noise(.4)))
    spots = np.zeros_like(m)
    for scale in (.51, .85, 1.25, 2.1, 3.46, 5.8):
        yy, xx = np.where(rng.random(m.shape) < m * (.024 / scale**2.52))
        seeds = np.zeros_like(m)
        seeds[yy, xx] = rng.uniform(.29, 1.3, len(xx))
        a = np.zeros_like(seeds)
        # The fastest drops spread in their direction of travel.
        for ix in range(-int(scale * 1.78), int(scale * 1.78) + 1):
            for iy in range(-int(scale), int(scale) + 1):
                radius = np.hypot(ix * .56, iy - ix * .36) / scale
                if radius < 1:
                    a = np.maximum(a, np.roll(seeds, (iy, ix), axis=(0, 1)) * min(1, 1.82 - radius))
        spots = np.maximum(spots, a)
    # Larger deposits follow the grain downward, narrowing on the way.
    tracks = np.zeros_like(m)
    rough = noise((3.4, 1.1))
    yy, xx = np.where((spots > .68) & (rng.random(m.shape) < .012))
    decay = rng.uniform(.933, .994, len(xx))
    mass = rng.uniform(.17, 1, len(xx))
    x = xx.astype(float)
    for step in range(96):
        ix = np.clip(x.astype(int), 0, W - 1)
        np.maximum.at(tracks, (yy, ix), mass)
        x += rough[yy, ix] * .13 + rng.normal(0, .17, len(xx))
        yy = np.maximum(0, yy - 1)
        mass *= decay
    tracks = gaussian_filter(tracks, (.8, .57))
    edge = maximum_filter(np.maximum(tracks, spots), 3) - np.maximum(tracks, spots)
    data = np.stack((mist, spots, tracks, edge * m), 2)
    print(seed, 'coverage', data.mean(axis=(0, 1)).round(3))
    return (sat(data) * 255 + .5).astype(np.uint8)


with (OUT / "tread_throw.field").open("wb") as f:
    f.write(struct.pack("<III", W, H, 4))
    for layer in range(4):
        f.write(spray(7355 + layer).tobytes())
