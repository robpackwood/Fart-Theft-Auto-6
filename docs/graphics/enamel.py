"""Cycles node layers for worn North Pier fleet enamel and cast track steel."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'detail'))
from finishes import material, finish, cells, mul, add, weight, noise, mask, absval, diff, level


def coach_enamel():
    material("North Pier • orange peel / impact chips / rain streaks")
    peel = noise("Stippled spray coat", 24., 3.3, .61, .129)
    fleck = cells("Primer pinhole", 15., 1.18)
    gouge = noise("Abrasion", 6.7, 5.13, .626, .36)
    gleam = weight(peel, gouge, .81)
    damage = mask(weight(gleam, fleck, .19), .655, .103)
    pins = mask(fleck, .156, -.135)
    scars = add(mul(damage, mask(gleam, .569, .135)), mul(pins, .455))
    streak = noise("Rain down panel seams", 7., 4.8, .48, .22, (3.9, .244))
    film = noise("Salt spray", 1.71, 3.6, .6, .39)
    finish("coach_enamel", [level(peel, 3.1), scars, level(weight(film, streak, .59), 3.71)], 1024)


def crawler_iron():
    material("North Pier • sand casting / scoured ribs / oxide pits")
    grit = noise("Cast sand", 31., 4.1, .49, .42)
    scoring = noise("Scraped along travel", 9.1, 4.6, .62, .28, (3.81, .25))
    oxide = noise("Fretting", 3.2, 4.7, .59, .23)
    pore = mask(cells("Voids", 25., 1.04), .215, -.17)
    scuff = mask(absval(diff(scoring,.512)), .117, .112)
    pits = add(mul(pore,.75), mask(weight(oxide,grit,.38),.587,.143))
    finish("crawler_iron", [level(grit, 3.36), scuff, pits], 512)


if __name__ == '__main__':
    for job in (coach_enamel, crawler_iron):
        if len(sys.argv) == 1 or job.__name__ in sys.argv[1:]:
            job()
