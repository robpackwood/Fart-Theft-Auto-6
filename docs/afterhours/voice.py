"""Local voice session. Run with Python, kokoro-onnx, onnxruntime,
numpy, scipy and soundfile. Nothing runs or connects online in the game.
"""
import ast
import hashlib
import os
from pathlib import Path
import re
import sys

import numpy as np
import onnxruntime as ort
import soundfile as sf
from kokoro_onnx import Kokoro
from scipy.signal import butter, sosfilt

ROOT = Path(__file__).resolve().parents[2]
STUDIO = Path(os.environ.get('GAS_CITY_KOKORO', ROOT/'.build-tools/airwaves/audio'))
OUT = ROOT/'assets/odd_jobs'
CAST = {
    'FLO': ('af_heart', 1.047),
    'RITA': ('af_kore', 1.018),
    'ED': ('am_michael', 1.024),
    'TV HOST': ('am_puck', 1.104),
    'LEN': ('am_michael', 1.063),
    'DOT': ('bf_emma', 1.048),
    'BARRY': ('am_fenrir', 1.046),
    'JULES': ('af_bella', 1.059),
}
# Spoken punctuation is independent of printed punctuation.
DIRECTION = {
    'tin': "That's our emergency chili. Pull the tab... then pull your finger.",
    'foghorn': "Oh, good heavens! The ferry's answering you.",
    'grip': "Hang on to both handles... Last chap went through the roof.",
    'grid0': "The deli's back! ... Sal! Count your fingers.",
    'grid1': "All green down Puff Street... I mean the lights, thank you.",
    'kettle': "Wait! Someone's put the kettle on!",
    'bad0': "That opened my garage!",
    'bad3': "Oh, that one was me!",
    'first': 'Oh, honey... that was a serving bowl.',
    'rita2': 'Ed? Did you move the couch?',
    'rita3': 'That one had a question mark!',
    'ed2': "No... How far did it go?",
    'jar': "That jar says, college fund. My kid's forty.",
    'rita0': "Ed! I've got my mother on speaker!",
    'ed0': 'Well... tell her I said hello.',
    'ed3': "I'm NOT answering it.",
    'bird': "Rita? ... The clock's leaving.",
    'clock': "Whatever you do... don't wake the bird.",
    'caught_r0': "Both hands where I can see them! ... You too, Ed.",
    'caught_e0': "There you are! Rita! Come smell this.",
    'caught_bird': "That clock was my mother's. That sound... was my father's.",
}


def booth():
    options = ort.SessionOptions()
    options.intra_op_num_threads = 3
    options.inter_op_num_threads = 1
    options.add_session_config_entry('session.intra_op.allow_spinning', '0')
    network = ort.InferenceSession(str(STUDIO/'kokoro-v1.0.onnx'), sess_options=options,
                                   providers=['CPUExecutionProvider'])
    return Kokoro.from_session(network, str(STUDIO/'voices-v1.0.bin'))


def filter_band(x, lo, hi, sr):
    return sosfilt(butter(2, [lo, hi], fs=sr, btype='band', output='sos'), x)


def level(x, target=.134):
    return target * x / max(.008, np.sqrt(np.mean(x*x)))


def take(model, text, voice, speed, room='dry'):
    text = text.replace('’', "'").replace('…', '...').replace('97.3', 'ninety seven point three')
    x, sr = model.create(text, voice=voice, speed=speed,
                         lang='en-gb' if voice[0]=='b' else 'en-us', trim=False)
    assert sr == 24000 and np.isfinite(x).all()
    active = np.where(abs(x)>.0028)[0]
    assert len(active)>660, text
    x = x[max(0, active[0]-1104):active[-1]+2501]
    x = filter_band(x, 73, 10100, sr)
    if room == 'cell':
        x = filter_band(x, 224, 4800, sr)
        x = np.tanh(level(x, .26))
    elif room == 'house':
        x = np.pad(x, (0, 4800))
        dry = x.copy()
        for ms, wet in [(16, .12), (29, .095), (41, -.062), (65, .046), (97, .026), (129, -.019)]:
            lag = ms*24
            x[lag:] += dry[:-lag]*wet
    x = .902*np.tanh(level(x, .16))
    x[:151] *= np.linspace(0., 1., 151)
    x[-441:] *= np.linspace(1., 0., 441)
    return np.pad(x, (432, 528))


def lines(script, key):
    source = (ROOT/'scripts'/(script+'.gd')).read_text(encoding='utf-8-sig')
    table = re.search(r'const\s+' + key + r'\s*:=\s*(\{.*?\n\})', source, re.S)
    return ast.literal_eval(table[1])


def run():
    OUT.mkdir(parents=True, exist_ok=True)
    script = lines('job_lines','TAKES')
    mail = lines('station_mail','NOTES')
    model = booth()
    for tag,(actor,text) in script.items():
        if sys.argv[1:] and tag not in sys.argv[1:]:
            continue
        role, speed = CAST[actor]
        space = 'house' if actor in ('ED','RITA') else 'cell'
        x = take(model, DIRECTION.get(tag, text), role, speed, space)
        sf.write(OUT/(tag+'.ogg'), x, 24000, subtype='VORBIS')
        print(tag, actor, round(len(x)/24000, 2), text, flush=True)
    for job in ('heist','watt','pest','copies'):
        if job not in mail or (sys.argv[1:] and job not in sys.argv[1:]):
            continue
        actor, _, _, text = mail[job]
        key = hashlib.md5(text.encode('utf8')).hexdigest()[:12]
        # Keep the printed quotation marks in the lookup key. Only the
        # words inside the roaches' review should reach the microphone.
        spoken = text.replace('‘','').replace('.’','.') if job=='pest' else text
        x = take(model, spoken, *CAST[actor])
        sf.write(ROOT/'assets/speech/cast'/(key+'.wav'), x, 24000, subtype='PCM_16')
        print(job, key, actor, round(len(x)/24000,2))


if __name__=='__main__':
    run()
