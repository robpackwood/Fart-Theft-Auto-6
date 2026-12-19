// Refine head surfaces with curved edge midpoints. UV island boundaries
// remain split, but both sides share the same spatial curve and normal.
const ax=[0,1,2]
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const unit=a=>{const r=Math.hypot(...a)||1;return a.map(x=>x/r)}
const smooth=(a,b,x)=>{const k=Math.max(0,Math.min(1,(x-a)/(b-a)));return k*k*(3-2*k)}
function refine(model) {
 const faces=model.index.splice(0)
 const v=model.verts, m=model.motion
 const cache=new Map()
 function midpoint(a,b) {
  if(a>b)[a,b]=[b,a]
  const key=a*65536+b
  if(cache.has(key))return cache.get(key)
  const i=a*10,j=b*10,t=v.length/10
  cache.set(key,t)
  const na=v.slice(i+3,i+6),nb=v.slice(j+3,j+6)
  const avg=unit(na.map((q,k)=>q+nb[k]))
  const delta=ax.map(k=>v[j+k]-v[i+k])
  const strength=.125*smooth(-.4,.85,dot(na,nb))
  const da=dot(delta,na)*strength,db=dot(delta,nb)*strength
  for(const k of ax)v.push((v[i+k]+v[j+k])*.5+nb[k]*db-na[k]*da)
  v.push(...avg)
  for(let k=6;k<10;k++)v.push((v[i+k]+v[j+k])*.5)
  for(let k=0;k<10;k++)m.push((m[i+k]+m[j+k])*.5)
  return t
 }
 for(let i=0;i<faces.length;i+=3){
  const a=faces[i],b=faces[i+1],c=faces[i+2]
  const d=midpoint(a,b),e=midpoint(b,c),f=midpoint(c,a)
  model.index.push(a,d,f,b,e,d,c,f,e,d,e,f)
 }
}
// Build the brushed crop directly on the refined skin. The lower edge
// merges into the short hair on the skin itself. Above it, a left part
// and waves break up the loft of the swept fringe.
function crop(model,comb,actor){
 const v=model.verts
 const p=[],faces=[],map=new Map(), count=model.index.length
 const length=actor==='lead'?1:actor==='porter'?.66:.81
 function one(i){
  if(map.has(i))return map.get(i)
  const j=i*10,[x,y,z]=v.slice(j,j+3)
  const normal=unit([x*1.4,y-.126,z-.002])
  const top=smooth(.127,.22,y)
  const fringe=smooth(.0,.104,z)*smooth(.157,.211,y)
  const wave=x+z*.34+Math.sin(48*z)*.004
  const part=Math.exp(-(((wave+.031)/.006)**2))
  const locks=1.2*Math.sin(wave*271)+.65*Math.sin(wave*440+2.1)+.8*Math.sin(wave*109-1)
  const coverage=smooth(.128+.051*smooth(.042,.111,z),.193+.019*smooth(.046,.111,z),y)
  const rise=(.0038+length*(.009*top+.011*fringe-.004*part+locks*.00105*top))*coverage
  const q=[x+normal[0]*rise+top*rise*.39, y+normal[1]*rise+fringe*rise*.26,z+normal[2]*rise]
  const k=p.length
  p.push(q)
  const n=unit(normal.map((a,b)=>a*.12+.88*v[j+3+b]))
  const ref=k
  for(const axis of ax){
   v[j+axis]=q[axis]
   v[j+axis+3]=n[axis]
  }
  map.set(i,ref)
  return ref
 }
 for(let i=0;i<count;i+=3){
  const t=model.index.slice(i,i+3)
  if(t.every(k=>v[k*10+1]<.13)||t.some(k=>v[k*10+1]<.115))continue
  const [a,b,c]=t.map(one)
  faces.push([[a],[c],[b]])
 }
 comb.scalp(p,faces)
}
module.exports={refine,crop,smooth}
