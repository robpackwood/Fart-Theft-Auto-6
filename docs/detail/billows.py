"""Integrate advected density in Cycles for the in-game particle materials."""
import sys
import finishes as f
from finishes import b, add, mul, diff, op, mask

def square(x):
    return mul(x,x)


def integrate(kind,seed,speed,scale,swirl,decay):
    b.material(kind+' • optical depth, forward scattering and entrainment')
    # Sample 36 ages in one orthographic sheet. The shader cross-fades
    # adjacent frames and rotates each parcel with the local air current.
    u=mul(b.axes.outputs[0],6.)
    v=mul(diff(1.,b.axes.outputs[1]),6.)
    age=mul(add(op('FLOOR',u),mul(6.,op('FLOOR',v))),1./35.)
    x=diff(mul(op('FRACT',u),2.),1.)
    y=diff(mul(op('FRACT',v),2.),1.)
    r2=add(square(x),square(y))
    # The outside moves more slowly than the initial jet. Bend the
    # recirculating outer ring down and feed the core from below.
    up=mul(age,diff(.36,mul(swirl,r2)))
    cy=add(y,up)
    cx=add(x,mul(mul(age,.105),op('SINE',add(mul(y,6.),mul(age,4.)))))
    ring=op('SQRT',add(square(cx),square(cy)))
    torus=square(diff(ring,add(.255,mul(.16,age))))
    clock=add(seed,mul(speed,age))
    spread=add(.208,mul(age,.14))
    border=diff(1.,mask(r2,.72,.235))
    tau=0.
    forward=0.
    filaments=0.
    steps=16
    for i in range(steps):
        z=(i+.5)*2./steps-1.
        vec=b.node('CombineXYZ','Slice %02d'%(i+1),0,0)
        b.wire(cx,vec.inputs[0])
        b.wire(add(cy,mul(age,.19*z)),vec.inputs[1])
        b.wire(z,vec.inputs[2])
        n=b.node('TexNoise','Moving vortices',0,0)
        n.noise_dimensions='4D'
        b.wire(vec.outputs[0],n.inputs['Vector'])
        b.wire(clock,n.inputs['W'])
        for key,value in [('Scale',scale),('Detail',4.45),('Roughness',.61),('Distortion',.45)]:
            n.inputs[key].default_value=value
        mix=diff(n.outputs['Fac'],.5)
        dist=add(add(r2,z*z),mul(mix,1.44))
        shell=mask(diff(add(.12,mul(age,.064)),add(torus,z*z)),.0,.147)
        density=mul(mask(diff(spread,dist),.0,.285),mask(mix,-.067,.29))
        amount=mul(add(.69,mul(.64,shell)),density)
        tau=add(tau,amount)
        # A light travelling in from the front is attenuated along
        # the view ray. Use a second moment for the curling highlights.
        forward=add(forward,mul(amount,1.-(i+.5)/steps))
        filaments=add(filaments,mul(shell,mask(mix,.043,.21)))
    extinction=diff(.71,mul(decay,age))
    opacity=diff(1.,op('EXPONENT',mul(-1.,mul(tau,extinction))))
    lit=op('DIVIDE',forward,add(.6,tau))
    roll=mul(filaments,.284)
    f.finish(kind,[mul(border,opacity),mul(border,lit),mul(border,roll)],1536)


JOBS={'billow':(1.04,1.46,2.89,.81,.42),
      'condensate':(7.72,1.98,4.62,.45,.51),
      'soot':(34.57,1.14,2.05,.58,.19)}

if __name__=='__main__':
    for name in sys.argv[1:] or JOBS:
        integrate(name,*JOBS[name])
