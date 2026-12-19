"""Gas City, 97.3 The Draft. Original 32-bar instrumental for the live desk.
Run from the project root with Python, NumPy, SciPy and soundfile installed.
The chart, control lights and replay follow this 125 BPM session clock.
"""
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, lfilter
from math import pi, sqrt, sin, cos
SR = 48000
BEAT = .48
BAR = 4 * BEAT
N = int(SR*BAR*32)
R = np.random.default_rng(973)
TAU = pi * 2
out = Path(__file__).resolve().parent.parent / 'assets' / 'studio'
out.mkdir(parents=True,exist_ok=True)
drums, keys, low, room, fills = (np.zeros((N,2)) for _ in range(5))

def clock(seconds):
    return np.arange(round(SR*seconds))/SR

def hz(midi):
    return 440*2**((midi-69)/12)

def band(x, lo, hi):
    return sosfilt(butter(2,[lo,hi],btype='band',fs=SR,output='sos'),x,axis=0)

def fade(t,a,b):
    w = np.clip((t-a)/(b-a),0,1)
    return w*w*(3-2*w)

def put(tape,beat,sig,gain,pan=0.,send=0.,lateness=0.):
    start = round((BEAT*beat + lateness)*SR)
    end = start+len(sig)
    a,b = max(0,start),min(end,N)
    if b<=a:return
    chunk = sig[a-start:b-start,None]*gain * np.array([cos(pi*.25*(1+pan)),sin(pi*.25*(1+pan))])
    tape[a:b] += chunk
    if send>0:room[a:b] += chunk*send

def attack(t,rate):
    return 1.-np.exp(-rate*t)

def kick(b,s=1.):
    t=clock(.56)
    # A pitched head with a felt transient and a muted lower shell.
    ph=TAU*(49.2*t-1.25*t*t+2.55*attack(t,55)+.31*attack(t,262))
    skin=np.sin(ph)*np.exp(-t*8.65)+.12*np.sin(1.94*ph)*np.exp(-t*31)
    tick=.43*band(R.normal(size=len(t)),966,4910)*np.exp(-t*292)
    put(drums,b,np.tanh(1.67*skin+tick)*attack(t,2800)*fade(t,.53,.42),.83*s)

def snare(b,s=1.):
    t=clock(.39)
    sn=np.sin(TAU*(186.*t+.54*attack(t,48)))+.48*np.sin(TAU*326*t)
    wire=band(R.normal(size=len(t)),1960,10500)
    shell=band(R.normal(size=len(t)),510,1740)
    x=.55*sn*np.exp(-24*t)+.55*shell*np.exp(-16*t)+.66*wire*np.exp(-21*t)
    put(drums,b,np.tanh(1.45*x)*attack(t,2700),.75*s,.046,.41,lateness=.008)
    if s>.5:
        for i,delay in enumerate([-.005,.006,.015,.027]):
            slap=band(R.normal(size=len(t)),890+80*i,4700)
            e=np.exp(-t*(14 if i==3 else 125.))
            put(drums,b,slap*e,.42*s,-.51 if i%2 else .62,.47,lateness=delay)

def hat(b,s=1.,open_=False):
    t=clock(.39 if open_ else .108)
    wire=band(R.normal(size=len(t)),7010,17300)
    bell=.0
    for f in [3221,4813,5731,8577]:
        bell+=np.sin(TAU*f*t+1.48*np.sin(TAU*t*1497))
    x=wire+.077*bell
    e=np.exp(-t*(13. if open_ else 61.))*attack(t,2100)
    put(drums,b,x*e,.219*s,-.31,.24,lateness=R.uniform(-.002,.004))

def tom(b,pitch=69,pan=.0,gain=.7):
    t=clock(.44)
    ph=TAU*(pitch*t+.75*attack(t,43))
    ring=np.sin(ph)*np.exp(-10*t)+.42*np.sin(ph*1.68)*np.exp(-21*t)
    slap=band(R.normal(size=len(t)),1690,5800)*np.exp(-113*t)
    put(drums,b,(ring+slap)*attack(t,2010),gain,pan,.35)

