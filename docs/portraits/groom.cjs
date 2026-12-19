// Sweep fitted brow, lash and scalp guides into tapered lock ribbons.
// All points are in metres. The vertex mask keeps the roots attached.
const {motion}=require('./expression.cjs')
const ax=[0,1,2],zero=[0,0,0],Z=[0,0,1]
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const diff=(a,b)=>ax.map(i=>a[i]-b[i])
const add=(a,b,w=1)=>ax.map(i=>a[i]+w*b[i])
const cross=(a,b)=>ax.map(i=>a[(i+1)%3]*b[(i+2)%3]-a[(i+2)%3]*b[(i+1)%3])
const unit=a=>{const len=Math.hypot(...a)||1;return a.map(x=>x/len)}
const blend=(a,b,t)=>add(a,diff(b,a),t)
const clamp=x=>Math.max(0,Math.min(1,x))
const ease=x=>clamp(x)**2*(3-2*clamp(x))
module.exports=function groom(actor,hair,model,detail){
 let seed=actor.charCodeAt(1)*24001
 function random(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
 function strip(path,normals,side,width,feature,poses,target=detail) {
   const start=target.verts.length/10, tint=random()
   for(let j=0;j<path.length;j++){
     const t=j/(path.length-1),taper=.035+.965*Math.pow(1-t,.71)
     const n=normals[j],m=poses?poses[j]:null
     for(let k=0;k<2;k++){
       const v=add(path[j],side[j],(k?1:-1)*width*taper)
       target.verts.push(...v,...n,k,t,feature,tint)
       target.motion.push(...(m||motion(0,null)),1)
     }
     const l=start+2*j
     if(j>0)target.index.push(l-2,l-1,l,l-1,l+1,l)
   }
 }
 function eyes(points,bind,feature) {
   const brow=feature===2,count=brow?4:3
   for(let i=0;i+count*3<=points.length;i+=count*3){
     if(!brow&&random()>.58)continue
     const path=[],sides=[],normals=[],poses=[]
     for(let j=0;j<count;j++){
       const a=i+j*3
       const q=blend(blend(points[a],points[a+1],.5),points[a+2],1/3)
       q[2]+=(brow?.00085:.00028)
       path.push(q)
       poses.push(motion(a,bind))
     }
     for(let j=0;j<count;j++){
       const tangent=unit(diff(path[Math.min(j+1,count-1)],path[Math.max(j-1,0)]))
       const n=unit([path[j][0]*6,.07,1])
       normals.push(n)
       sides.push(unit(cross(tangent,n)))
     }
     strip(path,normals,sides,(brow?.000159:.000078)*(.68+random()*.73),feature,poses,model)
   }
 }
 function scalp(p,faces) {
   const lead=actor==='lead',crop=['short01','afro01'].includes(hair)
   const long=['long01','ponytail01'].includes(hair)
   const curls=hair==='afro01'
   for(let f of faces)for(let j=2;j<f.length;j++){
     const a=p[f[0][0]],b=p[f[j-1][0]],c=p[f[j][0]]
     const cr=cross(diff(b,a),diff(c,a))
     const area=Math.hypot(...cr)*.5
     const density=lead?55300:(long?8200:curls?6150:17400)
     const amount=Math.min(90,Math.floor(area*density+random()))
     for(let i=0;i<amount;i++){
       const q=blend(a,blend(b,c,random()),Math.sqrt(random()))
       const [x,y,z]=q
       if(y<.031||y<.15&&z>.052 || y<.168 && z>.064 && Math.abs(x)<.059)continue
       if(hair==='short01' && (y<.147 || y<.193-4*x*x&&z>.052 || y<.169&&z>.036))continue
       if(hair==='short03' && y<.135 && z>.072)continue
       const n=unit([x*1.63,(y-.125)*1.19,z-.004])
       const side=Math.sign(x),temple=ease((Math.abs(x)-.052)/.028)
       const top=ease((y-.131)/.077)
       const quiff=ease((z-.016)/.072)*ease((y-.142)/.051)*(1-.82*temple)
       let brush=blend([-.08*side,-1,-.54],[.49,-.09,-1],top)
       brush=blend(brush,[.85,1,-.62],quiff)
       if(long)brush=blend([Math.sin(z*64)*.16,-1,-.22],[side*.73,-.48,-.67],top)
       if(curls)brush=[random()-.5,random()-.53,random()-.61]
       const jitter=long?.064:.145
       const d=unit(add(brush.map(q=>q+jitter*(random()-.5)),n,-dot(brush,n)))
       const crosswise=unit(cross(d,n))
       const fly=random()<.115
       const length=(.017+.032*top+.009*quiff)*(crop?.62:1)*(long?1.31:1)*(.65+.57*random())
       const loft=(.0026+.0017*top+.0026*quiff)*(fly?1.32:1)*(.66+.62*random())
       const curve=(random()-.5)*.0065
       const width=(.00051+.00101*random())*(fly?.18:1)
       const path=[],sides=[],normals=[]
       if(curls) {
         // A tuft coils in the tangent plane and lifts away from its root
         // before rejoining the rest of the cut. Keep the outline open.
         const radius=.00158+.00187*random()
         const turns=5.1+random()*3.8
         const sign=random()<.5?-1:1
         for(let j=0;j<=7;j++){
           const u=j/7
           const ang=turns*u*sign
           const step=add(add(q,d,.0041*u+Math.sin(ang)*radius),crosswise,(1-Math.cos(ang))*radius)
           const rise=-.0012+(.0015+loft)*Math.sin(u*2.79)+.0012*u
           path.push(add(step,n,rise))
           const radial=add(crosswise.map(x=>x*Math.cos(ang)),d,-Math.sin(ang))
           sides.push(unit(add(radial,n,.52*Math.cos(ang*2.07))))
           normals.push(unit(add(n,radial,.39)))
         }
         strip(path,normals,sides,width*.83,6,null)
         continue
       }
       for(let j=0;j<=4;j++){
         const u=j/4
         const rise=Math.sin(u*Math.PI*.91)*loft-.0020-length*length*u*u*4.65
         const w=curve*Math.sin(u*3.54)*(.45+top)
         const v=add(add(add(q,d,length*u),n,rise),crosswise,w)
         const normal=unit(add(n,d,.54*u))
         const twist=unit(add(crosswise,n,(u-.25)*curve*95))
         path.push(v);sides.push(twist);normals.push(normal)
       }
       strip(path,normals,sides,width,6,null)
     }
   }
 }
 // Sample facial triangles in world units so the density stays uniform
 // from the lower lip to the chin even where the UV chart is stretched.
 function whiskers(p,faces,normals) {
   if(!['lead','bartender','sailor','porter','driver'].includes(actor))return
   const long=actor==='bartender', lead=actor==='lead'
   for(let f of faces) for(let j=2;j<f.length;j++){
    const ids=[f[0][0],f[j-1][0],f[j][0]]
    const [a,b,c]=ids.map(i=>p[i])
    if(a[1]>.114||a[1]<-.015||a[2]<-.019)continue
    const area=Math.hypot(...cross(diff(b,a),diff(c,a)))*.5
    const count=Math.min(155,Math.floor(area*(lead?330000:long?250000:90000)+random()))
    for(let k=0;k<count;k++){
     const v=random(),u=Math.sqrt(random())
     const mix=([a,b,c])=>a.map((q,j)=>q*(1-u)+u*((1-v)*b[j]+v*c[j]))
     const q=mix([a,b,c]),n=unit(mix(ids.map(i=>unit(normals[i]))))
     let [x,y,z]=q; x=Math.abs(x)
     if(n[1]>.6||z<.012||y<-.009||x>.072)continue
     const lip=Math.hypot(x/.024,(y-.046)/.011)
     const moustache=x<.026&&y>.044&&y<.059&&z>.090
     const chin=y<.043+Math.pow(x/.06,2)*.026&&z>.028
     const sideburn=x>.061&&z>.020&&z<.048&&y<.110
     const edge=sideburn ? Math.min((.048-z)*138,(z-.020)*173) : moustache ? .81 : (.045+Math.pow(x/.06,2)*.026-y)*70
     if(random()>ease(edge))continue
     if(lip<1.02||(!moustache&&!chin&&!sideburn)||y<.014&&z<.049)continue
     const dir=unit([Math.sign(q[0])*(moustache?.24:.18)+random()*.46-.23,-.93,-.26])
     const len=(.45+random()*.91)*(long?.006:lead?.00136:.0012)
     const d=unit(add(dir,n,.46-dot(dir,n)))
     const side=unit(cross(d,n)),m=mix(ids.map(i=>motion(i,true)))
     strip([add(q,n,-.00005),add(q,d,len)],[n,n],[side,side],long?.00021:.000081,7,[m,m])
    }
   }
 }
 const fringe=(points,faces)=>require('./fringe.cjs')(points,faces,hair,strip,random)
 return {scalp,eyes,whiskers,fringe}
}
