// Bake just the heads and upper neck of adult actors into a game-space rig.
const {base,shape,mean,extent,mesh,read,root,avg}=require('./mesh.cjs');
const fs=require('fs'), {motion,cavities}=require('./expression.cjs')
const groom=require('./groom.cjs')
const {refine,crop,smooth}=require('./topology.cjs')
const ax=[0,1,2], ref=shape({'caucasian-male-young':1})
const skull=base.f.filter(f=>f.every(([i])=>ref[i][1]>6.875))
const edges=new Map()
for(let f of skull)for(let i=0;i<f.length;i++) {
 const a=f[i],b=f[(i+1)%f.length]
 if(!edges.delete(b[0]+','+a[0]))edges.set(a[0]+','+b[0],[a,b])
}
const throat=[...edges.values()].filter(([a,b])=>ref[a[0]][1]<7.15&&ref[b[0]][1]<7.15)
const parts={}
function fit(path,v) {
  if(!parts[path]) {
    const src=read(path+'.mhclo')
    const form=mesh(path.slice(0,path.lastIndexOf('/')+1)+src.match(/obj_file\s+(.+)\.obj/)[1])
    const scales='xyz'.split('').map(axis=>src.match(new RegExp(axis+'_scale (\\d+) (\\d+) (\\S+)')).slice(1).map(Number))
    const links=src.split(/\nverts\s*0?\s*\n/)[1].split('\n').filter(s=>/^\s*\d+(\s|$)/.test(s)).slice(0,form.p.length).map(l=>l.trim().split(/\s+/).map(Number))
    if(links.length!==form.p.length)throw Error(path)
    parts[path]={form,scales,links}
  }
  const {form,scales,links}=parts[path]
  const scale=scales.map(([i,k,t],j)=>Math.abs(v[i][j]-v[k][j])/t)
  const p=links.map(d=>d.length===1?v[d[0]]:ax.map(j=>d[6+j]*scale[j]+ax.reduce((s,k)=>s+v[d[k]][j]*d[k+3],0)))
  return {...form,p,bind:links}
}
const presets=[
  ['lead','young_caucasian_male','short01',.38,.17,.05],
  ['porter','young_caucasian_male','short01',.04,.07,.04],
  ['driver','young_african_male','short04',.13,.00,.94],
  ['clerk','young_asian_male','short04',.07,.94,.01],
  ['bartender','middleage_caucasian_male','short01',.74,.03,.10],
  ['sailor','young_african_male','short02',.36,.16,.58],
  ['mayor','middleage_caucasian_female','short03',.64,.04,.01],
  ['dancer','young_african_female','afro01',.04,.08,.88],
  ['baker','young_asian_female','ponytail01',.11,.83,.06],
  ['singer','young_caucasian_female','long01',.12,.05,.03],
  ['reporter','young_asian_female','short03',.33,.65,.12],
  ['coach','young_african_female','ponytail01',.29,.06,.73]
]
const data={skins:{},cast:{}}
const selected=process.argv.slice(2)
function save(label,model) {
 const raw=(name,arr)=>fs.writeFileSync(root+label+'.'+name,Buffer.from(arr.buffer))
 if(model.verts.length!==model.motion.length||model.verts.some(x=>!Number.isFinite(x))||model.motion.some(x=>!Number.isFinite(x)))throw Error('Invalid mesh '+label)
 raw('elements',new Int32Array(model.index))
 raw('vertices',new Float32Array(model.verts))
 for(let slot=0;slot<3;slot++){
    const m=new Float32Array(4*model.verts.length/10)
    for(let i=0,j=0;i<model.motion.length;i+=10,j+=4){
      for(let k=0;k<3;k++)m[j+k]=model.motion[i+3*slot+k]
      if(slot===0)m[j+3]=model.motion[i+9]
    }
    raw('channel'+slot,m)
 }
}
for (let [actor,skin,hair,age,b,c] of presets) {
 if(selected.length&&!selected.includes(actor))continue
 const folder='skins/'+skin+'/'
 data.skins[skin]=folder+fs.readdirSync(root+folder).find(f=>f.endsWith('.png'))
 let w={}
 for(const [type,weight] of Object.entries({caucasian:1-b-c,asian:b,african:c}))
  for(const [version,mix] of Object.entries({young:1-age,old:age}))
   w[[type,skin.split('_')[2],version].join('-')]=weight*mix
 const v=shape(w),e=mean('joint-l-eye',v),h=mean('joint-head',v)
 const unit=.105
 const model={verts:[],index:[],motion:[]}, detail={verts:[],index:[],motion:[]}
 const comb=groom(actor,hair,model,detail)
 function surface({p,uv,f,bind},id) {
   const points=p.map(q=>[q[0]*unit,(q[1]-e[1])*unit+.113,(q[2]-h[2])*unit])
   if(hair==='long01'&&id===3)for(let q of points)if(q[1]<0){
     const drop=-q[1]
     q[1]=-.132*(1-Math.exp(-drop/.158))
     q[2]-=Math.min(drop,.13)*.38
   }
   if(id===2||id===4)return comb.eyes(points,bind,id)
   let fringe
   if(id===3) {
     if(hair==='short03')for(let q of points) {
       const lift=smooth(.067,.097,q[2])*(1-smooth(.115,.176,q[1]))*smooth(.035,.09,q[1])
       q[1]+=.033*lift
       q[0]-=.006*lift
     }
     comb.scalp(points,f)
     if(hair==='short02'||hair==='short03')fringe=comb.fringe(points,f)
   }
   if(id===0) {
     f=f.slice()
     // Match the upper neck to the collar without a hard step at the jaw.
     const back=actor==='lead'?.023:.028
     for(let q of points) {
       const [x,y,z]=q
       const w=(1-smooth(-.012,.042,y))*(1-smooth(.008,.051,z))
       if(w===0)continue
       const r=Math.hypot(x,z+back)
       const target=.051+.004*smooth(-.011,.033,y)
       const k=w*Math.min(0,target/r-1)
       q[0]+=k*x
       q[2]+=k*(z+back)
     }
     const ring=throat.map(([a])=>points[a[0]])
     const center=avg(ring)
     const radius=extent(ring).map(([lo,hi])=>(hi-lo)*.5)
     const seam=new Map()
     for(let [a] of throat){
       if(seam.has(a[0]))continue
       let q=points[a[0]]
       let x=(q[0]-center[0])/radius[0],z=(q[2]-center[2])/radius[2]
       const len=Math.hypot(x,z)
       x/=len;z/=len
       q[0]=x*.0505
       q[1]=-0.021-z*.008
       q[2]=z*.050-back
       const next=points.length
       const tendon=Math.exp(-((z-.47)**2)/.039)
       points.push([x*(.052+.0022*tendon),-.055,z*.053-back-.004+.003*Math.max(z,0)**12])
       points.push([x*.071,-.098,z*.071-back-.009])
       seam.set(a[0],next)
     }
     for(let [a,b] of throat) {
       const x=seam.get(a[0]),y=seam.get(b[0])
       if(x===undefined||y===undefined)throw Error('neck seam')
       f.push([b,a,[x,a[1]],[y,b[1]]],[[y,b[1]],[x,a[1]],[x+1,a[1]],[y+1,b[1]]])
     }
   }
   const normals=points.map(()=>[0,0,0]),index=new Map()
   const delta=(a,b)=>ax.map(i=>a[i]-b[i])
   function use([i,t]) {
    const k=i+':'+t
    if(!index.has(k))index.set(k,{q:model.verts.length/10+index.size,i,t})
    return index.get(k).q
   }
   for(let f0 of f)for(let j=2;j<f0.length;j++){
     const a=f0[0],b=f0[j-1],c=f0[j]
     const d=delta(points[b[0]],points[a[0]]),t=delta(points[c[0]],points[a[0]])
     const n=ax.map(i=>d[(i+1)%3]*t[(i+2)%3]-d[(i+2)%3]*t[(i+1)%3])
     for(let [i] of [a,b,c])for(let s of ax)normals[i][s]+=n[s]
     model.index.push(use(a),use(c),use(b))
   }
   const ao=id===0?cavities(points,f,normals):[]
   if(id===0)comb.whiskers(points,f,normals)
   for(let {i,t} of index.values()){
     const l=Math.hypot(...normals[i])
     let [u,v]=uv[t]
     if(id===0){
       // Pack neck, eyelid interior, and face islands in 768 x 2048.
       if(u>.6) u-=.625
       else if(u>.2) u-=.25
       else {u+=.21875;v-=.3125}
       u/=.375
     }
     let [x,y,z]=points[i]
     const movement=motion(i,id===0?true:id===5?bind:null)
     model.motion.push(...movement,ao[i]??1)
     model.verts.push(x,y,z,...(l>0?normals[i].map(r=>r/l):[0,1,0]),u,v,id,fringe?fringe[i]:0)
   }
 }
 surface({p:v,uv:base.uv,f:skull},0)
 refine(model)
 if(hair==='short01')crop(model,comb,actor)
 surface(fit('eyes/high-poly/high-poly',v),1)
 surface(fit('eyebrows/mindfront_eyebrows_01/mindfront_eyebrows_01',v),2)
 surface(fit('eyelashes/mindfront_eyelashes_01/mindfront_eyelashes_01',v),4)
 surface(fit('teeth/teeth_base/teeth_base',v),5)
 if(hair!=='short01')surface(fit('hair/'+hair+'/'+hair,v),3)
 data.cast[actor]={skin,hair}
 save(actor,model)
 save(actor+'_groom',detail)
 console.log(actor,model.index.length/3,'triangles +',detail.index.length/3,'near')
}
fs.writeFileSync(root+'data.json',JSON.stringify(data))
