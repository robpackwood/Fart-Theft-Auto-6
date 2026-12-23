"""Original close foley for Breezy Pines and the North Pier.
Render at 48 kHz then low-pass for the 24 kHz Vorbis game assets.
"""
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt, fftconvolve
from math import tau

OUT = Path(__file__).resolve().parents[2]/'assets/odd_jobs'
OUT.mkdir(parents=True, exist_ok=True)
SR = 48000
rng = np.random.default_rng(3195)


def axis(length):
    return np.arange(round(length*SR))/SR


def smooth(t, lo, hi):
    v = np.clip((t-lo)/(hi-lo), 0., 1.)
    return v*v*(3.-2.*v)


def tone(frequency):
    return np.sin(tau/SR*np.cumsum(frequency))


def noise(t, lo, hi):
    sig = rng.normal(size=len(t))
    y = sosfilt(butter(2,[lo,hi],btype='band',fs=SR,output='sos'), sig)
    return y/max(.0001, np.std(y))


def hit(f, duration, body=.15, attack=.0015, drift=0.):
    t = axis(duration*1.77)
    mode = tone(f*(1+drift*np.exp(-t*62.)))
    mode += body*tone(f*2.697*(1+drift*np.exp(-t*164.)))
    mode += body*.45*tone(f*4.229+0.*t)
    return mode*np.exp(-t/duration*4.)*smooth(t,0,attack)


def tape(length):
    return np.zeros(len(axis(length)))


def cue(track, when, effect, level=1.):
    start = round(SR*when)
    count = min(len(effect), len(track)-start)
    if count>0:
        track[start:start+count] += effect[:count]*level


