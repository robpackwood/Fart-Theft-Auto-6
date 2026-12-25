"""Gas City plate pressing and lettering dies. Run with bpy, scipy and numpy."""
import string
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
from metalwork import Machine, Z, RUBBER, DARK, BARE, CHROME, PAPER, WHITE
from sculpt import out, game

GLYPHS = string.digits + string.ascii_uppercase + '-'


def frame(w):
    # Same bolt centres and rigid envelope as the factory bracket. The
    # shallow returns sit outside the printable area of the white sheet.
    w.slab('Bracket', [(-.078,.486,.15,.013),(.005,.514,.18,.016),
                       (.012,.514,.18,.016),(.016,.508,.174,.014)],'191e26',RUBBER)
    w.slab('Raised border',[(.015,.501,.171,.014),(.021,.502,.171,.014),
                            (.026,.496,.165,.011)],'464a50',DARK)
    w.slab('Die rolled rim',[(.0256,.488,.159,.012),(.0268,.486,.158,.012),
                            (.0273,.477,.15,.01),(.0267,.471,.144,.008)],
                            'c8ccbc',CHROME)
    w.slab('Retroreflective sheet',[(.02661,.468,.143,.009),(.0271,.467,.142,.008)],
           'f1eed9',PAPER)
    w.bevel('Hood',(0,.080,.034),(.19,.021,.036),'2c3239',DARK,.004,.002,True)
    for x in (-.048,.048):
        w.bevel('Prismatic lamp',(x,.0705,.044),(.067,.006,.012),'fcf1db',WHITE,.002,.0008,True)
    if not w.lod:
        return
    for side in (-1,1):
        x=side*.206
        # Recessed screws with a stamped washer and an unpainted drive.
        for y in (-.049,.049):
            w.lathe('Grommet',[(0,.0096),(.001,.0096)],'303335',RUBBER,(x,y,.02712),Z,12)
            w.lathe('Washer',[(0,.008),(.001,.0077),(.0014,.0072)],'949792',BARE,(x,y,.0281),Z,14)
            w.rivet((x,y,.0297),.0056,Z,'c0c3c4',BARE,True)
        for i in range(8):
            w.plate('Diffuser rib',(side*(.02+.008*i),.0698,.0501),
                    (.001,.004,.00064),'c2b699',CHROME)
        w.plate('Housing clip',(side*.087,.077,.052),(.002,.014,.001),'13161b',DARK)


def dies():
    # Project the edited Blender type onto a single linear atlas. A cell
    # stores both the ink and the slope of the rounded press beneath it.
    w=Machine('RegistrationDies',2)
    for i,c in enumerate(GLYPHS):
        width=52 if c=='1' else 65 if c=='I' else 66 if c=='-' else 89
        w.print_type(c,((64+128*(i%8))*.001,-(80+160*(i//8))*.001,0),
                     width*.001,.021 if c=='-' else .124,'17334b',PAPER)
    for word,x,y,width,height in [('GAS CITY',512,857,308,47),('OK?',847,857,56,23),
                                   ('FRESH AIR STATE',512,968,316,26)]:
        w.print_type(word,(x*.001,-y*.001,0),width*.001,height*.001,'166650',PAPER)
    w.export()
    scale=2
    mask=np.zeros((1024*scale,1024*scale),bool)
    for obj,_,_ in w.parts:
        mesh=obj.data
        mesh.calc_loop_triangles()
        xy=np.array([game(v.co)[:2] for v in mesh.vertices])*[1000*scale,-1000*scale]
        for face in mesh.loop_triangles:
            a,b,c=xy[list(face.vertices)]
            x0,y0=np.floor(np.minimum(np.minimum(a,b),c)).astype(int)
            x1,y1=np.ceil(np.maximum(np.maximum(a,b),c)).astype(int)
            yy,xx=np.ogrid[y0:y1,x0:x1]
            def edge(p,q):
                return (xx+.5-p[0])*(q[1]-p[1])-(yy+.5-p[1])*(q[0]-p[0])
            s,t,u=edge(a,b),edge(b,c),edge(c,a)
            mask[y0:y1,x0:x1] |= ((s>=0)&(t>=0)&(u>=0))|((s<=0)&(t<=0)&(u<=0))
    assert all(mask[i//8*320:(i//8+1)*320,i%8*256:(i%8+1)*256].any() for i in range(len(GLYPHS)))
    signed=(distance_transform_edt(mask)-distance_transform_edt(~mask))/scale
    height=gaussian_filter(np.clip((signed+5.8)/7.1,0,1),scale*1.3)
    y,x=np.gradient(height*scale*5.1)
    field=np.stack([.5-x*.5,.5+y*.5,mask,height],axis=2)
    atlas=field.reshape(1024,scale,1024,scale,4).mean(axis=(1,3))
    (np.clip(atlas,0,1)*255+.5).astype(np.uint8).tofile(out/'Registration.rgba')


for level in (0,2):
    die=Machine('Registration',level)
    frame(die)
    die.exports(distance=.013,amount=.48)
dies()
