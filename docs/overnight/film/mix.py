"""Compose, record and master all audio offline. Sample positions use the picture clock."""
from edit import ROOT,WORK,FF,NAME,PREVIEW,end
import subprocess,sys,re,math
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy import signal,ndimage
from booth import lines,cast
R=48000
rng=np.random.default_rng(445)
n=int(end*R/30)
music,fx,voice=[np.zeros((n,2),np.float32) for i in range(3)]
sub=[]
def read(src,at=0,dur=None):
    path=ROOT/'assets'/src
    if not path.exists():path=WORK/'negatives'/(str(src)+'.avi')
    cmd=[FF,'-loglevel','error','-ss',str(at),'-i',str(path),'-vn']
    if dur:cmd+=['-t',str(dur)]
    data=subprocess.check_output(cmd+['-f','f32le','-ar',str(R),'-ac','2','pipe:1'])
    return np.frombuffer(data,np.float32).reshape(-1,2).copy()
def fade(x,a,b):
    i=min(len(x),max(1,int(a*R)))
    j=min(len(x),max(1,int(b*R)))
    x[:i]*=np.linspace(0,1,i).reshape((i,)+(1,)*(x.ndim-1))
    x[-j:]*=np.linspace(1,0,j).reshape((j,)+(1,)*(x.ndim-1))
    return x
def put(bus,time,x,db,pan=0,tail=.03,attack=.008):
    off=round(time*R)
    if off>=n:return
    if x.ndim==1:x=np.stack((x,x),axis=1)
    x=x.copy()
    rms=np.sqrt(np.mean(np.square(x)))
    if rms<.000004:
        print("silent",time,db);return
    x*=min(300.,10**(db/20)/rms)
    x=fade(x,attack,tail)
    if np.isscalar(pan):x*=np.sqrt([1-pan,1+pan])
    else:
        p=np.linspace(*pan,len(x))
        x*=np.sqrt(np.stack((1-p,1+p),axis=-1))
    bus[max(0,off):min(n,off+len(x))]+=x[max(0,-off):min(len(x),n-off)]
def scene(t,tag,at,length,level=-29,pan=0,tail=.08,attack=.04):
    put(fx,t,read(tag,at,length),level,pan,tail,attack)
def sample(t,tag,level=-24,pan=0,speed=1):
    x=read('odd_jobs/'+tag+'.ogg')
    if speed!=1:x=signal.resample_poly(x,100,round(speed*100),axis=0)
    put(fx,t,x,level,pan,.04,.003)
def speaking(t,tag,dialogue=None,db=-17.8):
    if dialogue:
        x=read('odd_jobs/'+tag+'.ogg')
        text=dialogue
        dry=x.mean(axis=1)
    else:
        text=lines[tag][0]
        x,s=sf.read(WORK/'voice'/(tag+'.wav'),dtype='float32')
        dry=signal.resample_poly(x,2,1)
        # Proximity and a clear consonant band, without changing the actor's pitch.
        def filt(lo,hi):
            return signal.sosfilt(signal.butter(2,(lo,hi),fs=R,btype='bandpass',output='sos'),dry)
        dry=dry+.24*filt(85,218)+.26*filt(1800,4600)
        dry=.81*np.tanh(dry*1.47)
        if tag in cast:
            # A narrower space for the police cross-talk. Blend in a little
            # of the dry signal for clarity on the phone speaker.
            radio=cast[tag][0] in ('Officer','Dispatch')
            if radio:
                dry=.48*dry+.71*signal.sosfiltfilt(signal.butter(2,[275,4250],fs=R,btype='bandpass',output='sos'),dry)
                put(fx,t-.054,rng.normal(size=round(R*.07)),-45,0,.022,.003)
        for side in (-1,1):
            room=np.zeros(round(.52*R))
            for ms,gain in [(31,.44),(49,.32),(76,-.21),(98,.15),(140,.12)]:
                room[int((ms+side*3)*48)]=gain
            time=np.arange(len(room))/R
            room+=rng.normal(size=len(time))*.016*np.exp(-time*9.)*np.minimum(1,time*13)
            wet=signal.fftconvolve(dry,room)
            put(voice,t,wet,db-(29 if tag in cast else 22),side*.9)
    put(voice,t,dry,db,0,.05,.01)
    sub.append((t,t+len(dry)/R,text))
def sec(t):return np.arange(round(t*R))/R
def note(m):return 440*2**((m-69)/12)
def boom(t,root=38,level=-21,length=2.4):
    a=sec(length)
    k=2*np.pi*(note(root-12)*a+1.45*(1-np.exp(-a*50)))
    x=(np.sin(k)+.43*np.sin(k*2)+.26*np.sin(3.01*k))*np.exp(-a*2.8)
    x+=.52*rng.normal(size=len(a))*np.exp(-a*48)
    put(music,t,np.tanh(x*1.5),level,0,.23,.003)
