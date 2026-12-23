"""Frame-accurate edit. Sources are local Metal movies, no online assets."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import hashlib, subprocess,sys,os

ROOT=Path(__file__).resolve().parents[3]
WORK=ROOT/'.build-tools/overnight/film'
FF=str(next((ROOT/'.build-tools/afterhours/video-tools/imageio_ffmpeg/binaries').glob('ffmpeg-macos-*')))
os.chdir(ROOT)
RATE=30
CUT=WORK/'cuts'
CUT.mkdir(exist_ok=True)
PREVIEW='preview' in sys.argv
NAME='Gas City - '+('Opening' if PREVIEW else 'The Final Cut')
out=ROOT/'dist'/(NAME+'.mp4')

def run(*args):
    subprocess.run([FF,'-nostdin','-loglevel','error','-hide_banner','-y',*map(str,args)],check=True)

# In-frame on the finished timeline, reel, seconds into reel, rate, finish.
# 40 Hz masters played frame for frame at 30 deliver natural slow motion.
opening=[
 (0,'aerial02',2.476,1,'fade=in:0:19'),
 (99,'aerial02',18.43),
 (187,'aerial02',6.706),
 (267,'aerial02',31.15),
 (348,'sal02',.083),
 (444,'sal02',3.411),
 (489,'sal02',5.057),
 (549,'leads02',10.18),
 (601,'leads02',15.97),
]
feature=[
 # Open on a running start, keep the airborne traffic for the payoff.
 (645,'leads02',13.38),
 (690,'race02',.055),
 (752,'race02',2.18),
 (783,'race02',3.39),
 (810,'run02',3.23),
 (863,'run02',6.56),
 (909,'leads02',3.55),
 # One blast and a two-second getaway. No phone, queen or route.
 (990,'queen02',4.24),
 (1068,'clock03',26.65),
 # The objection, then the tier flying over the hood.
 (1128,'altar02',.1),
 (1174,'altar02',1.83),
 (1220,'vows01',1.425),
 (1267,'altar02',3.77),
 (1291,'vows01',3.205),
 (1338,'vows01',4.84),
 (1394,'vows01',6.72),
 (1446,'vows01',8.46),
 # Gas Dash, deli, and the first flying food. Keep the finishes offscreen.
 (1470,'hoops01',.13),
 (1521,'hoops01',2.245),
 (1543,'hoops01',3.72),
 (1600,'hoops01',5.77),
 (1626,'hoops01',7.46),
 (1662,'sal02',.67),
 (1695,'sal02',12.77,1,'crop=1568:882:0:108,scale=1920:1080,setsar=1'),
 (1738,'sal02',7.45),
 (1776,'sal02',5.74),
 (1812,'fair02',.24),
 (1879,'fair02',2.96),
 (1916,'fair02',4.19),
 (1948,'duck02',2.34),
 (1982,'fair02',7.19),
 # An outage, a swim, one toot and the skyline. No controls or route.
 (2010,'rain02',21.20,1,'fade=out:44:14'),
 (2070,'watt02',1.15,1,'fade=in:0:10'),
 (2116,'watt02',3.68),
 (2156,'watt02',5.42),
 (2181,'watt02',7.53),
 (2217,'watt02',17.41,.75),
 (2262,'pod02',17.715,.75),
 (2306,'pod02',22.82,.75),
 (2352,'pod02',26.41,.75),
 (2397,'watt02',61.092),
 (2439,'watt02',62.58),
 # 85 seconds. Police radio leads across the cuts. Hold the tank
 # reveal until the dispatcher asks for a description.
 (2550,'units01',1.36),
 (2576,'leads02',18.31),
 (2600,'leads02',19.25),
 (2624,'hoops01',6.54),
 (2641,'hoops01',9.025),
 (2660,'chase01',.14),
 (2686,'units01',2.75),
 (2710,'chase01',1.47),
 (2732,'chase01',5.667),
 (2759,'units01',5.66),
 (2782,'race02',4.05),
 (2807,'race02',5.29),
 (2828,'pier02',.26),
 (2853,'pier02',1.38),
 (2876,'pier02',6.26),
 (2900,'pier02',3.147),
 (2936,'pier02',7.37),
 (2955,'pier02',4.36),
 (2967,'fair02',7.87),
 # The movie set. A dry line reading and a smash cut to the fireball.
 (2988,'close01',.25),
 (3004,'close01',1.038),
 (3020,'blast01',.79),
 (3038,'blast01',3.48,1,'crop=1504:846:208:234,scale=1920:1080'),
 (3052,'close01',4.057),
 (3077,'blast01',4.89),
 (3105,'close01',5.83),
 (3125,'blast01',6.514),
 (3148,'close01',6.495),
 (3166,'units01',4.69),
 (3185,'chase01',2.22),
 (3200,'race02',7.19),
 (3226,'vows01',9.21),
 (3244,'vows01',10.24),
 (3260,'fair02',8.63),
 (3278,'chase01',6.91),
 (3296,'units01',6.605),
 (3318,'close01',6.925),
 (3337,'blast01',5.963),
 (3353,'duck02',9.01),
 (3390,'duck02',10.25),
 (3423,'leads02',6.03),
 (3444,'rain02',30.08,1,'eq=brightness=-0.059:saturation=0.89')
]
edl=opening+([] if PREVIEW else feature)
end=645 if PREVIEW else 3600

def render(index):
    start,tag,at,*opts=edl[index]
    speed,fx=(opts+[1.,''][len(opts):])[:2]
    n=(edl[index+1][0] if index+1<len(edl) else end)-start
    assert n>0
    src=WORK/'negatives'/(tag+'.avi')
    rgb='scale=1920:1080:in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709:flags=lanczos,format=yuv420p,setsar=1'
    grade='eq=contrast=1.042:brightness=-0.008:saturation=1.061'
    filters=[f'setpts=(PTS-STARTPTS)/{speed:.6f}','fps=30',rgb,grade]
    if fx:filters.append(fx)
    if PREVIEW and start+n==end:filters.append(f'fade=out:{n-14}:14')
    graph=','.join(filters)
    key=hashlib.sha256(str((src,src.stat().st_mtime_ns,at,n,graph)).encode()).hexdigest()[:12]
    tmp=CUT/(key+'.mp4')
    if not tmp.exists():
        work=tmp.with_suffix('.part.mp4')
        run('-ss',at,'-threads','2','-i',src,'-an','-vf',graph,'-frames:v',n,
            '-c:v','libx264','-threads','4','-preset','veryfast','-crf','14',
            '-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709','-bf','0',
            '-video_track_timescale',30000,work)
        frames=int(subprocess.check_output([FF,'-v','error','-i',work,'-c','copy','-f','null','-','-progress','pipe:1']).decode().split('frame=')[-1].splitlines()[0])
        assert n==frames,(tag,at,frames,n)
        work.replace(tmp)
    print('%04d'%start,tag,at,n,flush=True)
    return tmp

def edit():
    with ThreadPoolExecutor(max_workers=3) as pool:
        shots=list(pool.map(render,range(len(edl))))
    listing=CUT/(NAME+'.txt')
    listing.write_text(''.join("file '"+shot.name+"'\n" for shot in shots))
    run('-f','concat','-safe',0,'-i',listing,'-c:v','copy','-an','-video_track_timescale',30000,WORK/(NAME+'.silent.mp4'))

def master():
    # Only the logo is superimposed. Its subtitle ribbon is a separate,
    # vector-drawn layer. The camera keeps moving behind the title.
    graph=("[1:v][2:v]overlay=format=rgb,format=rgba,"
           "scale=w='trunc((913+34*t/5.2+144*exp(-10*t)-58*sin(19*t)*exp(-5*t))/2)*2':h=-2:eval=frame:flags=lanczos,"
           "fade=t=in:st=0:d=0.15:alpha=1,setpts=PTS+114.8/TB[logo];"
           "[0:v][logo]overlay=x='(W-w)/2':y='(H-h)/2':eof_action=pass,fade=out:3584:16[v]")
    run('-i',WORK/(NAME+'.silent.mp4'),
        '-framerate','30','-loop','1','-t','5.2','-i','assets/gas-city-logo.png',
        '-framerate','30','-loop','1','-t','5.2','-i',WORK/'ribbon.png',
        '-filter_complex',graph,'-map','[v]','-frames:v','3600',
        '-an','-c:v','libx264','-threads','10','-crf',18,'-preset','fast',
        '-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709',
        '-pix_fmt','yuv420p','-video_track_timescale','30000',WORK/(NAME+'.picture.mp4'))

def deliver():
    movie=WORK/(NAME+'.mp4')
    if PREVIEW:
        source=WORK/(NAME+'.silent.mp4')
        codec=['-c:v','libx264','-preset','fast','-crf','18','-threads','8']
    else:
        source=WORK/(NAME+'.picture.mp4')
        codec=['-c:v','copy']
    run('-i',source,'-i',WORK/(NAME+'.wav'),
        '-map','0:v:0','-map','1:a:0',*codec,'-c:a','aac','-b:a','256k','-ar','48000',
        '-metadata','title='+('Fart Theft Auto 6: The Final Cut' if not PREVIEW else NAME),
        '-movflags','+faststart',movie)
    movie.replace(out)
    out.with_suffix('.srt').write_bytes((WORK/(NAME+'.srt')).read_bytes())

if __name__=='__main__':
    if 'master' in sys.argv: master()
    elif 'deliver' in sys.argv: deliver()
    else: edit()
