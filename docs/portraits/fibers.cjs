// A repeatable field of curved shafts and loosely bound locks. Use one
// flow sample across a 6 cm patch of scalp, or one group per close-up card.
const fs=require('fs'), {root}=require('./mesh.cjs')
// Keep the guides in their original 1024-unit space. Sample each old
// footprint at four texel centres so mip 1 stays aligned with the groom.
const guide=1024, n=2048, scale=n/guide, size=n*n, tile=2*Math.PI
const shade=new Float32Array(size), ridge=new Float32Array(size), angle=new Float32Array(size)
let seed=3786546
function random(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
const idx=(x,y)=>(x&(n-1))+n*(y&(n-1))
for(let bundle=0;bundle<36;bundle++){
 const anchor=bundle*guide/36, a=tile*random(), b=tile*random(), twist=(random()-.5)*28
 const hue=random()-.5,shift=random()-.5
 for(let strand=0;strand<30;strand++){
  const pigment=random()-.5, radius=.53+random()*.97, offset=(random()-.5)*45
  const s=tile*random(),f=tile*random(),loosen=random()**3
  for(let y=0;y<n;y++){
   const t=tile*((y+.5)/scale-.5)/guide
   const wave=Math.sin(3*t+s)
   const x=anchor+offset+12*Math.sin(t+a)+twist*Math.sin(2*t+b)
     +(2+loosen*14)*wave+.89*Math.sin(5*t+f)
   // A slight change of diameter and an intermittent, narrow glint on
   // one shoulder of each shaft. All axial frequencies wrap at the seam.
   const roll=Math.sin(11*t+s+wave)
   const r=radius*(.948+.047*roll), centre=(x+.5)*scale-.5
   const width=r*scale, extent=2.5*width
   const shoulder=width*(.41+.13*roll)
   const glint=.083+.058*Math.cos(17*t+f+2*wave)
   const value=.83*pigment+.46*hue+.12*wave+.04+.018*Math.sin(31*t+s+roll)
   const flow=shift+.26*Math.cos(2*t+b)
   for(let j=Math.ceil(centre-extent);j<=centre+extent;j++){
    const k=idx(j,y), d=(centre-j)/width, w=.76*Math.exp(-d*d)
    const edge=(centre-j-shoulder)/.83
    const sheen=glint*(Math.exp(-edge*edge)-.69/width)
    shade[k]+=w*(value+sheen-shade[k])
    ridge[k]+=w*(.84+.32*pigment-ridge[k])
    angle[k]+=w*(flow-angle[k])
   }
   // Finer hairs drift out of the parent lock and taper back into it.
   // Give them their own continuous path without reseeding the guides.
   if(strand%3===0){
    const split=.5+.5*Math.cos(4*t+f)
    const side=strand%2===0?1:-1
    const tip=centre+side*scale*(r+split*(.87+.62*roll))
    const opacity=.41*split
    for(let j=Math.ceil(tip-2);j<=tip+2;j++){
     const k=idx(j,y), d=(tip-j)/.78, w=opacity*Math.exp(-d*d)
     shade[k]+=w*(value+.097*side-shade[k])
     ridge[k]+=w*(.82+.22*pigment-ridge[k])
     angle[k]+=w*(flow+.08*roll-angle[k])
    }
   }
  }
 }
}
const out=Buffer.alloc(4*size)
const byte=x=>Math.max(0,Math.min(255,Math.round(x*255)))
// Compensate for the 2x2 mip filter so lock contrast and alpha coverage
// stay close to the original even after small strands merge in the mip.
for(let y=0;y<n;y++)for(let x=0;x<n;x++){
 const k=idx(x,y)
 out[4*k]=byte(.502+1.033*shade[k]+.361*(ridge[k]-.61))
 // Preserve the original slope baseline while resolving thinner edges.
 const wide=ridge[idx(x-scale,y)]-ridge[idx(x+scale,y)]
 const narrow=ridge[idx(x-1,y)]-ridge[idx(x+1,y)]
 out[4*k+1]=byte(.5+.807*wide+.34*narrow)
 out[4*k+2]=byte(.5+.932*angle[k])
 out[4*k+3]=byte(.074+1.206*ridge[k])
}
fs.writeFileSync(root+'fibers.bin',out)
