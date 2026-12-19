// Vector and radial fit operations for the principal and street cuts.
'use strict';
const {sin,cos,min,max,hypot,abs}=Math;
const cross=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d];
const dot=([a,b,c],[d,e,f])=>a*d+b*e+c*f;
const minus=(a,b)=>a.map((v,i)=>v-b[i]);
const add=(a,b,t=1)=>a.map((v,i)=>v+t*b[i]);
const unit=a=>{let m=hypot(...a)||1; return a.map(x=>x/m)};
const smooth=(a,b,v)=>{let t=max(0,min(1,(v-a)/(b-a)));return t*t*(3-2*t)};
const center=[0,.127,.007];
const coord=(p,i)=>[p[i],p[i+1],p[i+2]];
const direction=(theta,phi)=>unit([.08*sin(theta)*cos(phi),.106*sin(phi),.103*cos(theta)*cos(phi)]);
const radial=p=>unit([(p[0]-center[0])*1.44,p[1]-center[1],p[2]-center[2]]);

// For every triangle, solve [a b c]^-1 once. A ray direction inside
// the spherical triangle has three positive barycentric weights.
function shell(vertices,indices,lower=.126) {
  const faces=[];
  for(let i=0;i<indices.length;i+=3){
    const a=indices[i]*10,b=indices[i+1]*10,c=indices[i+2]*10;
    if(vertices[a+8]!==0||max(vertices[a+1],vertices[b+1],vertices[c+1])<lower)continue;
    const A=minus(coord(vertices,a),center),B=minus(coord(vertices,b),center),C=minus(coord(vertices,c),center);
    const u=cross(B,C), v=cross(C,A), w=cross(A,B);
    const determinant=dot(A,u);
    if(abs(determinant)<1e-11)continue;
    faces.push([...u,...v,...w].map(k=>k/determinant));
  }
  return d=>{
    const [x,y,z]=d;
    let distance=.0;
    for(let i=0;i<faces.length;i++) {
      const m=faces[i],u=x*m[0]+y*m[1]+z*m[2];
      if(u<-.00001)continue;
      const v=x*m[3]+y*m[4]+z*m[5];
      if(v<-.00001)continue;
      const w=x*m[6]+y*m[7]+z*m[8];
      if(w<-.00001)continue;
      distance=max(distance,1/(u+v+w));
    }
    if(distance<.05 || distance>.15)return null;
    return add(center,d,distance);
  };
}

module.exports={cross,dot,minus,add,unit,smooth,shell,radial,direction};
