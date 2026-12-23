"""Check the delivered movie and timestamps against every spoken take."""
from edit import out, WORK, NAME, FF, end
from booth import lines
from pathlib import Path
import re, subprocess
import numpy as np
from scipy.signal import correlate

headers=subprocess.run([FF,'-hide_banner','-nostats','-i',out,
    '-vf','blackdetect=d=0.25:pix_th=0.08,freezedetect=n=-55dB:d=0.6',
    '-af','ebur128=peak=true:framelog=verbose','-f','null','-'],
    stderr=subprocess.PIPE,check=True).stderr.decode()
(WORK/'master.log').write_text(headers)
for flag in ['1920x1080','30 fps','48000 Hz, stereo','frame= 3600','00:02:00.00']:
    assert flag in headers,flag
for flag in ['black_start','freeze_start','Error while decoding']:
    assert flag not in headers,flag
pk=float(re.findall('Peak: *([-0-9.]+) dBFS',headers)[-1])
lu=float(re.findall('I: *([-0-9.]+) LUFS',headers)[-1])
assert pk<-.3 and -18<lu<-12
print('PASS two minutes, all frames, stereo,',pk,'peak,',lu,'LUFS')

def mono(path):
    return np.frombuffer(subprocess.check_output([FF,'-loglevel','error','-i',path,
        '-vn','-ar','12000','-ac','1','-f','f32le','pipe:1']),np.float32)
def stamp(t):
    h,m,s,ms=map(int,re.split('[:,]',t))
    return 3600*h+60*m+s+ms*.001
def words(txt):
    return ' '.join(txt.split())
mix=mono(out)
assert abs(len(mix)/12000-end/30)<.04
last=0
spoken=0
minimum=1.
for index,block in enumerate(out.with_suffix('.srt').read_text().strip().split('\n\n')):
    row,times,caption=block.split('\n',2)
    assert int(row)==index+1
    t,e=map(stamp,times.split(' --> '))
    assert last<=t<e<=120,(t,caption)
    last=e
    if caption.startswith('['):continue
    tag=next((k for k,v in lines.items() if words(v[0])==words(caption)),None)
    if tag:
        source=WORK/'voice'/(tag+'.wav')
    else:
        tag=next(name for name,key in [('bottle','two dolphins'),('bottle2','mother')] if key in caption)
        source=Path('assets/odd_jobs')/(tag+'.ogg')
    dry=mono(source)
    expected=round(t*12000)
    span=mix[expected-600:expected+len(dry)+600]
    corr=correlate(span,dry,'valid',method='fft')
    i=int(corr.argmax())
    confidence=corr[i]/np.sqrt(np.sum(dry**2)*np.sum(span[i:i+len(dry)]**2))
    assert abs(i-600)<150 and confidence>.58,(tag,i,confidence)
    minimum=min(minimum,confidence)
    spoken+=1
print('PASS',spoken,'spoken lines in sync,',index+1,'caption cues. Minimum match %.2f'%minimum)