def crash(b,gain=.31):
    t=clock(1.91)
    for p in [-.61,.67]:
        x=band(R.normal(size=len(t)),3910,14100)
        x+=np.sin(TAU*6114*t)*np.sin(TAU*2591*t)*.09
        put(fills,b,x*attack(t,350)*np.exp(-t*2.47)*fade(t,1.90,1.46),gain,p,.28)

def bass(b,n,length,level=1.,slide=.0):
    t=clock(length*BEAT+.056)
    f=hz(n)
    ph=TAU*(f*t+.05*attack(t,95)+slide*.012*f*(t/.012-attack(t,1/.012)))
    pluck=.61*np.sin(2*ph+.28)+.42*np.sin(3*ph+.78)+.17*np.sin(4*ph)+.25*np.sin(6*ph+.2)
    a=np.sin(ph)+pluck*(.14+.71*np.exp(-12*t))+.047*np.sin(ph*5.996)
    x=np.tanh(a*1.45)*np.exp(-1.67*t)
    e=attack(t,751)*fade(t,length*BEAT+.053,length*BEAT-.007)
    grit=band(R.normal(size=len(t)),920,5700)*np.exp(-164*t)*.22
    put(low,b,(x+grit)*e,.67*level)

def tine(b,n,length,level,pan):
    f=hz(n)*R.uniform(.9991,1.0009)
    t=clock(length*BEAT+.18)
    bell=np.sin(TAU*f*3.5*t)*np.exp(-7.1*t)
    ph=TAU*f*t+.37*bell+.041*np.sin(TAU*4.6*t)
    x=np.sin(ph)+.34*np.sin(2*ph+.5)*np.exp(-6*t)+.22*bell
    e=attack(t,371)*np.exp(-t*3.43)*fade(t,length*BEAT+.17,length*BEAT)
    put(keys,b,x*e,level,pan,.47,lateness=R.uniform(.002,.018))

def brass(b,n,length,level,pan):
    t=clock(length*BEAT+.096)
    root=hz(n)
    ph=TAU*(t*root-.0046*root*attack(t,56)+.09*np.sin(TAU*t*5.2)*fade(t,.14,.27))
    x=np.sin(ph)+.28*np.sin(ph*2.)
    for k in range(3,13):
        x+=.82*np.sin(ph*k+float(k))*(.31+.69*np.exp(-t*6.8))/(k**.81)
    e=attack(t,85)*(.78+.22*np.exp(-10*t))*fade(t,length*BEAT+.091,length*BEAT-.027)
    put(fills,b,x*e,level,pan,.53,lateness=R.uniform(-.004,.005))

def cluck(b,n,length,gain,pan):
    t=clock(length*BEAT+.045)
    ph=TAU*hz(n)*(t+.00024*np.sin(17.*t))
    e=fade(t,length*BEAT+.044,length*BEAT-.007)*attack(t,900)
    resonator=3.41*np.sin(ph*2)*np.exp(-18.7*t)+.38*np.sin(3*ph)
    x=np.sin(ph+resonator)*np.exp(-7.*t)+.23*np.sin(2*ph)
    put(keys,b,x*e,gain,pan,.2,lateness=.007)

def swell(b):
    t=clock(BAR)
    white=band(R.normal(size=len(t)),2850,14110)*fade(t,.0,BAR)**2*np.exp((t-BAR)*3.)
    put(fills,b,white,.31,.22,.38)

