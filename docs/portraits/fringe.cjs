// Determine the actual open hem of a single-shell cut in model space.
// UV seams split vertex indices later, so they cannot create false ends.
module.exports = function fringe(points, faces, hairstyle, strip, random) {
  const edges = new Map()
  for(const face of faces) for(let i=0;i<face.length;i++) {
    const a=face[i][0], b=face[(i+1)%face.length][0]
    const key=Math.min(a,b)+':'+Math.max(a,b)
    if(edges.has(key))edges.delete(key)
    else edges.set(key,[a,b])
  }
  if(!edges.size) throw Error('No fringe on '+hairstyle)
  const add=(a,b,w=1)=>a.map((v,i)=>v+b[i]*w)
  const mix=(a,b,t)=>add(a,add(b,a,-1),t)
  const unit=a=>{ const k=Math.hypot(...a)||1;return a.map(x=>x/k) }
  const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0)
  const cross=(a,b)=>a.map((v,i)=>a[(i+1)%3]*b[(i+2)%3]-a[(i+2)%3]*b[(i+1)%3])
  const saturate=x=>Math.min(1,Math.max(0,x))
  const depth=points.map(()=>.032)
  const asymmetric=hairstyle==='short03'
  for(const [i,j] of edges.values()){
    const a=points[i], b=points[j], ab=add(b,a,-1)
    const span=dot(ab,ab)
    if(span<1e-12) continue
    for(let k=0;k<points.length;k++){
      const ap=add(points[k],a,-1)
      const d=add(ap,ab,-saturate(dot(ap,ab)/span))
      depth[k]=Math.min(depth[k],Math.hypot(...d))
    }
    const count=Math.ceil(Math.sqrt(span)*(a[2]>.06?1630:790))
    for(let index=0;index<count;index++){
      const base=mix(a,b,(index+random())/count)
      const [x,y,z]=base
      if(!asymmetric && (z<.05 || y<.12))continue
      if(asymmetric && z<.054 && y<.103)continue
      const front=saturate((z-.041)/.048)
      const side=saturate((Math.abs(x)-.044)/.031)
      const bend=Math.sin(195*x+113*z+177*y+1.3)
      const wave=.59*Math.sin(x*363+1.4)+.41*Math.sin(810*x-.7)
      const sweep=asymmetric?-.84:-.34
      const roll=asymmetric?saturate((x-.025)/.019):0
      const xdir=(sweep+roll*1.38+.22*bend)*front+.27*side*Math.sign(x)
      const normal=unit([x*1.37,(y-.122)*.49,z])
      const down=[xdir+.12*(random()-.5),-1,-.31*side+.08*wave]
      const axis=unit(add(down,normal,-dot(down,normal)))
      const width=unit(cross(axis,normal))
      const fine=random()<.37
      const arc=(.001+.001*random())*(1+front*.35)
      const start=.010+.005*random()
      let length=(.003+.006*front+.0027*bend+.002*wave)*(.52+.83*random())
      if(fine)length+=.0026
      length*=asymmetric?.68:.38
      if(!asymmetric){
        base[1]+=.0128
        base[2]+=.0041
      }
      // Leave the eyes free as the brow raises.
      if(z>.062 && y<.139)length=Math.min(length,.002+Math.max(0,y-.131))
      const curve=(bend*.0019+wave*.0011+random()*.0012-.0006)
      const locks=[],sides=[],normals=[]
      for(let l=0;l<=5;l++){
        const t=l/5, forward=(start+length)*t-start
        const loft=arc*Math.sin(t*2.8)+.00043*t-.0032*(1-t)**3
        const offset=curve*Math.sin(3.95*t+.12)
        locks.push(add(add(add(base,normal,loft),axis,forward),width,offset))
        normals.push(unit(add(normal,axis,.49*(t-.31))))
        sides.push(unit(add(width,normal,.56*bend*(t-.46))))
      }
      strip(locks,normals,sides,(fine?.000149:.00054)*(.61+.81*random()),8,null)
    }
  }
  return depth
}
