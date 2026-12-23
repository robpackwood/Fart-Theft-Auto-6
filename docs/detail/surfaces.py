"""Unlit, tileable Cycles bakes. Per-pixel lighting and wetness stay live."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'surfaces'))
import bake as b
from bake import material, level, noise, op, mask, weight, cycle, bake
b.WORK = Path(__file__).resolve().parents[2]/'.build-tools'/'detail'/'tiles'
b.WORK.mkdir(exist_ok=True,parents=True)

def follicle():
    material('Skin • 54 mm, pores / fine lines / lipid sheen')
    seed=noise('Follicles',16.,1.5,.45,.29,(1.,.86))
    rim=mask(seed,.652,.18)
    oil=noise('Sebaceous fields',3.8,4.1,.53,.48)
    grooves=noise('Reticular ridges',18.,2.2,.37,.62,(.64,1.58))
    fine=mask(op('ABSOLUTE',op('SUBTRACT',grooves,.49)),.052,-.087)
    fleck=op('SUBTRACT',.66,op('MULTIPLY',rim,.65))
    bake('follicle',[fleck,fine,level(oil,2.8)],1024)

def twill():
    material('Cotton • two yarns per stitch and embedded lint')
    fuzz=noise('Wooly ends',31.,2.8,.58,.17,(.8,1.34))
    slip=noise('Drawn yarn',5.,2.2,.49,.52,(1.3,.53))
    loop=cycle(0,68,op('MULTIPLY',slip,3.3))
    pull=cycle(1,85,op('ADD',op('MULTIPLY',loop,1.55),slip))
    knit=op('MULTIPLY',pull,loop)
    bale=noise('Fibre twist',19.,1.78,.53,.14,(1.9,.34))
    bake('twill',[op('ADD',.5,op('MULTIPLY',knit,.42)),level(weight(fuzz,bale,.42),2.62),level(slip,2.8)],1024)

def touring():
    material('Tyre rubber • pressed ribs / release agent / road dust')
    gum=noise('Mould flash',32,2.3,.62,.08)
    tread=cycle(0,38,op('MULTIPLY',gum,.4))
    ribs=mask(tread,.4,.42)
    polish=noise('Scrubbing',8.6,3.5,.52,.37,(.33,1.18))
    grit=mask(noise('Dust caught at tread',19.,1.8,.48,.15),.658,.18)
    bake('touring',[weight(ribs,gum,.39),level(polish,2.41),grit],1024)

def limestone():
    material('Window surrounds • split stone / calcite / vertical water marks')
    pits=mask(noise('Voids',19.6,3.1,.58,.44),.651,.22)
    body=level(noise('Cut face',4.,4.74,.65,.58,(.66,1.31)),3.38)
    runoff=level(noise('Lime drips',3.93,3.42,.45,.21,(3.5,.26)),2.61)
    bake('limestone',[body,pits,runoff],1024)

def pinnae():
    material('Palm • blade ribs / chlorophyll / frayed tips')
    speck=noise('Leaf pores',22.,2.14,.49,.18)
    hue=noise('Drought and sun',3.8,3.3,.53,.24,(1.87,.43))
    vein=cycle(0,27,op('MULTIPLY',hue,2.8))
    folds=weight(mask(vein,.63,.55),speck,.25)
    tears=mask(noise('Split edge',7.2,1.44,.58,.23,(4.11,.48)),.64,.196)
    bake('pinnae',[folds,level(hue,2.85),tears],1024)

def tar():
    material('Asphalt • compressed wheel runs, ragged tar repair and spalled aggregate')
    rub=level(noise('Dragged rubber',4.6,4.2,.51,.35,(4.51,.28)),3.)
    fissure=noise('Freeze thaw',1.82,3.9,.465,.514,(1.1,.86))
    exposed=mask(op('ABSOLUTE',op('SUBTRACT',fissure,.486)),.016,-.022)
    cut=mask(noise('Coarse edge',29.,2.,.52,.46),.56,.25)
    bake('tar',[rub,exposed,cut],1536)

for recipe in sys.argv[1:] or ['follicle','twill','touring','limestone','pinnae','tar']:
    globals()[recipe]()