def groove(bar):
    b=bar*4
    first=bar==0
    heavy=10<=bar<18 or 22<=bar<26 or bar>=28
    solo=26<=bar<28
    rise=bar in [1,9,17,25,29]
    back=18<=bar<22
    if bar==31:
        crash(b,.19)
        kick(b)
        bass(b,33,2.23)
        for j,n in enumerate([57,60,64,67,71]):
            tine(b,n,2.51,.19,j*.31-.7)
            brass(b,n,1.5,.118,j*.41-.8)
        return
    if bar in [2,10,22,28]:crash(b,.16)
    if rise:swell(b)
    # The offbeats swing slightly, leaving the quantised taps unshifted.
    for i in range(8):
        when=b+i*.5
        if (not solo and not back) or i%2==0:
            hat(when,[.66,.94,.51,.81][i%4],i==7 and bar%2==0 and not rise)
        if heavy and i%3==0:hat(when+.278,.42)
    for tick in ([0,2] if solo or first else ([0,.75,2,2.5,3.75] if heavy else [0,1.5,2.5])):
        if not rise or tick<3.:kick(b+tick,.92 if tick%1==0 else .68)
    for tick in [1,3]:snare(b+tick,.63 if back or solo else .94)
    if bar%2==1 and not rise:snare(b+2.77,.23)
    if rise:
        for j,f in enumerate([176.,153.,117.,87.]):
            tom(b+3+j*.25,f,-.46+.28*j,.34+j*.08)
    if first:
        for beat in range(4):cluck(b+beat,76,.17,.23,0.)
        return
    # A minor ninth, D13, F major seventh, E altered.
    step=([0,1,0,3,0,1,2,3][(bar-2)%8] if bar<26 else [0,1,0,1,3][bar-26])
    if bar==1:step=3
    root=[33,38,29,28][step]
    chord=[[55,60,64,71],[54,60,64,69],[53,57,60,64],[56,59,62,67]][step]
    if solo or back:
        bass(b,root,.79)
        bass(b+1.53,root+12,.37,.65)
        bass(b+2.5,root+7,.72,.91)
    else:
        for tick,add,duration,dyn in [(0,0,.66,.95),(.75,12,.23,.72),(1.52,7,.31,.83),(2.,0,.42,.95),(2.75,10 if step!=2 else 12,.22,.55),(3.26,12,.31,.71),(3.75,7,.18,.51)]:
            if not rise or tick<2.9:bass(b+tick,root+add,duration,dyn)
    for tick,length,gain in ([(.012,2.5,.137)] if solo or back else [(.015,.43,.173),(1.27,.24,.13),(2.52,.84,.146)]):
        for j,n in enumerate(chord):tine(b+tick,n,length,gain,j*.39-.58)
    if not solo and not back:
        for i,tick in enumerate([.51,1.76,2.25,3.55]):
            if rise and tick>3:continue
            cluck(b+tick,chord[(bar+i)%4]+(12 if i==1 else 0),.27,.153+.008*i,.47 if i%2 else -.57)
    if (bar-2)%4==3 or bar in [2,10,22,28,30]:
        for tick,length,n in [(0,.22,0),(.74,.26,1),(1.,.42,0)]:
            if bar==30:tick+=1.
            for j,note in enumerate(chord[1:]):
                brass(b+tick,note+(2 if n else 0),length,.101,-.36+j*.36)

for bar in range(32):groove(bar)
t=clock(.94)
for channel in range(2):
    ir=R.normal(0.,1.,len(t))*np.exp(-6.81*t)*fade(t,.018,.022)
    ir=band(ir,370,7100)
    ir/=np.sqrt((ir**2).sum())
    ir[int(SR*(.043+.019*channel))]+=.42
    room[:,channel]=fftconvolve(room[:,channel],ir)[:N]
mix=.89*drums+.79*low+keys+fills+.32*room
mix=sosfilt(butter(2,31,btype='highpass',fs=SR,output='sos'),mix,axis=0)
mix=.92*np.tanh(mix*1.04)
mix[-SR:] *= fade(clock(1.),.91,.06)[:,None]
print(round(10*np.log10(np.mean(mix**2)),2),'dB stereo RMS')
def write(where,audio):
    # Chunked writes avoid large temporary interleaving buffers on Windows.
    with sf.SoundFile(where,'w',SR,2,format='OGG',subtype='VORBIS',compression_level=.50) as file:
        for i in range(0,len(audio),4096):file.write(audio[i:i+4096])
    if sf.info(where).frames!=len(audio):raise ValueError(where)
