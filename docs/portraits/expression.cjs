// Deltas on HM08 are in decimetres. Project each channel through the same
// fitting weights as the mesh, so lashes follow the lids on every face.
const {base,read}=require('./mesh.cjs')
const masks=[
 {eyeBlink:1},
 {mouthSmile:.65,cheekSquint:.24,mouthUpperUp:.09,eyeSquint:.045},
 {jawOpen:.66,browOuterUp:.94,browInnerUp:.84,eyeWide:.65,mouthUpperUp:.31}
]
const unit=.105
const units=masks.map(weights=>{
 const field=base.p.map(()=>[0,0,0])
 for(let [key,value] of Object.entries(weights)){
  for(let name of ['jawOpen','browInnerUp'].includes(key)?[key]:[key+'Left',key+'Right']){
   for(let row of read('targets/faceunits/'+name+'.target').split(/\r?\n/)){
    const [i,x,y,z]=row.trim().split(/\s+/).map(Number)
    if(!Number.isFinite(z))continue
    for(let j=0;j<3;j++)field[i][j]+=[x,y,z][j]*value*unit
   }
  }
 }
 return field
})
const ZERO=Array(9).fill(0)
function motion(i,bind) {
 if(!bind)return ZERO
 if(bind===true)return i<base.p.length?units.flatMap(u=>u[i]):ZERO
 const d=bind[i]
 if(!d)return ZERO
 if(d.length===1)return motion(d[0],true)
 return units.flatMap(u=>[0,1,2].map(j=>u[d[0]][j]*d[3]+u[d[1]][j]*d[4]+u[d[2]][j]*d[5]))
}
// Approximate the local visibility integral with oriented surface discs.
// A short radius concentrates shading around the eyes, lips and nostrils.
function cavities(points,faces,normals) {
 const size=.019, key=(x,y,z)=>x+64*(y+64*z)
 const grid=new Map(),lit=[]
 for(let face of faces){
  let x=0,y=0,z=0
  for(let [i] of face){
   x+=points[i][0];y+=points[i][1];z+=points[i][2]
  }
  x/=face.length;y/=face.length;z/=face.length
  const a=points[face[0][0]],b=points[face[1][0]],c=points[face.at(-1)[0]]
  const ab=b.map((v,j)=>v-a[j]),ac=c.map((v,j)=>v-a[j])
  const n=[0,1,2].map(i=>ab[(i+1)%3]*ac[(i+2)%3]-ab[(i+2)%3]*ac[(i+1)%3])
  const area=Math.hypot(...n)
  if(area<1e-13)continue
  const k=key(Math.floor(x/size),Math.floor(y/size),Math.floor(z/size))
  if(!grid.has(k))grid.set(k,[])
  grid.get(k).push([x,y,z,n[0]/area,n[1]/area,n[2]/area,area])
 }
 for(let [i] of faces.flat()){
  if(lit[i]!=null)continue
  const [x,y,z]=points[i]
  const l=Math.hypot(...normals[i])||1
  const [nx,ny,nz]=normals[i].map(q=>q/l)
  const k=key(Math.floor(x/size),Math.floor(y/size),Math.floor(z/size))
  let sum=0
  for(let u=-1;u<=1;u++)for(let v=-1;v<=1;v++)for(let w=-1;w<=1;w++){
   const arr=grid.get(k+key(u,v,w))
   if(!arr)continue
   for(let f of arr){
    const dx=f[0]-x,dy=f[1]-y,dz=f[2]-z, r=dx*dx+dy*dy+dz*dz
    if(r>size*size||r<1e-8)continue
    const incidence=nx*dx+ny*dy+nz*dz
    if(incidence<.00003)continue
    const projected=Math.max(0,-f[3]*dx-f[4]*dy-f[5]*dz)
    sum+=incidence*projected*f[6]*(1-r/(size*size))/(r*(r*3.14159+f[6]))
   }
  }
  lit[i]=Math.max(.16,Math.exp(-sum*1.48))
 }
 return lit
}
module.exports={cavities,motion}
