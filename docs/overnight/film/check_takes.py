"""Reject duplicate frames written when a Metal recording window was covered."""
from pathlib import Path
import re
import subprocess
import sys

from edit import FF, WORK, edl


def check(name):
    source = WORK / 'negatives' / (name + '.avi')
    log = WORK / (name + '.log')
    if not log.exists():
        log = WORK / (name + '.pass')
    counts = re.findall(r'^(\d+) frames at ', log.read_text(), re.M)
    if not counts:
        raise ValueError(f'{name} did not finish recording')
    report = subprocess.check_output([
        FF, '-v', 'error', '-nostdin', '-i', source, '-map', '0:v:0', '-c', 'copy',
        '-f', 'null', '-', '-progress', 'pipe:1'
    ], text=True)
    written = int(re.findall(r'^frame=(\d+)', report, re.M)[-1])
    rendered = int(counts[-1])
    print(f'{name} rendered {rendered} / {written}', flush=True)
    if rendered != written:
        raise ValueError(f'Retake {name} with the movie window uncovered')


if __name__ == '__main__':
    for tag in sys.argv[1:] or sorted({row[1] for row in edl}):
        check(tag)