write(out/'dead-air.ogg',mix)
print('Saved',len(mix)/SR,'seconds')

# Three live cue pads. Keep their attacks short. The first sound is a
# fluttering pair of reeds that gradually lose their seal.
def puff(semitone,index):
    t=clock(.438)
    f=hz(45+semitone)
    seed=R.normal(size=len(t))
    turbulent=lfilter([.09],[1.,-.91],seed)
    flutter=np.sin(TAU*(t*19.+np.sin(t*37.)*.12))
    form=1.+(.76-.14*index)*np.exp(-t*67.)-.25*fade(t,.23,.38)+.052*flutter+.13*turbulent
    form+=.12*np.sin(t*21.)*np.exp(-7*t)
    if index==1:form*=.71+.42*fade(t,.13,.24)+.11*flutter
    if index==2:form*=1.+.48*fade(t,.19,.36)+.25*fade(t,.19,.15)
    if index==3:form*=.35+1.5*fade(t,.0,.17)+.08*flutter
    ph=TAU*np.cumsum(f*form)/SR
    seal=np.tanh((np.sin(ph)+.36*np.sin(2*ph))*3.)
    opening=.5+.5*np.sin(ph+.7)
    buzz=np.sin(ph*3.01)*.33+.19*np.sin(ph*4.01)
    gargle=1.19*opening*band(seed,270,2110)
    hiss=.073*opening*band(seed,1300,6500)
    # One hiccup and a brief, valiant attempt at a second note.
    flutter_amp=.77+.18*np.sin(TAU*t*23.+np.sin(t*80.))+.1*np.sin(TAU*t*51.)
    stop=fade(t,.397,.12)*.89+.42*fade(t,.283,.31)*fade(t,.425,.335)
    # Staccato, two-step, and rubber squeaker responses.
    if index==1:stop=(.65+.33*flutter)*fade(t,.41,.26)
    if index==2:stop=fade(t,.136,.081)+.88*fade(t,.182,.212)*fade(t,.42,.258)
    if index==3:stop=fade(t,.328,.203)
    shape=attack(t,581)*flutter_amp*stop
    signal=band(.83*seal+buzz+gargle+hiss,86,1960)
    return signal*shape

def taxi(semitone,index):
    t=clock(.365)
    f=hz(65+semitone)
    x=0.
    for h in [1.,1.258,1.003]:
        ph=TAU*h*f*(t-.0025*attack(t,171))+.084*np.sin(t*53.)
        x+=.82*np.sin(ph)+.46*np.sin(2*ph)+.58*np.sin(3*ph+.38)+.22*np.sin(5*ph)
    valve=fade(t,.322,.199) if index!=1 else (fade(t,.131,.074)+.71*fade(t,.14,.164)*fade(t,.34,.246))
    return .58*np.tanh(x*.58)*attack(t,267)*valve

def meter(semitone,index):
    t=clock(.411)
    coin=hz(76+semitone)
    x=np.sin(TAU*t*coin)*np.exp(-t*7)+.27*np.sin(TAU*t*coin*2.01)*np.exp(-t*20)
    x+=np.sin(TAU*t*coin*1.5)*fade(t,.06,.07)*np.exp(-np.maximum(t-.067,.0)*13.)
    clink=band(R.normal(size=len(t)),2310,6403)*np.exp(-np.maximum(.0,t-.016)*68.)
    return (.49*clink+x)*attack(t,1105)*fade(t,.4,.31)

pads=[]
for key,fn,notes in [('toot',puff,[0,-2,3,7]),('honk',taxi,[-1,-5,2,-8]),('bill',meter,[0,3,5,8])]:
    for i,n in enumerate(notes):
        x=fn(n,i)
        core=np.sqrt(np.mean(x[:int(SR*.2)]**2))
        x=np.tanh(x*(.32/core))
        sig=np.stack([x,np.roll(x,7)],axis=1)
        sig[-16:]=0.
        write(out/(key+str(i)+'.ogg'),sig)
        pads.append(sig)
