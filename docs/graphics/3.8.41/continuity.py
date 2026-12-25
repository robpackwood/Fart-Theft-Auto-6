"""Compare unedited gameplay camera moves, excluding cut and fade boundaries.

Use the film Python environment. Arguments are the two 'negatives' folders.
High scores can also mean occlusion or fast travel, so inspect the reported
locations before interpreting a difference as a geometry transition.
"""
from pathlib import Path
import sys
import subprocess
import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter, minimum_filter, uniform_filter

ROOT = Path(__file__).resolve().parents[3]
FF = next((ROOT/'.build-tools/afterhours/video-tools/imageio_ffmpeg/binaries').glob('ffmpeg-macos-*'))
SHOTS = [('sky', 2.476, 99), ('train', 18.43, 88), ('span', 6.706, 80), ('red', 31.15, 81)]


def measure(folder, at, count):
    raw = subprocess.check_output([FF, '-v', 'error', '-nostdin', '-ss', str(at),
        '-i', folder/'aerial02.avi', '-an', '-frames:v', str(count),
        '-vf', 'scale=640:360:flags=area,format=gray', '-f', 'rawvideo', '-'])
    pixels = np.frombuffer(raw, np.uint8).reshape(count, 360, 640)
    # A transition can persist, unlike a single-frame flash. Check both
    # directions independently, allowing movement within a local window.
    a = gaussian_filter(pixels.astype('f'), (0, 1.15, 1.15))
    lo = minimum_filter(a, (1, 9, 11))
    hi = maximum_filter(a, (1, 9, 11))
    def outside(current, other):
        return np.maximum(0., np.maximum(a[current]-hi[other], lo[other]-a[current]))
    before, after = slice(None, -1), slice(1, None)
    errors = np.maximum(outside(after, before), outside(before, after))
    score = uniform_filter(errors, (1, 10, 10))[:, 10:-10, 10:-10]
    t, y, x = np.unravel_index(score.argmax(), score.shape)
    return score.max(axis=(1, 2)), (t+1, x+10, y+10)


if __name__ == '__main__':
    old, new = map(Path, sys.argv[1:])
    for label, at, n in SHOTS:
        for path in (old, new):
            scores, point = measure(path, at, n)
            print(label, path.parents[3].name, '95th %.2f, peak %.2f at frame %d, (%d,%d)' %
                  (np.percentile(scores, 95), scores.max(), *point), flush=True)
