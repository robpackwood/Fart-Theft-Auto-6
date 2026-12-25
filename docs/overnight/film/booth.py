"""Local voice plates for the Gas City trailer, caching unchanged readings."""
import sys
from pathlib import Path
import hashlib
import numpy as np
import soundfile as sf
ROOT=Path(__file__).resolve().parents[3]
WORK=ROOT/'.build-tools/overnight/film'
sys.path.insert(0,str(ROOT/'docs/afterhours'))
from voice import booth,take,lines as mission_lines

# In-story radio clips are recorded separately and stay in their original voices.
lines={
 'city':('In a city that never sleeps...',.86),
 'trains':('Where the trains run on time...',.90),
 'bridge':('And the bridges... hold their breath.',.91),
 'beans':('Somebody ordered the beans.',.91),
 'welcome':('Welcome to Gas City.',.89),
 'choose':('Pick your hero.',.92),
 'ride':('Steal a ride.',.90),
 'premium':('Fill it up with premium.',.91),
 'work':("Gas City is hiring.",.89),
 'bugs':("Extermination.",.88),
 'blackout':("And when the lights go out...",.89),
 'call':("One man answers the call.",.91),
 'six':("Fart Theft Auto Six.",.99),
 'cut':("The Final Cut.",1.02),
}
# Short trailer-only exchanges. Cast voices follow After Hours. Two of
# the sports calls and the director's line are from the actual missions.
cast={
 'vicar':('Officiant','bm_george',"If anyone objects, speak now.",.99),
 'maybe':('Officiant','bm_george',"I'll put you down as a maybe.",1.03),
 'cake':('Jules','af_bella',"How many tiers did we pay for?",1.06),
 'tiers':('Driver','am_fenrir',"How many do we have left?",1.045),
 'clean':('Len','am_michael',"The judges have asked for a clean race.",1.085),
 'chili':('Flo','af_heart',"Then they shouldn't have put a chili cook-off at the start line.",1.10),
 'silent':('Clerk','am_puck',"Sir. This is a silent deli.",.99),
 'bread':('Customer','am_michael',"I thought it was the bread.",1.02),
 'taste':('Officer','am_fenrir',"Dispatch, I've lost the car. I can still taste it.",1.076),
 'windows':('Dispatch','af_kore',"All units, windows up. It's worse outside.",1.09),
 'foot':('Officer','am_fenrir',"Dispatch, suspect is on foot.",1.03),
 'flying':('Officer','am_fenrir',"Correction. Airborne.",1.01),
 'vehicle':('Dispatch','af_kore',"Can you describe the vehicle?",1.045),
 'tank':('Officer','am_fenrir',"It's a tank.",1.0),
 'color':('Dispatch','af_kore',"What color?",1.03),
 'losing':('Officer','am_fenrir',"It's a flying tank!",1.08),
 'gas':('Director','am_puck',"See that purple gas can? It's empty. You're playing the gas.",1.10),
 'feeling':('Director','am_puck',"Same fart. More feeling!",1.06),
 'stand':('Dot','bf_emma',"Right. You can get up now.",1.03),
 'fight':('Announcer','am_puck',"There's no crying in hot dogs! That's what the onions are for.",1.10),
}
lines.update({key:(label+" • "+words,speed) for key,(label,_,words,speed) in cast.items()})

# The trailer uses the actual radio takes. Fetch subtitles from the same
# script used to record them and to show them in the mission.
def radio_cues():
    script=mission_lines('job_lines','TAKES')
    return {tag:actor.title()+' • '+words for tag,(actor,words) in script.items()
            if tag in ('bottle','bottle2')}


def record():
    out=WORK/'voice'
    out.mkdir(exist_ok=True,parents=True)
    model=None
    for key,(line,speed) in lines.items():
        path=out/(key+'.wav')
        voice='am_onyx'
        if key in cast:_,voice,line,speed=cast[key]
        # Record the next phrase for a clean /d/ release before "fill".
        # Keep only the first sentence, with the fade in the breath.
        if key=='ride':line+=' '+lines['premium'][0]
        hash=hashlib.sha256(str((line,speed,voice)).encode()).hexdigest()
        memo=path.with_suffix('.txt')
        if not path.exists() or not memo.exists() or memo.read_text()!=hash:
            if not model:model=booth()
            x=take(model,line,voice,speed)
            if key=='ride':
                x=x[:round(1.13*24000)].copy()
                x[-720:]*=np.linspace(1.,0.,720)
                x=np.pad(x,(0,2400))
            sf.write(path,x,24000,subtype='PCM_24')
            memo.write_text(hash)
        print(key,round(sf.info(path).duration,3),flush=True)

if __name__=='__main__':record()
