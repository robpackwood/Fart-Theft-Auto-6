"""Compare 24 slow-pan frames and four stop frames from motion_views.gd.
Pass the user data folder and optionally file names within that folder.
"""
import sys
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from math import sin, cos, radians, tan

H, W = 896, 1440
f = 720. / tan(radians(25.))
v, u = np.mgrid[10:H-10:2, 10:W-10:2].astype('f')
x, y = (u+.5-W/2)/f, (v+.5-H/2)/f


def project(i, yaw=False):
    angle = (i-11.5)*.48/f
    s, c = sin(angle), cos(angle)
    if yaw:
        t = f/(c-x*s)
        return (y*t+H/2-.5, (x*c+s)*t+W/2-.5)
    t = f/(c-y*s)
    return ((y*c+s)*t+H/2-.5, x*t+W/2-.5)


def luma(frame):
    return np.einsum('ijk,k->ij', frame, np.array([.2126, .7152, .0722], 'f'))


def score(path):
    raw = np.memmap(path, mode='r', shape=(28, H, W, 3), dtype='uint8')
    yaw = path.stem.endswith(('-hanger','-arch','-cable'))
    aligned = []
    edges = []
    for i in range(24):
        image = luma(raw[i])
        aligned.append(map_coordinates(image, project(i, yaw), order=3))
        edges.append(np.abs(np.diff(image, axis=0)).mean() + np.abs(np.diff(image, axis=1)).mean())
    # Isolate temporal instability after registering the camera rays.
    # This also includes animated signs and independently moving objects.
    sigma = np.std(aligned, axis=0)
    if path.stem.endswith('-line'):
        # Same camera and coordinates for all comparisons. Track centre
        # runs from x=1250 to 1292 across this section of the image.
        for label, x0, x1, y0, y1 in [
                ('merge', 1212, 1290, 586, 677),
                ('hardware', 1193, 1330, 677, 779),
                ('foreground', 1126, 1412, 830, 1100)]:
            roi = sigma[(y0-282)//2:(y1-282)//2,(x0-570)//2:(x1-570)//2]
            print(path.stem, label, 'sigma %.2f p95 %.2f >10 %.2f%%' %
                  (roi.mean(), np.percentile(roi,95), 100*np.mean(roi>10)))
    crops = {
        'hanger': [('stays', 1160, 1342, 697, 745)],
        'cable': [('stays', 1217, 1345, 703, 739)],
        'arch': [('stays', 834, 1030, 720, 789)],
        'steel': [('rail', 1100, 1510, 785, 814)],
        'channel': [('rail', 985, 1540, 894, 951)],
        'wall': [('97.3', 660, 754, 282, 398), ('spires', 1300, 1720, 290, 495)],
        'bay': [('roofs', 600, 1800, 560, 804), ('bands', 1060, 1198, 719, 838),
                ('west housing', 1074, 1118, 752, 784)],
        'sky': [('lenses', 1564, 1986, 332, 517), ('fillets', 570, 800, 340, 562),
                ('east housing', 1880, 1916, 466, 492)],
    }
    for label, x0, x1, y0, y1 in crops.get(path.stem.split('-')[-1], []):
        roi = sigma[(y0-282)//2:(y1-282)//2, (x0-570)//2:(x1-570)//2]
        print(path.stem, label, 'sigma %.3f p95 %.2f >10 %.2f%%' %
              (roi.mean(), np.percentile(roi,95), 100*np.mean(roi>10)))
    final = luma(raw[-1])
    error = [np.mean(np.abs(luma(raw[i])-final)) for i in range(23,27)]
    print(path.stem, 'edge %.2f sigma %.2f p95 %.2f >5 %.2f%% >10 %.2f%% stop' %
          (np.mean(edges), sigma.mean(), np.percentile(sigma,95),
           100*np.mean(sigma>5), 100*np.mean(sigma>10)), np.round(error,2), flush=True)


if __name__=='__main__':
    folder = Path(sys.argv[1])
    for p in [folder / name for name in sys.argv[2:]] or sorted(folder.glob("*.rgb")):
        score(p)
