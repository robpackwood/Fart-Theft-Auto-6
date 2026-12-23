"""Practical sounds for The Draft. Sources are the game library and
these original synth patches. Kept dry for reuse at different pitches.
"""
import math
import re
from functools import lru_cache

import numpy as np
import soundfile as sf
from scipy.signal import sosfilt, butter, resample_poly
from voice import ROOT, level

SR = 24000
TAU = math.tau
rng = np.random.default_rng(973)


def axis(seconds):
    return np.arange(round(seconds*SR))/SR


def blank(seconds):
    return np.zeros(len(axis(seconds)))


def wave(freq):
    return np.sin(np.cumsum(freq)*TAU/SR)


def mix(x, time, y, gain=1.):
    start = round(time*SR)
    n = min(len(x)-start, len(y))
    if n>0:
        x[start:start+n] += y[:n]*gain


def fade(t, attack=.01, release=.07):
    a = np.clip(t/attack,0.,1.)
    b = np.clip((t[-1]-t)/release,0.,1.)
    return a*b


def noise(t, low, high):
    f = butter(2,[low,high],fs=SR,btype='band',output='sos')
    return level(sosfilt(f,rng.normal(size=len(t))),1.)


def hit(freq, seconds=.25, bright=.171, bend=0., attack=.001):
    t = axis(seconds)
    f = freq*(1.+bend*np.exp(-t*96))
    a = wave(f)+bright*wave(f*2.741)+.27*bright*wave(f*4.254)
    return a*np.exp(-t*4.7/seconds)*fade(t,attack,.014)


def clip(name):
    x, rate = sf.read(ROOT/'assets'/name)
    if x.ndim==2:
        x=x.mean(axis=1)
    return resample_poly(x,SR,rate) if rate!=SR else x


@lru_cache(maxsize=1)
def cut_bank():
    tape, rate = sf.read(ROOT/'assets/raspberries.wav')
    if tape.ndim==2:
        tape=tape.mean(axis=1)
    cuts = re.findall(r'&"([^"]+)": Vector2i\((\d+), (\d+)\)', (ROOT/'scripts/raspberry_bank.gd').read_text())
    return {key:resample_poly(tape[int(a):int(a)+int(b)],SR,rate) for key,a,b in cuts}


def applause(duration, density=51):
    track = blank(duration)
    for _ in range(round(duration*density)):
        t = axis(.103)
        p = noise(t,720.,4270.)+.684*noise(t,1159.,1836.)
        p *= np.exp(-t*rng.uniform(48.,148.))*fade(t,.00041,.012)
        mix(track,rng.uniform(0.,duration),p,rng.uniform(.2,.82))
    return track*fade(axis(duration),.057,.273)


def crowd(duration, cheer=False, groan=False):
    t = axis(duration)
    rise = np.sin(np.pi*t/duration)**.5
    x = noise(t,148.,618.)*.681+noise(t,900.,3401.)*.211
    for _ in range(34):
        hz = rng.uniform(161.,479.)
        pitch = hz*(1.+(.296 if cheer else -.334 if groan else .07)*rise)
        fluct = np.sin(t*rng.uniform(3.,24.)+rng.uniform(.0,6.1))
        x += .114*wave(pitch*(1.+.043*fluct))*(1.+fluct)
    if cheer or groan:
        x *= np.clip(t*6.,0.,1.)*np.exp(-t*.579)
    return x*fade(t,.088,.375)


def tonewheel(notes, spacing, length):
    result = blank(length)
    for i,n in enumerate(notes):
        t = axis(spacing*2.21)
        f = 440.*2.**((n-69.)/12.)
        v = f*(1.-.196*np.exp(-t*87.)+.009*np.sin(t*36.))
        signal = wave(v)+.482*wave(v*2.)+.172*wave(v*3.)
        synth = np.tanh(signal*1.41)*fade(t,.016,t[-1]*.724)
        mix(result,.011+spacing*i,synth,.972)
        mix(result,.018+spacing*i,hit(f*.5,t[-1]*1.2),.57)
    return result


