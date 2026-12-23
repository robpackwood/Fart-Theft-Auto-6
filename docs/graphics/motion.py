"""Locate abrupt changes in QA frames to review manually. Scores are luminance
levels outside a local motion envelope. A high score can also be a passing car."""
from pathlib import Path
from scipy.ndimage import uniform_filter,gaussian_filter,maximum_filter,minimum_filter
import numpy as np
import subprocess,sys
root=Path(__file__).resolve().parents[2]
ff=next((root/'.build-tools/afterhours/video-tools/imageio_ffmpeg/binaries').glob('ffmpeg-mac*'))
folder=root/'.build-tools/overnight/current/.build-tools/test-runs'/sys.argv[1]/'Library/Application Support/Godot/app_userdata/Gas City'
def error(a,b):
    lo=minimum_filter(b,(1,9,11))
    hi=maximum_filter(b,(1,9,11))
    outside=np.maximum(0.,np.maximum(a-hi,lo-a))
    return uniform_filter(outside,(1,10,10))[:,10:-10,10:-10]
def review(key):
    data=subprocess.check_output([ff,'-loglevel','error','-framerate','30','-i',str(folder/(key+'%02d.jpg')),'-vf','scale=640:360:flags=area,format=gray','-f','rawvideo','-'])
    a=np.frombuffer(data,'u1').reshape(-1,360,640)
    assert len(a)==60
    blurred=gaussian_filter(a.astype('f'),(0,1.45,1.45))
    prev=error(blurred[1:-1],blurred[:-2])
    nxt=error(blurred[1:-1],blurred[2:])
    flicker=np.minimum(prev,nxt)
    for row,tag in [(prev,'change'),(flicker,'flash')]:
        peaks=row.max(axis=(1,2))
        k=peaks.argmax()
        y,x=np.unravel_index(row[k].argmax(),row[k].shape)
        print('%-8s %-7s %02d   (x %4d y %3d)     peak %5.2f    median %5.2f'%(key,tag,k+1,x*2+20,y*2+20,peaks[k],np.median(peaks)))
for key in ['near','far','cross','along','bridge','reverse','wet']:review(key)
