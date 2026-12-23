"""Seamless Cycles layers for the waterfront. Use one material per bake."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'detail'))
from finishes import add, cells, diff, finish, level, mask, material, mul, noise, weight


def quay_rust():
    material('Corten • lifting edges / oxide / drainage from locks')
    bloom = noise('Underfilm corrosion', 2.62, 6.2, .667, .418)
    grains = noise('Steel scale', 26., 4.2, .54, .26)
    brush = noise('Galvanising', 7., 4.7, .53, .427, (2.3, .81))
    bead = cells('Blister', 15.22, .85)
    burst = mask(bead, .237, -.133)
    damage = weight(weight(bloom, brush, .23), grains, .117)
    oxide = mask(add(damage, mul(burst, .108)), .611, .101)
    lip = mask(damage, .568, .053)
    streak = noise('Rain paths', 7.9, 5.2, .55, .115, (4.71, .158))
    bleed = noise('Long drain', 1.97, 4.4, .541, .48, (2.74, .143))
    stain = weight(streak, bleed, .367)
    relief = add(level(grains, 1.77), diff(mul(lip, .27), mul(oxide, .37)))
    finish('quay_rust', [relief, oxide, level(stain, 3.15)], 1024)


def wharf():
    material('Wharf • brushed cement / chips / wet patches')
    frost = noise('Concrete pores', 54., 2.84, .535, .172)
    rake = noise('Broom finish', 47., 3.25, .567, .086, (.043, 2.19))
    gravel = cells('Ground gravel', 52., 1.18)
    pits = mask(gravel, .192, -.117)
    grit = noise('Scuffed paint', 13.51, 4.12, .626, .463)
    cracks = diff(cells('Fracture returns', 7.19, 1.22, .93, True),
                  cells('Fracture edges', 7.19, 1.22, .93))
    hair = mul(mask(cracks, .042, -.038), mask(grit, .471, .153))
    dry = level(weight(frost, rake, .48), 2.05)
    fault = add(mul(hair,.51),mul(pits,.423))
    scab = noise('Pavement patches', 4.92, 4.82, .588, .813)
    tread = weight(scab,grit,.382)
    peel = mask(weight(tread,frost,.29), .551,.103)
    film = noise('Mineral oil', 2.418, 5.03, .551, .832)
    runoff = noise('Flow', 8., 4.3, .612, .471, (.23,1.08))
    mark = level(weight(film,runoff,.218), 2.72)
    finish('wharf', [diff(dry,fault),add(peel,fault),mark], 1536)


if __name__ == '__main__':
    for job in (quay_rust,wharf):
        if len(sys.argv)==1 or job.__name__ in sys.argv[1:]:
            job()