def effect(name):
    if name in cut_bank():
        return cut_bank()[name]
    if name=='win':
        return tonewheel([63,70,75,74,75],.113,1.068)
    if name=='tune':
        return tonewheel([55,60,64,67,72,67,64,67],.277,2.793)
    if name=='bell':
        x = blank(.721)
        for f,dt,bright in [(1189.,0.,.124),(931.,.161,.071)]:
            mix(x,dt,hit(f,.51,bright,.025))
        return x
    if name=='swing':
        t=axis(.673)
        p=noise(t,98,1680)
        x=.163*wave(446.+np.cos(13.*t)*251.)+.083*p
        for i in range(2):
            mix(x,.047+.326*i,hit(124.,.284,.521,.83),1.451)
        return x*fade(t,.014,.111)
    if name=='ferry':
        x=clip('harbor-1.wav')
        mix(x,0.,clip('breakers.wav'),.286)
        return x
    if name=='desk':
        x=blank(.881)
        mix(x,.0,cut_bank()['question'])
        mix(x,.133,hit(83,.173,.51,.72),.473)
        for i in range(6):
            mix(x,.151+.049*i,hit(924+i*141,.116,.531),.094)
            mix(x,.166+.049*i,hit(291,.064,.182),.125)
        return x
    if name=='squawk':
        t=axis(.291)
        f=883*(1.04+.64*np.sin(t*10.133)+.071*np.sin(93.*t))
        return np.tanh(4.*(wave(f)+.73*wave(f*1.372)+.414*wave(2.*f)+.114*noise(t,425,2406)))*fade(t,.021,.129)
    if name=='brakes':
        t=axis(1.54)
        f=628.*(1.43-.5*t+.03*np.sin(t*41.))
        return (.23*wave(f)+.102*wave(f*2.071)+noise(t,220.,1902.)*.151+noise(t,56.,87.)*.38)*fade(t,.369,.71)
    if name=='coughing':
        x=blank(.669)
        for start,scale in [(.012,1.),(.318,.821)]:
            t=axis(.314)
            pitch=(136.+103.*np.exp(-t*15.)+7.*np.cos(t*55.))*scale
            v=np.tanh(4.*wave(pitch))
            throat=noise(t,174,558)*.9+noise(t,621,1160)*.57+noise(t,1443,4146)*.39
            air=noise(t,684,5507)*.39*np.exp(-t*19.)
            y=(throat*(.8+.4*v)+.494*v)*np.exp(-t*12.)+air
            mix(x,start,y*fade(t,.016,.131),scale)
        return x
    if name=='cheer':
        return crowd(2.34,cheer=True)+.56*applause(2.34,132)
    if name=='groan':
        return crowd(2.1,groan=True)
    if name=='crowd':
        x=crowd(2.33)
        for i,v in enumerate(['vinyl','zipper','apology','cough','snore']):
            mix(x,.264*i,cut_bank()[v],.596)
        return x
    if name=='golf':
        return applause(1.831,73)
    if name=='door':
        return clip('odd_jobs/latch.ogg')
    if name=='water':
        return clip('odd_jobs/paddle3.ogg')
    if name in ('bubbles','breaker'):
        return clip('odd_jobs/'+name+'.ogg')
    if name=='peep':
        t=axis(.351)
        return (wave(2188+53.*np.sin(143*t))+wave(2261+68.*np.cos(t*113)))*fade(t,.019,.14)
    if name=='putt':
        x=blank(.673)
        for t,f in [(.021,1192),(.178,534),(.241,466),(.353,407),(.421,244)]:
            mix(x,t,hit(f,.156,.53,.25),1.-t*1.57)
        return x
    if name=='chimes':
        x=blank(1.27)
        for i,n in enumerate([79,83,88,74,81,88,79]):
            f=440.*2.**((n-69)/12)
            mix(x,.071*i+.03*math.cos(i),hit(f,.982,.412),.32)
        mix(x,.034,cut_bank()['pip'],.486)
        return x
    if name=='gavel':
        x=blank(.624)
        for t in [.0,.246]:
            mix(x,t,hit(192,.376,.328,.191))
            mix(x,t+.012,hit(1583,.135,.31,.149),.428)
        return x
    if name=='cricket':
        x=blank(1.191)
        for i in range(3):
            for j in range(4):
                mix(x,.007+i*.312+j*.047,hit(3710.+111*j,.059,.15,.013,.004),.425)
        return x
    if name=='thunder':
        t=axis(2.201)
        return (noise(t,38,103)+.318*noise(t,141,187))*np.exp(-t*1.293)*fade(t,.147,.431)
    if name=='slicer':
        t=axis(1.228)
        rate=93.+27.*np.sin(2.07*t)
        pulse=np.sin(9.07*t)
        hiss=noise(t,773,3160)*.17
        x=.284*wave(rate)+.156*wave(rate*2.102)+hiss
        mix(x,.012,hit(268.,.231,.126,.127),.691)
        x*=fade(t,.036,.267)*(.56+.42*pulse)
        mix(x,.231,cut_bank()['elevator'],1.11)
        return x
    if name=='fan':
        t=axis(1.088)
        f=53.+45.*np.sin(t*.89)
        return (.079*wave(f*2.)+.391*noise(t,131,578)*(.62+.29*wave(f)))*fade(t,.367,.229)
    if name in ('wrap','linen','rip'):
        t=axis(.788)
        k={'wrap':4491,'linen':2392,'rip':5966}[name]
        p=noise(t,301,k)
        x=p*(.41+.297*np.sin(t*23.)+.11*np.sin(291*t))
        if name=='rip':
            for i in range(49):
                mix(x,.007+i*.009,hit(101.+i*18,.028,.639,.483),1.44)
        return x*fade(t,.101,.249)
    raise KeyError(name)
