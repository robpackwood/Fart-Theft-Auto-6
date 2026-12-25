"""Bake eight variations of leached, chipped stone below an overhang.
RGBA = washed dirt, carbonate, missing surface, iron oxides. Data only.
Each sheet spans 1.6 metres across by 1.6 down. The top of the sheet
is an intermittent source. Sill masks select only the end outlets.
"""
from pathlib import Path
import struct
import numpy as np
from scipy.ndimage import gaussian_filter as blur, distance_transform_edt as distance

N = 512
OUT = Path(__file__).resolve().parents[3] / '.build-tools/graphics/models'
x = np.arange(N)
y = (x[:, None] + .5) / N
sat = lambda f: np.clip(f, .0, 1.)


def sheet(seed):
    rng = np.random.default_rng(seed)

    def noise(r):
        v = rng.standard_normal((N, N))
        v = blur(v, r, mode='wrap')
        return v / v.std()

    # Random pores divert water to the left and right as it moves down
    # a wall. Retain material here as a thin rim when it evaporates.
    pores = noise(.57)
    granular = .64*noise(2.1) + .36*noise(6.) + .21*pores
    stone = .42*granular + .32*noise(11.) + .26*noise(34.)
    relief = .33*stone + .19*granular + .18*noise((12, 2.1))
    slope = np.roll(relief, 1, axis=1)-np.roll(relief, -1, axis=1)
    right = sat(.18 + 1.21*slope)*.67
    left = sat(.18 - 1.21*slope)*.67
    conductance = .998 - .004*sat(stone+.63)
    flow = np.zeros_like(stone)
    oxide = flow.copy()
    source = blur(rng.standard_normal(N), 14., mode='wrap')
    source = sat(.68+source/source.std()*.39)
    # The deepest drips start at a small broken length of flashing.
    for _ in range(26):
        c = rng.integers(0,N)
        z = (x-c+N//2)%N-N//2
        stream = np.exp(-.5*(z/rng.uniform(.8,6.))**2) * rng.uniform(.2, 1.72)
        flow[0] += stream
        oxide[0] += stream * rng.choice([.0,.0,.0,.23,1.])
    flow[0] += source*(.51+.09*rng.normal(size=N))
    for i in range(1,N):
        for layer, decay in [(flow,.999), (oxide,.992)]:
            band = layer[i-1]
            moving = band*(1-right[i]-left[i])
            moving += np.roll(band*right[i],1) + np.roll(band*left[i],-1)
            layer[i] = moving*conductance[i]*decay
    wet = blur(flow,(4.3,.88),mode='wrap')
    halo = blur(wet,(9.,4.2),mode='wrap')
    end = sat((.98-y)*6.)
    dirt = sat(wet*.48 + halo*.35 + granular*.06)
    salt = sat(.28*halo+.75*(halo-wet) + granular*.097 + stone*.103-.09)
    rust = sat(blur(oxide,(6.,1.6))*.69 + oxide*.32 - .044)
    # Moisture weakens the bond along an existing seam. Local stone
    # hardness sets the shape of the exposed aggregate and ragged lip.
    weak = noise(24.)*.097 + granular*.094 + pores*.027
    depth = .83*(halo*.54+wet*.38) + weak - (.47 + y*.89)
    pits = depth>.0
    chipped = sat((distance(pits)-.5)*.27 + pits*(.18+.064*pores))
    grime = sat(dirt*.76 + .16*sat(halo*1.8)*stone + .18*chipped)
    fields = np.stack([grime, salt, chipped, rust],-1)*end[...,None]
    return np.rint(sat(fields)*255).astype('uint8')


def save(key, layers):
    OUT.mkdir(exist_ok=True,parents=True)
    path = OUT/(key+'.field')
    with path.open('wb') as stream:
        stream.write(struct.pack('<III',N,N,layers))
        for i in range(layers):
            data = sheet(62017+i)
            assert data[-1].max()==0
            assert data[:128,:,0].mean()>data[350:,:,0].mean()
            stream.write(data.tobytes())
            print(i, data.mean(axis=(0,1)).round(1))


if __name__=='__main__':
    save('sill_erosion',8)
