"""Encode and verify a self-contained video for Godot's native Theora player."""
from pathlib import Path
import shutil
import subprocess
import tempfile

from edit import FF, ROOT, out


def verify(movie):
    # Check decoded presentation timestamps without filling gaps or dropping frames.
    report = subprocess.check_output([
        FF, '-nostdin', '-xerror', '-v', 'error', '-i', movie, '-map', '0:v:0',
        '-map', '0:a:0', '-vf', 'scale=32:18', '-fps_mode', 'passthrough',
        '-f', 'framecrc', '-'
    ], text=True)
    for expected in ('#tb 0: 1/30', '#tb 1: 1/48000', '#channel_layout_name 1: stereo'):
        if expected not in report.splitlines():
            raise ValueError('Missing ' + expected)
    timestamps = []
    samples = 0
    for row in report.splitlines():
        if row.startswith('#'):
            continue
        stream, _, pts, duration = map(int, row.split(',')[:4])
        if stream == 0:
            timestamps.append(pts)
        else:
            # Vorbis changes blocks between 128 and 1024 samples. FFmpeg can
            # timestamp the 576-sample overlap at the short window boundary.
            if pts != samples and (duration, pts - samples) != (576, 448):
                raise ValueError(f'Audio gap at sample {samples}, next {pts}')
            samples += duration
    if timestamps != list(range(3600)):
        missing = sorted(set(range(3600)).difference(timestamps))
        raise ValueError(f'{len(timestamps)} frames, missing positions {missing[:20]}')
    if samples != 120 * 48000:
        raise ValueError(f'Unexpected audio length {samples}')
    if not 0 < movie.stat().st_size < 100 * 1024**2:
        raise ValueError('Menu video outside the asset budget')
    print('PASS 3600 frames, 120 seconds of continuous stereo audio')


def publish(movie):
    verify(movie)
    target = ROOT / 'assets' / 'final-cut.ogv'
    shutil.copyfile(out.with_suffix('.srt'), target.with_suffix('.srt'))
    shutil.copyfile(movie, target)


def encode():
    with tempfile.TemporaryDirectory(dir=ROOT / '.build-tools') as folder:
        movie = Path(folder) / 'final-cut.ogv'
        subprocess.run([
            FF, '-nostdin', '-v', 'error', '-y', '-i', out, '-map', '0:v:0', '-map', '0:a:0',
            '-vf', 'scale=1280:720:flags=lanczos:in_color_matrix=bt709:out_color_matrix=bt601',
            '-pix_fmt', 'yuv420p', '-c:v', 'libtheora', '-q:v', '5.1', '-g', '64',
            '-c:a', 'libvorbis', '-q:a', '5', '-ar', '48000', '-ac', '2', movie
        ], check=True)
        publish(movie)


if __name__ == '__main__':
    encode()
