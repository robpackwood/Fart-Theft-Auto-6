"""Dress the long side of the part over the left shoulder. Metres, Y up, Z forward."""
from pathlib import Path
import numpy as np
from scipy.interpolate import CubicSpline

BASE = Path(__file__).resolve().parents[2] / '.build-tools/portraits'
OUT = BASE / 'style'
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(7094)
random = rng.uniform


def unit(v):
    return v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True))


def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def soften(p):
    """One continuous wave field shared by the surface and flyaways."""
    x, y, z = p.T
    free = smooth(.156, -.04, y)
    phase = 44*y + 21*z + 8*x
    wave = np.sin(phase) + .36*np.sin(1.73*phase + 17*x)
    end = smooth(-.078, -.185, y)*smooth(-.035, -.133, z)
    return np.column_stack((
        x + free*(.007*wave - .009*np.tanh(36*x)),
        y - end*(.024 + .016*np.sin(55*x) + .008*np.cos(105*x+18*z)),
        z + .007*free*np.sin(42*y - 24*x + 10*z) + .012*end))


class Hair:
    def __init__(self, path, count):
        f = str(BASE/path)
        self.label = Path(path).name
        self.verts = np.fromfile(f+'.vertices','<f4').reshape(-1,10)
        self.faces = [np.fromfile(f+'.elements','<i4').reshape(-1,3)]
        self.channels = [np.fromfile(f+'.channel'+str(i),'<f4').reshape(-1,4) for i in range(count)]
        pick = np.isin(self.verts[:,8], [3, 6, 8])
        p = self.verts[pick,:3]
        # Transport the normals and the highlight direction through the wave.
        jac = np.stack([(soften(p+dp)-soften(p-dp))/.0002 for dp in np.eye(3)*.0001], axis=-1)
        self.verts[pick,:3] = soften(p)
        self.verts[pick,3:6] = unit(np.linalg.solve(jac.transpose(0,2,1), self.verts[pick,3:6,None])[:,:,0])
        self.channels[0][pick,:3] = unit((jac @ self.channels[0][pick,:3,None])[:,:,0])
        self.offset = len(self.verts)
        self.layers, self.axis = [], []

    def strip(self, p, n, axis, u, v, shade, region):
        rows, cols = p.shape[:2]
        i = np.arange(rows*cols).reshape(rows, cols)[:-1,:-1].ravel() + self.offset
        self.faces.extend([np.column_stack([i,i+1,i+cols]),np.column_stack([i+1,i+cols+1,i+cols])])
        fields = np.broadcast_arrays(u, v, shade*0+region, shade, p[:,:,0])[:4]
        self.layers.append(np.concatenate([p,n,np.stack(fields,axis=-1)],axis=-1).reshape(-1,10))
        self.axis.append(np.broadcast_to(axis[:,None,:],p.shape).reshape(-1,3))
        self.offset += rows*cols

    def write(self):
        f = str(OUT/self.label)
        np.vstack([self.verts,*self.layers]).astype('<f4').tofile(f+'.vertices')
        np.vstack(self.faces).astype('<i4').tofile(f+'.elements')
        extra = np.zeros((self.offset-len(self.verts),4),'f')
        for i,ch in enumerate(self.channels):
            if i==0:
                extra[:,:3] = np.vstack(self.axis)
                extra[:,3] = -1.0  # forward fall, separate from the back comb
            np.vstack([ch,extra]).astype('<f4').tofile(f+'.channel'+str(i))
            extra.fill(0)


base = Hair('sculpt/singer',4)
fine = Hair('haircuts/singer_groom',3)
# The roots start under the large side of the part. The long layers
# bridge the shoulder and taper over the collarbone beside the print.
guides = np.array([[-.052,.174,.035],[-.077,.146,.051],[-.093,.096,.051],
                   [-.087,.049,.05],[-.102,.012,.063],[-.115,-.041,.113],
                   [-.122,-.089,.144],[-.141,-.137,.163],[-.138,-.19,.163],
                   [-.123,-.231,.165],[-.134,-.285,.158]])
for j in range(13):
    spread = (j-6)/6
    guide = guides.copy()
    phase = 2.7*spread+random(-.6,.6)
    y = guide[:,1]
    guide[:,0] += .019*spread + smooth(.16,.014,y)*.009*np.sin(43*y+phase)
    guide[:,2] += .007*spread + .008*np.sin(37*y-1.3*phase)+random(-.005,.005)
    t = np.linspace(0,random(.76,.945)-.084*abs(spread),51)
    p = CubicSpline(np.linspace(0,1,len(guide)),guide)(t)
    v = (t/t[-1])[:,None]
    axis = unit(np.gradient(p,axis=0))
    angle = .72*np.sin(10*t+phase) + .38*spread
    side = unit(np.cross(axis, np.column_stack((np.sin(angle),0*t,np.cos(angle)))))
    up = unit(np.cross(side,axis))
    taper = .012+.988*(1-smooth(.405,1,v)**1.23)*smooth(0,.182,v)
    width = random(.007,.012)*taper*(1+.18*np.cos(v*13+phase))
    depth = random(.003,.006)*taper
    a = np.linspace(0,2*np.pi,11)[None,:]
    def section(theta):
        return (side[:,None,:]*(width*np.cos(theta))[:,:,None] +
                up[:,None,:]*(depth*np.sin(theta))[:,:,None])
    normal = unit(side[:,None,:]*(depth*np.cos(a))[:,:,None]+up[:,None,:]*(width*np.sin(a))[:,:,None])
    base.strip(p[:,None,:]+section(a),normal,axis,random(-.45,.4)+.007*a,v,random(.39,.84),3)
    for k in range(11):
        angle = random(-.3,3.9)+.39*np.sin(8*v+random(0,6))
        gap = random(.0004,.004)+(.006 if k==0 else .0)
        center = p + section(angle)[:,0,:] + gap*np.sin(v*3.14)*(side*np.cos(angle)+up*np.sin(angle))
        center += .0025*np.sin(16*v+random(0,6))*side
        ends = center[:,None,:]+(random(.00028,.0012)*taper*np.array([[-1,1]]))[:,:,None]*side[:,None,:]
        fine.strip(ends,np.broadcast_to(up[:,None,:],ends.shape),axis,np.array([[0,1]]),v,random(.1,.93),8)
base.write()
fine.write()
