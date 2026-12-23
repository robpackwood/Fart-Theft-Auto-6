"""Low profile three-module PV rack. Both runners sit at Y = 0."""
from containers import *

def build(lod):
    w=Prop('Solar',lod)
    def block(name,ct,dim,c,slot,angle=0.):
        x,y,z=[v*.5 for v in dim]
        def point(i,j,k):
            return Vector(ct)+Vector((x*i,y*j*cos(angle)-z*k*sin(angle),z*k*cos(angle)+y*j*sin(angle)))
        w.loft(name,[[point(i,j,k) for i,k in ((-1,-1),(1,-1),(1,1),(-1,1))] for j in (-1,1)],c,slot,flat=True)
    slope=.24
    if lod==0:
        block('Modules',(0,.355,0),(3.92,.084,1.566),'1a2e45',1,slope)
        for z in [-.57,.57]:
            h=.344-z*.245
            block('Rails',(0,h*.5,z),(3.404,h,.065),ALLOY,3)
    else:
        for i in range(3):
            x=1.31*(i-1)
            block('Aluminium tray',(x,.355,0),(1.286,.078,1.566),'99a4aa',3,slope)
            block('Solar glass',(x,.3965,.01),(1.242,.011,1.52),'0d2540',1,slope)
            if lod==2:
                for s in [-1,1]:
                    block('Clip',(x+s*.608,.403,.012),(.062,.026,.043),ALLOY,3,slope)
                block('Inverter',(x,.234,-.293),(.298,.137,.173),GRAPHITE,5)
                w.tube('Return cable',samples([(x,.208,-.253),(x+.16,.114,-.115),(x+.346,.129,.041),
                        (x+.477,.184,.214),(x+.452,.261,.189)],3),.014,GRAPHITE,5,n=5)
        for z in [-.57,.57]:
            h=.31-z*.245
            block('Runner',(0,h,z),(3.66,.057,.07),ALLOY,3)
            for x in [-1.549,0,1.549]:
                block('Leg',(x,h*.5,z),(.057,h,.066),SILVER,3)
                block('Ballast',(x,.037,z),(.361,.074,.206),'746c61',5)
                if lod==2:
                    for s in [-1,1]:
                        w.lathe('Anchor',[(0,.026),(.027,.026)],SILVER,3,(x+.118*s,.074,z),sides=6)
    w.export()

if __name__=="__main__":
    for i in range(3):build(i)
