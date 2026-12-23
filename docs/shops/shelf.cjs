// Offline orthographic product renderer. Model coordinates run in pixels
// across a 2.4 m case. Depth points toward the shopper, Y points up.
const W=768,H=384,S=2,w=W*S,h=H*S
const {sin,cos,max,min,PI,sqrt,pow}=Math,TAU=PI*2
const depth=new Float32Array(w*h), color=new Float32Array(w*h*3)
const mul=(p,k)=>p.map(x=>x*k)
const add=(a,b,t=1)=>a.map((x,i)=>x+t*b[i])
const sub=(a,b)=>add(a,b,-1)
const unit=p=>mul(p,1/(Math.hypot(...p)||1))
const cross=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d]
const lerp=(a,b,t)=>add(a,sub(b,a),t)
let seed=0
const random=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
const jitter=s=>(random()*2-1)*s
const rgb=c=>typeof c==='string'?[0,2,4].map(i=>parseInt(c.slice(i,i+2),16)):c
const paint=(ink,shine=.08,grain=.025)=>({rgb:rgb(ink),shine,grain})
const softer=(ink,k)=>{let c=ink.rgb?ink:paint(ink);return paint(mul(c.rgb,k),c.shine,c.grain)}
const brass=paint("d19a48",.77,.018),chrome=paint("adb8bd",.94,.012),cream=paint("fff2d2")
const paper=paint("fff5de",.014,.022),walnut=paint("7b432a",.18,.05)
let place=p=>p
function group([x,y,z],yaw,roll,pitch,fn){
 const before=place, c=cos(yaw),s=sin(yaw),k=cos(roll),l=sin(roll),u=cos(pitch),v=sin(pitch)
 place=p=>{
   const a=k*p[0]-l*p[1],b=l*p[0]+k*p[1],d=u*p[2]+v*b
   return before([x+c*a+s*d,y+u*b-v*p[2],z+c*d-s*a])
 }
 fn();place=before
}
function screen(p){
 const [x,y,z]=place(p)
 return [S*x,S*(H-y*.992+z*.126),z*.992+y*.126]
}
function shade([nx,ny,nz],c){
 const sky=.95-.25*ny
 const key=Math.max(0,-nx*.42-ny*.73+nz*.537)
 const rim=Math.max(0,nx*.76-ny*.638-nz*.12)
 const spec=Math.pow(Math.max(0,-nx*.232-ny*.416+nz*.879),19+c.shine*52)
 const glint=Math.pow(Math.max(0,nx*.69-ny*.06+nz*.718),17)
 const light=(.34*sky+.76*key+.34*rim+.09*Math.max(0,nz))
 const white=c.shine*(225*spec+176*glint+32*key**9+16*(1-nz)**2)
 return [light*c.rgb[0]+white,(.962*light+.01)*c.rgb[1]+white,(.868*light+.055)*c.rgb[2]+.96*white]
}
function face(pp,ink,normals){
 const c=ink.rgb?ink:paint(ink),p=pp.map(screen)
 const [a,b,d]=p
 let n=unit(cross(sub(b,a),sub(d,a)))
 if(n[2]<0)n=mul(n,-1)
 const white=shade(n,c)
 const values=normals?normals.map((q,i)=>{
   const nm=unit(sub(screen(add(pp[i],q)),p[i]))
   return shade(nm,c)
 }):p.map(()=>white)
 for(let i=2;i<p.length;i++)tri(p[0],p[i-1],p[i],values[0],values[i-1],values[i],c.grain)
}
function tri(a,b,c,r,g,f,grain){
 const ax=b[0]-a[0],ay=b[1]-a[1],bx=c[0]-a[0],by=c[1]-a[1]
 const det=ax*by-ay*bx
 if(Math.abs(det)<.0001)return
 const x0=Math.max(0,Math.floor(min(a[0],b[0],c[0]))),x1=min(w,Math.ceil(max(a[0],b[0],c[0])))
 const y0=Math.max(0,Math.floor(min(a[1],b[1],c[1]))),y1=min(h,Math.ceil(max(a[1],b[1],c[1])))
 for(let j=y0;j<y1;j++)for(let i=x0;i<x1;i++){
   const dx=i+.5-a[0],dy=j+.5-a[1]
   const u=(by*dx-bx*dy)/det, v=(ax*dy-ay*dx)/det
   if(u<-.00001||v<-.00001||u+v>1.00001)continue
   const k=j*w+i,t=1-u-v,z=a[2]*t+b[2]*u+c[2]*v
   if(z<=depth[k])continue
   depth[k]=z
   const dust=1+jitter(grain)
   for(let n=0;n<3;n++)color[k*3+n]=(t*r[n]+u*g[n]+v*f[n])*dust
 }
}
function box(x,y,z,a,b,c,ink){
 const p=Array.from({length:8},(_,i)=>[x+a*((i&1)-.5),y+b*(((i>>1)&1)-.5),z+c*((i>>2)-.5)])
 for(let side of [[0,1,3,2],[4,5,7,6],[0,4,6,2],[1,5,7,3],[0,1,5,4],[2,3,7,6]])face(side.map(i=>p[i]),ink)
}
// Lathe with independent X/Z radii. The profile is [y,radius] per ring.
function turn(x,y,z,shape,ink,stretch=1,steps=28) {
 let prev
 for(let j=0;j<shape.length;j++){
   const [height,radius]=shape[j]
   const ring=[]
   for(let i=0;i<steps;i++){
     const a=TAU*i/steps
     ring.push([x+radius*sin(a),y+height,z+stretch*radius*cos(a)])
   }
   if(j){
     const below=shape[j-1],dy=height-below[0],dr=radius-below[1]
     const normal=i=>unit([sin(TAU*i/steps)*dy,-dr,cos(TAU*i/steps)*dy/stretch])
     for(let i=0;i<steps;i++){
       let k=(i+1)%steps
       const first=normal(i),next=normal(k)
       face([prev[i],prev[k],ring[k],ring[i]],ink,[first,next,next,first])
     }
   }
   prev=ring
 }
}
function drum(x,y,z,r,height,ink,stretch=1,trim=.07,steps=24){
 const q=min(height*.285,r*trim),h=height*.5
 turn(x,y,z,[[-h,0],[-h,r-q],[-h+q,r],[h-q,r],[h,r-q],[h,0]],ink,stretch,steps)
}
function orb(x,y,z,a,b,c,ink,detail=14){
 const rings=[]
 for(let j=0;j<=detail;j++) {
   const t=PI*(j/detail-.5),r=cos(t),row=[]
   for(let i=0;i<detail*2;i++){
     const theta=PI*i/detail,xx=r*sin(theta),yy=sin(t),zz=r*cos(theta)
     row.push([[x+a*xx,y+b*yy,z+c*zz],unit([xx/a,yy/b,zz/c])])
   }
   if(j)for(let i=0;i<row.length;i++){
     const k=(i+1)%row.length
     const pairs=[rings[j-1][i],rings[j-1][k],row[k],row[i]]
     face(pairs.map(q=>q[0]),ink,pairs.map(q=>q[1]))
   }
   rings.push(row)
 }
}
function tube(path,radius,ink,steps=10){
 let last,ref=[0,0,1]
 for(let i=0;i<path.length;i++){
   const axis=unit(sub(path[min(i+1,path.length-1)],path[max(0,i-1)]))
   if(Math.abs(axis[0]*ref[0]+axis[1]*ref[1]+axis[2]*ref[2])>.98)ref=[1,0,0]
   const side=unit(cross(axis,ref));ref=unit(cross(side,axis))
   const r=Array.isArray(radius)?radius[i]:radius
   const row=Array.from({length:steps},(_,j)=>{
     const v=add(mul(side,cos(j*TAU/steps)),ref,sin(j*TAU/steps))
     return [add(path[i],v,r),v]
   })
   if(i)for(let j=0;j<steps;j++){
     const k=(j+1)%steps
     let pairs=[last[j],last[k],row[k],row[j]]
     face(pairs.map(q=>q[0]),ink,pairs.map(q=>q[1]))
   }
   last=row
 }
}
function path(n,fn){return Array.from({length:n+1},(_,i)=>fn(i/n))}
function arc(x,y,z,a,b,r,ink,t0=0,t1=TAU){
 tube(path(36,t=>[x+a*cos(t0+t*(t1-t0)),y+b*sin(t0+t*(t1-t0)),z]),r,ink)
}
function start(id){
 seed=183+id*345
 depth.fill(-1e5)
 color.fill(0)
}
function finish(){
 const result=Buffer.alloc(W*H*4)
 // Static occlusion from the depth buffer and soft shadows under shelves.
 const samples=[]
 for(let j of [2,5,11,24,44])for(let i=0;i<8;i++){
  const t=TAU*i/8+j*.18
  samples.push([Math.round(cos(t)*j*S)+w*Math.round(sin(t)*j*S),j])
 }
 for(let j=0;j<H;j++)for(let i=0;i<W;i++){
  let r=0,g=0,b=0,coverage=0
  for(let u=0;u<S;u++)for(let v=0;v<S;v++){
   let k=(j*S+v)*w+i*S+u
   const z=depth[k]
   if(z<-999)continue
   let ao=0,soft=0
   for(let n=0;n<samples.length;n++){
     const d=depth[k+samples[n][0]]-z
     const s=samples[n][1]
     if(d>s*.36&&d<155)ao+=min(1,(d/s-.36)*.81)
   }
   for(let n=1;n<12;n++) {
     const d=depth[k-n*S*(w*3+2)]-z
     if(d>n*3.4&&d<n*10+42)soft=max(soft,1-n/13)
   }
   const sun=(1-.019*ao)*(1-.21*soft)*(.83+.17*sin(PI*i/W))
   r+=color[k*3]*sun;g+=color[k*3+1]*sun;b+=color[k*3+2]*sun;coverage++
  }
  if(!coverage)continue
  const out=(j*W+i)*4
  const gain=1.056/coverage
  result[out]=min(255,max(0,Math.round(r*gain)))
  result[out+1]=min(255,max(0,Math.round(g*gain)))
  result[out+2]=min(255,max(0,Math.round(b*gain)))
  result[out+3]=Math.round(255*coverage/(S*S))
 }
 return result
}
module.exports={start,finish,group,face,box,turn,orb,drum,tube,arc,path,paint,softer,rgb,chrome,brass,cream,paper,walnut,random,jitter,add,sub,unit,mul,lerp,W,H,TAU,PI}
