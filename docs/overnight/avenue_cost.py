"""Compare full fixed-view runs in alternating old, new, new, old order."""
from pathlib import Path
from statistics import mean
import re
import sys

base = Path(__file__).resolve().parents[2]/'.build-tools/overnight'


def read(edition, tag):
    text = (base/edition/'.build-tools/test-runs'/tag/'results.txt').read_text()
    if 'PASS avenue survey' not in text or 'ERROR:' in text:
        raise ValueError(f'Incomplete survey {tag}')
    cameras = [line for line in text.splitlines() if line.startswith('DATA avenue')]
    samples = {}
    for line in text.splitlines():
        if line.startswith('COST '):
            _, key, *values = line.split()
            if len(values) != 7 or key in samples:
                raise ValueError(line)
            samples[key] = tuple(map(float, values))
    if len(cameras) != 24 or len(samples) != 24:
        raise ValueError('Run the complete survey with all 24 cameras')
    version = re.search(r'^config/version="(.*?)"', (base/edition/'project.godot').read_text(), re.M)[1]
    return version, cameras, samples


def summary(tags):
    if len(tags) not in (2, 4):
        raise ValueError('Pass either two (old new) or four (old new new old) complete run names')
    runs = [read('baseline' if i in (0, 3) else 'current', tag) for i, tag in enumerate(tags)]
    keys = list(runs[0][2])
    if any(r[1] != runs[0][1] or list(r[2]) != keys for r in runs):
        raise ValueError('Camera positions or sample order do not match')

    print('Gust Avenue at 2560 × 1440 on Metal, 24 matched views')
    print('Run order', ' / '.join(f'{r[0]} ({tag})' for r,tag in zip(runs, tags)))
    print('Eight views in daylight, sunset and night rain. The player and traffic are present.')
    print('Each view uses 32 warm-up draws and 63 timed offscreen draws with no swap.')
    print('Times include engine and scheduling overhead. These are not hardware GPU timings.')
    print('The live driving benchmark measures actual frame delivery separately.')
    print()
    print('For each pair the first number is the original and the second is the update.')
    print('Repeated passes are averaged. Primitives include all visible geometry in the pass.')
    print('Camera                 Median ms       P95 ms          Draws     Visible primitives   Shadow primitives')
    sets = (runs[::3], runs[1:3])

    def pair(key, column):
        return [mean(r[2][key][column] for r in side) for side in sets]

    for key in keys:
        print(f'{key:21}', '%6.2f %6.2f ' % tuple(pair(key, 0)), '%6.2f %6.2f ' % tuple(pair(key, 1)),
              '%5.0f %5.0f ' % tuple(pair(key, 2)), '%9.0f %9.0f ' % tuple(pair(key, 3)),
              '%9.0f %9.0f' % tuple(pair(key, 4)))
    print()
    for label, group in [('Day',keys[:8]), ('Sunset',keys[8:16]), ('Rain',keys[16:]), ('All',keys)]:
        totals = [f'{label:7}']
        for col, unit in [(0, 'ms'),(2, 'draws'),(3, 'visible primitives')]:
            a,b = [mean(pair(key, col)[i] for key in group) for i in (0,1)]
            totals.append(f'{a:.2f} / {b:.2f} {unit} ({b/a-1:+.1%})')
        print('   '.join(totals))
    print()
    print('Per-run mean of view medians and maximum reported texture and buffer allocations')
    for tag, (_, _, samples) in zip(tags,runs):
        rows = list(samples.values())
        print(f'{tag:16} {mean(r[0] for r in rows):.3f} ms   {max(r[5] for r in rows):.1f} MiB textures'
              f'   {max(r[6] for r in rows):.1f} MiB buffers')


if __name__ == '__main__':
    summary(sys.argv[1:])