def save(key, track, loudness=.157, room=.0):
    if room>0.:
        t = axis(.36)
        pulse = noise(t, 210, 4700)*np.exp(-t*17.)*smooth(t, .007, .012)
        pulse /= np.linalg.norm(pulse)
        pulse[0] += 1./room
        track = fftconvolve(track, pulse)*room
    x = resample_poly(track, 1, 2)
    x *= loudness/np.sqrt(np.mean(x*x))
    x[:37] *= np.linspace(0.,1.,37)
    x[-271:] *= np.linspace(1.,0.,271)
    x = .897*np.tanh(x)
    assert np.isfinite(x).all()
    sf.write(OUT/(key+'.ogg'), x, SR//2, subtype='VORBIS')


def burglary():
    latch = tape(.77)
    for a,f,g in [(.013,1771,.29),(.028,794,.42),(.062,417,.34),(.248,119,.98),
                  (.254,277,.67),(.265,904,.18),(.315,226,.28),(.348,349,.13)]:
        cue(latch, a, hit(f, .165 if f>800 else .294, .38, .00053,.213), g)
    t = axis(.339)
    cue(latch, .035, noise(t, 246, 1680)*np.sin(np.pi*t/.339)**4, .159)
    save('latch', latch, .124, .273)
    jar = tape(.69)
    for i in range(12):
        t0 = .016+.013*i+.0017*i*i
        cue(jar,t0,hit(rng.choice([1036,1690,2111,2249])*(1+rng.uniform(-.013,.012)),.191,.53),rng.uniform(.1,.36))
        cue(jar,t0,hit(143,.108,.23,.0007,.31),.485)
    cue(jar,.288,hit(681,.312),.294)
    save('coins',jar,.106,.214)
    roll = tape(.721)
    for i in range(7):
        t = axis(.169)
        p = smooth(t,0,.033)*smooth(t,.169,.032)
        x = noise(t,1060,6120)*p+noise(t,443,940)*p**3
        cue(roll,.026+i*.048,x,rng.uniform(.53,.98))
    cue(roll,.351,hit(283,.113,.26,.0001,2.9),1.46)
    save('notes',roll,.123,.131)
    spring = tape(.823)
    for i in range(8):
        cue(spring,.047*i,hit(577+27*i,.068,.73,.0006,.9),.41)
    t = axis(.378)
    cue(spring,.269,tone(431.+np.exp(-t*5.)*198.*np.sin(42*t))*np.exp(-7.*t),.41)
    save('spring',spring,.113,.218)
    # Bellows-driven cuckoo, two uneven reeds with an audible valve.
    clock = tape(1.297)
    for i,f in enumerate([1010.,802.]):
        start = [.064,.359][i]
        t = axis(.243+.14*i)
        pressure = smooth(t,0.,.023)*smooth(t,t[-1],t[-1]-.11)
        air = noise(t,1324.,4903.)
        reed = f*(.898+.093*pressure+.006*np.sin(63*t)+.001*air)
        x = (tone(reed)+.142*tone(reed*2.003)+.061*tone(reed*3.02))*pressure
        x += air*.031*pressure**.36
        cue(clock,start,x,.258)
        cue(clock,start-.026,hit(231,.113,.62),.76)
        cue(clock,start+len(t)/SR-.043,hit(366,.068,.49),.62)
    cue(clock,.827,hit(131,.135,.29,.00027,.89),1.29)
    save('cuckoo',clock,.1,.193)
    t = axis(.81)
    saliva = noise(t, 15, 51)
    low = 79.+np.sin(t*18.5)*17.+saliva*12.
    throat = .58*tone(low)+.26*tone(low*2.114)+.114*noise(t,105,770)
    gulp = smooth(t,0.,.093)*smooth(t,.789,.39)*(.62+.31*np.sin(t*31.))
    save('growl',throat*gulp,.143)
    tension = tape(.481)
    for i in range(3):
        cue(tension,.063*i,hit([392,587,698][i],.32,.32,.006),.36)
    save('tension',tension,.104,.123)
    sting = tape(1.21)
    for i,n in enumerate([65,63,62,58]):
        t = axis(.167 if i<3 else .597)
        f = 440.*2**((n-69)/12)
        bend = f*(1.-smooth(t,.29,.61)*.214+.011*np.sin(31*t))
        w = tone(bend)+tone(bend*.5)*.371+tone(bend*2.)*.388+.277*tone(bend*3.)
        x = np.tanh(w*1.26)*smooth(t,.0,.026)*smooth(t,t[-1],t[-1]-.068)
        cue(sting,i*.142,x,.43)
    save('busted',sting,.147,.228)
    spin = tape(1.817)
    t = axis(1.79)
    motor = tone(61.+16.*t+1.8*np.sin(t*16.))
    body = .19*noise(t,116.,573.)+.21*noise(t,1500.,2600.)+.494*motor
    cue(spin,.01,body*(.64+.276*np.sin(24*t))*smooth(t,.0,.162)*smooth(t,1.79,1.41))
    for j in range(12):
        cue(spin,.107+j*.143,hit(115.+22*(j%2),.146,.41,.003,.42),.84)
        cue(spin,.142+j*.143,hit(649.,.07,.6,.001,.65),.141)
    save('spin',spin,.159,.156)
    # Television quiz show. Ding, studio applause and an answer sting.
    audience = tape(1.667)
    for i in range(167):
        t = axis(.119)
        clap = (noise(t,740,3543)+.63*noise(t,1760,7271))*np.exp(-t*rng.uniform(52,118))
        cue(audience, rng.uniform(.23,1.437), clap, rng.uniform(.009,.071))
    for i in range(2):
        cue(audience,.018+.167*i,hit(1641,.613,.19),.38)
        cue(audience,.019+.167*i,hit(1196,.382,.11),.324)
    for i,n in enumerate([60,64,67,72]):
        cue(audience,.356+.123*i,hit(440.*2**((n-69)/12),.49,.23,.01),.142)
    save('quiz',audience,.118,.32)


def water(length, count, force, pitch):
    t = axis(length)
    s = t/length
    rush = .39*noise(t,78,641)+.235*noise(t,669,2995)+.162*noise(t,2811,7642)
    x = rush*smooth(s,0,.083)*np.exp(-5.*s)*(1+.18*np.sin(81*t))
    x += .221*noise(t,1180,4788)*smooth(s,.023,.179)*smooth(s,1.,.158)
    for j in range(count):
        f = np.exp(rng.uniform(np.log(172.),np.log(5200.)))*pitch
        sample = axis(min(.162,47./f))
        size = sample[-1]
        decay = rng.uniform(.9,1.29)
        ring = tone(f*(1.+decay*sample*1.775))
        drop = ring * np.exp(-5.2*decay*sample/size) * smooth(sample,0,.0009)
        when = length*rng.beta(1.34,3.14)
        cue(x,when,drop,force*rng.uniform(.018,.33)*min(1.,770./f))
    return x


def channel():
    global rng
    rng = np.random.default_rng(60724)
    for j in range(4):
        length = .681+j*.034
        t = axis(length)
        pull = water(length,103+j*17,1.386,.851+j*.05)
        pull *= .15+smooth(t,.018,.119)
        pull = sosfilt(butter(2,2867.,fs=SR,output='sos'),pull)
        wash = noise(t,262.,1287.)*.16+noise(t,712.,7012.)*.057
        pull += wash*smooth(t,.0,.051)*smooth(t,.397+j*.031,.067)
        cue(pull, .019, hit(97.,.145,.09,.037,.43),.136)
        save('paddle'+str(j),pull,.097)
    save('whitecap',water(.867,348,1.31,.631),.156)
    dive = tape(1.951)
    cue(dive,.0,water(.469,131,1.2,.67),.73)
    x = water(2.621,515,1.74,.462)
    x = sosfilt(butter(2,1465.,fs=SR,output='sos'),x)
    cue(dive,.067,x,.915)
    cue(dive,1.437,water(.512,136,1.27,1.056),.492)
    save('duck',dive,.151)
    jet = tape(1.403)
    for i in range(3):
        cue(jet,.18*i,water(.975,147,2.1,.718+i*.242),1.-.19*i)
    save('bubbles',jet,.161)
    tin = tape(.766)
    for dt,f,amp in [(0.,1813,.721),(.061,624,1.),(.093,2386,.4),(.102,859,.44)]:
        cue(tin,dt,hit(f,.15,.45,.0005,.09),amp)
    t = axis(.51)
    cue(tin,.086,noise(t,2900,8743)*np.exp(-t*8.),.117)
    for j,f in enumerate([739.98,987.77,1479.98]):
        cue(tin,.164+j*.077,hit(f,.371,.056),.401)
    save('opener',tin,.113,.156)
    for j in range(2):
        # Short upward whistles and a train of echolocation clicks.
        x = tape(1.138)
        for n in range(2):
            t = axis(.362 if n==0 else .494)
            s = t/t[-1]
            a = 1210.+230*j+720*n
            f = a*(1.+.46*np.sin(s*2.87)+.042*np.sin(87*t)-n*.22*s)
            y = tone(f)+.262*tone(f*2.)+.101*tone(f*3.)
            cue(x,.04+.426*n,y*smooth(s,0,.17)*smooth(s,.991,.452),.157 if n else .335)
        for i in range(11):
            cue(x,.265+i*.018,hit(1581,.004,.48,.00031,.76),.469)
        save('whistle'+str(j),x,.056,.175)
    rung = tape(.379)
    for f,a in [(239,.734),(591,.519),(1852,.251),(2493,.072)]:
        cue(rung,.013,hit(f,.166,.371,.0009,.121),a)
    t = axis(.19)
    cue(rung,.017,noise(t,786,2813)*np.exp(-t*27),.128)
    save('rung',rung,.097,.317)


def plant():
    rng = np.random.default_rng(836)
    lever = tape(.582)
    for dt,f,a in [(.011,690,.31),(.038,291,.64),(.093,96,1.),(.101,151,.683),(.129,471,.57),(.158,319,.237)]:
        cue(lever,dt,hit(f,.288,.328,.00071,.334),a)
    t = axis(.265)
    cue(lever,.067,noise(t,770.,4885.)*np.exp(-17.*t),.241)
    save('breaker',lever,.143,.316)
    spin = tape(1.753)
    t = axis(1.732)
    rate = (1.-np.exp(-t*5.97))*(1.-.371*smooth(t,.794,1.687))
    freq = 47.5+rate*119.
    osc = .631*tone(freq)+.31*tone(freq*2.)+.057*tone(freq*8.)
    hum = noise(t,66,417)*(.251+.057*tone(freq*.073))
    drive = smooth(t,0,.426)*smooth(t,1.723,.914)
    cue(spin,.0,(osc+hum+noise(t,997,7956)*.068)*drive)
    for j in range(10):
        cue(spin,.038*j+.088,hit(423+j*18,.06,.16,.00078,.62),.16)
    save('engage',spin,.158,.344)
    for j in range(3):
        x = tape(1.693)
        scale = [[57,64,69,73],[59,66,71,75],[62,69,73,76,81,85]][j]
        for i,n in enumerate(scale):
            f = 440.*2**((n-69)/12)
            cue(x,i*.104,hit(f,.823,.37,.003,.004),.351)
            cue(x,i*.104,hit(f*2,.376,.21,.011,.0),.149)
        cue(x,.052,hit(110.*(2**(j*2./12)),1.16,.112,.016,.02),.283)
        for i in range(14):
            t = axis(.109)
            sine = tone((352.+124*i)*(1+.021*t))
            spark = noise(t,1324,6625)*.231+.367*sine
            cue(x,.181+i*.043,spark*np.exp(-t*76.),rng.uniform(.008,.23))
        save('grid_chime'+str(j),x,.125,.383)
    x = tape(.578)
    cue(x,.0,hit(184,.419,.533,.004,1.78),.421)
    t = axis(.45)
    cue(x,.071,tone(350.*np.exp(-t*3.3))*np.exp(-t*6.),.261)
    save('brownout',x,.133,.222)
    x = tape(.31)
    cue(x,.019,hit(911.,.138,.53,.00087,.13),.491)
    cue(x,.032,hit(1318.,.256,.29,.002,.0),.254)
    save('relay',x,.1,.224)


def ticket():
    # A split flap, the striker being drawn back, and two very close
    # bell modes beating against each other as the brass rings down.
    x=tape(1.274)
    for index in range(5):
        start=.021*index
        cue(x,start,hit(355.+index*131.,.033,.37,.0005,.017),.23)
        t=axis(.049)
        cue(x,start,noise(t,730.,6304.)*np.exp(-t*217.),.094)
    cue(x,.083,hit(261.,.175,.22,.0008,.061),.24)
    for note,level_db in [(1261.,.34),(1264.1,.176),(2755.,.114),(4299.,.057)]:
        cue(x,.103,hit(note,1.127*1262./note,.045,.0008,.0014),level_db)
    save('ticket',x,.117,.173)


def hatch():
    # A pair of peeps with a falling second trill, followed at the end
    # of the line by a far too low, chesty imitation of the player's call.
    t=axis(.367)
    a=2771.+386.*np.sin(29.*t)-t*2900.+131.*np.sin(77.*t)
    x=(tone(a)+.13*tone(a*2.)+.16*noise(t,2313.,4249.))
    first=smooth(t,.006,.029)*(1.-smooth(t,.043,.132))
    second=smooth(t,.16,.187)*(1.-smooth(t,.197,.326))
    save('duckcall', x*(first+second*.73),.093,.138)
    t=axis(.61)
    p=236.+68.*np.sin(28.*t)-t*305.+noise(t,33.,213.)*18.
    growl=tone(p)
    scratch=noise(t,183.,3191.)
    chirr=(np.tanh(growl*4.)+.24*scratch+.33*tone(2*p)+.41*tone(3*p))
    air=.71+.29*tone(27.*np.exp(-t*2.))
    envelope=smooth(t,.009,.036)*(1.-smooth(t,.16,.351))
    sigh=smooth(t,.377,.409)*(1.-smooth(t,.42,.57))
    save('duckwind',(chirr*air)*(envelope+.59*sigh),.169,.157)
    x=tape(.433)
    cue(x,.002,water(.281,17,.66,1.21),.73)
    cue(x,.0,hit(488.,.19,.28,.003,-.72),.54)
    save('duckhop',x,.071,.19)


if __name__=='__main__':
    burglary()
    channel()
    plant()
    ticket()
    hatch()