def air(t,length,level,pan=(-.77,.77),fall=False):
    a=sec(length)
    raw=rng.normal(size=len(a))
    x=signal.sosfilt(signal.butter(2,[140,2650],fs=R,btype='bandpass',output='sos'),raw)
    env=np.exp(((-a) if fall else (a-length))*4.2/length)
    put(fx,t,x*env,level,pan,.09,.035)
def swell(t,chord,length,level):
    a=sec(length)
    for side in [-1,1]:
        x=np.zeros(len(a))
        for m in chord:
            ph=rng.random()*6.28
            k=2*np.pi*(a*note(m)*(1+side*.0017)+.005*np.sin(a*31+ph))
            for i in range(1,8):
                x+=np.sin(k*i+ph)/i**1.36
        put(music,t,x,level-3,side*.73,length*.20,min(.72,length*.23))
def hit(t,m,length=.52,level=-27,pan=.1):
    a=sec(length)
    k=2*np.pi*(note(m)*a+.075*(1-np.exp(-a*155)))
    x=(np.sin(k)+.56*np.sin(2*k)+.41*np.sin(3.003*k)+.26*np.sin(4*k)+.14*np.sin(5*k))*np.exp(-a*3/length)
    put(music,t,x,level,pan,.033,.011)
def opening():
    for t,k in [(.58,'city'),(3.78,'trains'),(6.91,'bridge'),(10.76,'beans'),(18.48,'welcome')]:speaking(t,k)
    # The transit score uses the shuttle bank, in rhythm with the rail joints.
    scene(.05,'heavy-traffic.wav',.04,6.06,-39,tail=1.,attack=1.)
    scene(3.16,'skyrail.wav',.0,3.99,-29,(.63,-.51),.8,.24)
    scene(4.12,'skyrail.wav',4.12,4.77,-30,(-.59,.6),.46,.55)
    scene(5.93,'skyrail.wav',12.82,1.83,-32,.22,.33)
    scene(8.74,'breakers.wav',.11,2.68,-36,tail=.25)
    scene(11.61,'sal02',.09,3.21,-27)
    scene(14.81,'sal02',3.43,3.48,-31)
    sample(14.82,'ticket',-24)
    scene(18.29,'leads02',10.69,3.25,-33)
    air(0,3.47,-33)
    for t,m,c in [(0,38,[38,45,53,64,69]),(3.3,34,[34,41,50,57,65]),(6.23,36,[36,43,52,55,62]),(8.9,33,[33,40,49,55,64])]:
        boom(t,m,-23,1.9)
        swell(t,c,3.44 if t<6 else 2.83,-29)
        for j in range(5):
            hit(t+j*.454,c[j],.64,-34+j*.82,-.42 if j%2 else .42)
    air(5.42,.89,-30)
    air(8.2,2.43,-30)
    hit(10.65,45,.53,-23)
    # Stop cold before the order arrives.
    for t,m in [(16.31,62),(16.54,65),(16.97,57)]:
        hit(t,m,.3,-30)
    air(17.68,.63,-29)
    boom(18.30,38,-20,1.71)
    swell(18.32,[38,45,50,53,64,69],3.42,-26)
    for i,m in enumerate([50,57,62,65,64,62,57,53]):hit(18.31+i*.375,m,.47,-29,.21*(-1)**i)
def main():
    opening()
    if not PREVIEW:
        from feature import score,sound
        score(sys.modules[__name__])
        sound(sys.modules[__name__])
    env=np.max(abs(voice.reshape(-1,480,2)),axis=(1,2))
    env=ndimage.gaussian_filter1d(ndimage.maximum_filter1d(np.minimum(1.,env*5.),size=21),7)
    duck=np.repeat(env,480)[:,None]
    total=voice+music*(1-.36*duck)+fx*(1-.34*duck)
    peak=ndimage.maximum_filter1d(abs(total).max(axis=1),int(R*.085))
    gain=np.minimum(1.13,.874/np.maximum(.0001,peak))
    total*=ndimage.gaussian_filter1d(gain[::48],8).repeat(48)[:,None]
    total=fade(np.clip(total,-.903,.903),.08,.41)
    print("dB peak RMS",20*np.log10(np.max(abs(total))),20*np.log10(np.sqrt(np.mean(total**2))))
    sf.write(WORK/(NAME+'.wav'),total,R,subtype='PCM_24')
    def stamp(t):
        ms=round(t*1000)
        return f'00:{ms//60000:02d}:{ms//1000%60:02d},{ms%1000:03d}'
    with (WORK/(NAME+'.srt')).open('w') as out:
        last=0
        for i,(t,e,s) in enumerate(sorted(sub)):
            assert last<=t<e<=end/30,(last,t,e,s)
            if len(s)>42 and '\n' not in s:
                import textwrap
                s='\n'.join(textwrap.wrap(s,width=35,break_long_words=False))
            last=e
            out.write(f'{i+1}\n{stamp(t)} --> {stamp(e)}\n{s}\n\n')
if __name__=='__main__':main()
