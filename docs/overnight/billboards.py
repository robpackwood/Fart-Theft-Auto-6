"""Street advertising cabinet with cast shoe, a tensioned vinyl print,
ribbed rear, folded visor, two pivoting floods and their cable glands."""
import streetkit as s
from streetkit import (site, kit, begin, box, post, casting, points_profile as stamp,
                       washer, ZINC, CAP, NUT, BRASS, SHOE)
from math import pi, sin, cos, tau

out=s.out=casting.out=site.out=kit.out=s.root/'.build-tools/overnight/billboards'
out.mkdir(parents=True,exist_ok=True)
NAVY='1a273a'
RIM='3d4b58'
EDGE='637484'
BLACK='131924'
BULB='ffd68b'
VINYL='fffbeb'
GRILLE='364352'
site.labels.update({NAVY:0,RIM:0,BLACK:0,EDGE:1,BULB:2,VINYL:3,GRILLE:4})

def plate(p,d,hue,r=.0):
    box(p,d,hue,r if s.lod==2 else .0)

def pole():
    # The pavement is at .15. The bottom of the shoe intersects its surface.
    if not s.lod:
        box((0,.167,0),(.30,.056,.28),SHOE)
        box((0,.857,0),(.13,1.32,.13),NAVY)
        return
    stamp((0,0,0),[(.136,.3,.28,.027,SHOE),(.175,.3,.28,.027,SHOE),
        (.187,.291,.271,.024,NUT),(.191,.284,.262,.02,ZINC)],'y')
    stamp((0,0,0),[(.191,.181,.176,.023,NAVY),(.209,.175,.17,.024,RIM),
        (.228,.158,.158,.021,EDGE),(.267,.146,.144,.019,RIM),(.282,.128,.126,.011,RIM),
        (1.412,.128,.126,.011,NAVY),(1.427,.153,.15,.015,ZINC),(1.512,.153,.15,.015,RIM)],'y')
    for side in (-1.,1.):
        for face in (-1.,1.):
            x,z=side*.111,face*.101
            if s.lod==2:
                washer((x,.191,z),.007,.024,NUT,'y',10)
                washer((x,.208,z),.014,.011,BRASS,'y',7)
            washer((x,.194,z),.02,.018,CAP,'y',6)
        for x in [-.041,.041]:
            plate((x,.814,side*.065),(.008,1.103,.006),RIM,.002)
    if s.lod==2:
        plate((0,.522,.066),(.069,.207,.011),BLACK,.004)
        plate((0,.523,.073),(.058,.188,.009),RIM,.003)
        for y in (.448,.598):washer((0,y,.078),.003,.005,NUT)
        for j in range(7):plate((0,.52+.009*(j-3),.079),(.043,.003,.004),BLACK)

def frame():
    if not s.lod:
        box((0,1.88,0),(2.37,.81,.136),NAVY)
        box((0,1.88,.074),(2.282,.722,.016),VINYL)
        return
    stamp((0,1.88,0),[(-.061,2.333,.777,.038,RIM),(-.053,2.369,.809,.043,EDGE),
        (-.039,2.369,.809,.043,RIM),(.01,2.369,.809,.043,NAVY),(.016,2.36,.802,.038,BLACK),
        (.026,2.369,.81,.042,EDGE),(.069,2.369,.81,.042,NAVY),(.084,2.36,.801,.039,RIM),
        (.089,2.344,.788,.031,EDGE),(.089,2.316,.756,.025,NAVY),(.084,2.303,.742,.02,ZINC),
        (.078,2.289,.728,.017,BLACK)])
    stamp((0,1.88,0),[(.079,2.292,.732,.015,BLACK),(.082,2.286,.726,.014,VINYL)])
    for sign in (-1.,1.):
        y=1.88+sign*.273
        plate((0,y,-.076),(2.239,.054,.034),RIM,.005)
        for x in (-.908,0.,.908):
            plate((x,y,-.099),(.105,.081,.025),EDGE,.004)
            if s.lod==2:
                for side in [-1.,1.]:
                    washer((x+side*.034,y,-.111),-.011,.012,CAP,'z',6)
        plate((sign*.908,1.88,-.076),(.063,.683,.035),NAVY,.005)
        if s.lod==2:
            for x in [-1.103,-.598,-.216,.216,.598,1.103]:
                washer((x,1.88+sign*.381,.089),.004,.0079,CAP)
                plate((x,1.88+sign*.381,.0931),(.009,.0014,.0007),BLACK)
            for k in range(2):
                y=1.646+k*.466
                plate((sign*1.174,y,.002),(.032,.093,.087),RIM,.004)
                post((sign*1.179,y-.056,.016),(sign*1.179,y+.056,.016),.014,ZINC,10)
    if s.lod==2:
        for i in range(-6,7):
            if i:plate((i*.129,1.88,-.065),(.038,.472,.017),RIM,.004)
        plate((-.322,1.815,-.104),(.243,.31,.083),NAVY,.008)
        plate((-.322,1.815,-.146),(.207,.263,.012),GRILLE,.005)
        for x in (-.411,-.233):
            for y in [1.701,1.923]:washer((x,y,-.152),-.005,.009,ZINC)
        for side in [-1.,1.]:
            path=[(-.322+.036*side,1.925,-.121),(-.322+.036*side,2.04,-.121),
                  (-.304+.036*side,2.074,-.121),(.697*side,2.074,-.121),
                  (.72*side,2.099,-.121),(.72*side,2.239,-.111)]
            for a,b in zip(path,path[1:]):post(a,b,.008,BLACK,7)

def light(x):
    if not s.lod:
        box((x,2.314,.118),(.224,.078,.322),RIM)
        box((x,2.272,.193),(.172,.015,.108),BULB)
        return
    plate((x,2.246,-.074),(.135,.114,.047),RIM,.006)
    plate((x,2.303,.056),(.047,.043,.304),RIM,.009)
    plate((x,2.302,-.064),(.047,.131,.058),NAVY,.008)
    # Keep both mounting ears tangent to the pivot, even at medium range.
    plate((x,2.318,.201),(.23,.058,.144),NAVY,.011)
    plate((x,2.288,.201),(.222,.009,.14),ZINC,.004)
    plate((x,2.28,.201),(.217,.012,.136),BLACK,.004)
    plate((x,2.271,.201),(.193,.014,.115),BULB,.004)
    for side in [-1,1]:
        plate((x+.118*side,2.315,.154),(.011,.049,.105),RIM,.005)
        if s.lod==2:
            washer((x+side*.123,2.316,.187),side*.012,.016,CAP,'x',6)
            washer((x+side*.046,2.222,-.098),-.009,.012,NUT,'z',6)
    if s.lod==2:
        for i in range(11):plate((x+(i-5)*.017,2.351,.201),(.008,.018,.117),RIM,.003)
        plate((x,2.301,.274),(.228,.068,.012),RIM,.005)
        for j in range(-3,4):plate((x+j*.026,2.264,.201),(.003,.004,.113),NUT)
        plate((x,2.264,.201),(.19,.004,.003),NUT)

if __name__=='__main__':
    for i in range(3):
        casting.lod=site.detail=s.lod=i
        begin()
        pole()
        frame()
        for x in (-.72,.72):light(x)
        obj=casting.finish('Board',(0,0,0))
        obj['distance_level']=i
    casting.save('Street Advertising',3)
