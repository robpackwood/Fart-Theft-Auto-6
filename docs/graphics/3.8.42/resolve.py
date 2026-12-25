"""Measure the 1600 x 900 luminance sequences written by resolve.gd.

Usage: python resolve.py DIRECTORY
The high-frequency temporal score includes genuine edge motion. Compare
only runs of the same move and check the screenshots for lost detail.
"""
from pathlib import Path
import sys
import numpy as np


def edge_score(mid):
    temporal = np.abs(np.diff(mid, n=2, axis=0))
    frame = mid[4]
    detail = np.abs(4*frame[1:-1, 1:-1] - frame[:-2, 1:-1] - frame[2:, 1:-1]
                    - frame[1:-1, :-2] - frame[1:-1, 2:])
    return temporal, detail


def measure(path):
    data = np.memmap(path, np.uint8, 'r', shape=(26, 900, 1600))
    # Ignore the viewport perimeter and the first two frames after rest.
    mid = data[2:, 30:-30, 30:-30].astype(np.int16)
    temporal, detail = edge_score(mid)
    if path.stem.startswith('tracks-'):
        # Exclude the moving water underneath the elevated line.
        train, sharp = edge_score(data[2:, 309:452, 97:1249].astype(np.int16))
        print(f'Train only   {train.mean():9.3f} {np.percentile(train, 99):6.1f} {sharp.mean():9.3f}')
    # Rank blocks by their time-averaged curvature for visual inspection.
    blocks = temporal.reshape(22, 42, 20, 77, 20).mean(axis=(0, 2, 4))
    y, x = np.unravel_index(blocks.argmax(), blocks.shape)
    return (temporal.mean(), np.percentile(temporal, 99), detail.mean(),
            np.percentile(detail, 99), x*20+40, y*20+40)


if __name__ == '__main__':
    print('scene        mean step2   p99    detail   p99   worst area')
    for path in sorted(Path(sys.argv[1]).glob('*.y')):
        if path.stat().st_size != 26*1600*900:
            print('Incomplete', path.stem)
            continue
        a, b, c, d, x, y = measure(path)
        print(f'{path.stem:12} {a:9.3f} {b:6.1f} {c:9.3f} {d:6.1f}   {x:4} {y:4}', flush=True)
