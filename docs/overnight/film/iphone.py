"""Two-pass 1080p H.264 export. Preserve the mastered AAC track exactly."""
from edit import WORK,ROOT,FF,out
import subprocess
name='Gas City - The Final Cut - iPhone.mp4'
target=ROOT/'dist'/name
tmp=WORK/name
prefix=str(WORK/'phone-h264')
def pass_n(index):
    args=[FF,'-nostdin','-hide_banner','-y','-i',str(out),'-map','0:v:0',
          '-c:v','libx264','-threads','12','-profile:v','high','-level:v','4.0','-tag:v','avc1',
          '-pix_fmt','yuv420p','-preset','slow','-refs','4','-bf','3','-g','60','-keyint_min','15',
          '-b:v','4700k','-maxrate','8000k','-bufsize','12000k','-pass',str(index),'-passlogfile',prefix,
          '-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709']
    if index==1:
        args+=['-an','-f','null','-']
    else:
        args+=['-map','0:a:0','-c:a','copy','-movflags','+faststart','-video_track_timescale','30000',str(tmp)]
    with (WORK/f'phone-{index}.log').open('w') as log:
        subprocess.run(args,check=True,stderr=log)
    print('PASS',index,flush=True)

def sound(path):
    return subprocess.check_output([FF,'-v','error','-i',path,'-map','0:a:0','-c:a','copy','-f','hash','-'])

if __name__=='__main__':
    for step in (1,2):pass_n(step)
    with tmp.open('rb') as f:
        head=f.read(256*1024)
    assert 0<head.find(b'moov')<head.find(b'mdat')
    assert b'avc1' in head and b'mp4a' in head
    assert sound(tmp)==sound(out)
    assert tmp.stat().st_size<out.stat().st_size*.22
    tmp.replace(target)
    print('Bytes',out.stat().st_size,target.stat().st_size,'AAC unchanged, fast start')
