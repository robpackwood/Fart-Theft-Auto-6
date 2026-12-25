"""Advect patches of white water in a frame following a spilling crest."""
from pathlib import Path
import struct

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

TAU = np.pi * 2
width, height = 256, 96
length, period = TAU / .747, TAU / 2.74
frames = 96
dx, dy, dt = 28. / width, length / height, 3 * period / frames / 2
y, x = np.indices((height, width), dtype=np.float64)
s = (y + .5) * dy - length * .18
rng = np.random.default_rng(63816)


def noise(scale):
    a = gaussian_filter(rng.normal(size=(height, width)), [scale / dy, scale / dx],
                        mode="wrap", truncate=3.7)
    return (a - a.mean()) / np.std(a)


def motion(scale, harmonic=1):
    """Fourier time pairs make an exactly periodic velocity field."""
    a, b = noise(scale), noise(scale)
    return lambda t: a * np.cos(t * harmonic) + b * np.sin(t * harmonic)


eddy, small = motion(.39, 2), motion(.146, 4)
band, chop = motion(1.78), motion(.62, 2)
speck, spray = motion(.085, 4), motion(.264, 3)
flow = []
for i in range(frames * 2):
    t = i * TAU / (frames * 2)
    psi = .307 * eddy(t) + .093 * small(t)
    force = .55 * band(t) + .37 * chop(t) + .17 * spray(t) + .084 * speck(t)
    energetic = np.clip(.64 + force * .72, 0., 1.)
    offset = s + .17 * spray(t) + .094 * speck(t) + .24 * chop(t)
    inject = energetic ** 1.6 * np.exp(-((offset + .15) / .39)**2)
    # A roller carries newly entrained bubbles landwards. As it passes,
    # the surface current slows then reverses under the next swell.
    orbital = (1.68 + energetic * .51) * np.exp(-(s / 1.12)**2)
    u = (np.roll(psi, -1, axis=0) - np.roll(psi, 1, axis=0)) / (2 * dy) + .18
    v = (np.roll(psi, 1, axis=1) - np.roll(psi, -1, axis=1)) / (2 * dx) + length / period - orbital
    coords = np.array([y - dt / dy * v, x - dt / dx * u])
    flow.append((coords, inject, energetic))


def move(a, coords):
    return np.clip(map_coordinates(a, coords, order=3, mode="grid-wrap"), 0., 1.)


def advance(pair):
    fresh, spent = pair
    result = []
    for i, (coords, source, power) in enumerate(flow):
        rise = move(fresh, coords)
        fresh = 1 - (1 - rise * np.exp(-dt * 2.94)) * np.exp(-source * dt * 13.5)
        spent = (1 - (1 - move(spent, coords) * np.exp(-dt * 1.22)) *
                 np.exp(-rise * dt * 2.7)) * np.clip((6.72 - s) / 1.52, 0., 1.)
        if i % 2 == 1:
            # Thin eddy rims preserve fine lace when the oldest bubbles fade.
            rim = np.clip(9 * (spent - gaussian_filter(spent, 1.47, mode='wrap')), 0., 1.)
            result.append(np.stack([fresh, spent, rim, power], axis=-1))
    return (fresh, spent), np.asarray(result)


initial = np.zeros((2, height, width))
start, _ = advance(initial)
end, fields = advance(start)
period_error = np.max(np.abs(np.asarray(start) - end))
print("Error after one period", period_error)
assert period_error < .0001
steps = np.abs(fields - np.roll(fields, 1, axis=0)).mean(axis=(1, 2, 3))
print("Average and wrap deltas", steps.mean(), steps[0])
assert .66 < steps[0] / steps.mean() < 1.45
print("Mean coverage", fields.mean(axis=(0, 1, 2)))
model = Path(".build-tools/graphics/models")
model.mkdir(parents=True, exist_ok=True)
with (model / "swash.field").open("wb") as out:
    out.write(struct.pack("<III", width, height, frames))
    out.write(np.rint(fields * 255).astype(np.uint8).tobytes())
