// Build dental arches in the same surface as each head. This avoids a
// second draw and keeps the tongue and lower incisors on the jaw morph.
// Run after cast.cjs + principal.cjs. All measurements below are mm.
'use strict';
const fs=require('node:fs'), path=require('node:path');
const raw=path.resolve(__dirname,'../../.build-tools/portraits');
const out=path.join(raw,'performance');
fs.mkdirSync(out,{recursive:true});
const cast=JSON.parse(fs.readFileSync(path.join(raw,'data.json'),'utf8')).cast;
const {abs,min,max,sign,hypot,cos,sin,PI}=Math;
function build(label) {
  const read=(suffix,Type=Float32Array)=>{
    const b=fs.readFileSync(path.join(raw,label+'.'+suffix));
    return new Type(b.buffer,b.byteOffset,b.byteLength/4);
  };
  const src=read('vertices'),elements=read('elements',Int32Array);
  const channels=[0,1,2].map(k=>read('channel'+k));
  const v=[],idx=[],poses=[[],[],[]],ids=new Int32Array(src.length/10);
  let edge;
  for(let j=0;j<src.length;j+=10) {
    const part=src[j+8],i=j/10;
    if(part===5){ids[i]=-1;continue}
    ids[i]=v.length/10;
    v.push(...src.subarray(j,j+10));
    for(let k=0;k<3;k++)poses[k].push(...channels[k].subarray(4*i,4*i+4));
    // Lowest point of the central upper lip in its original atlas.
    if(!part && abs(src[j])<.001 && src[j+2]>.074 && src[j+1]>.025 && src[j+1]<.056 &&
       src[j+6]>.699 && src[j+6]<.79 && src[j+5]>0 && channels[2][4*i+1]>-.006 &&
       (!edge || src[j+4]<edge.n)) {
      edge={y:src[j+1]*1000,z:src[j+2]*1000,n:src[j+4]};
    }
  }
  if(!edge || edge.n>-.72)throw Error('Missing lip landmark for '+label);
  for(const i of elements)if(ids[i]!==-1)idx.push(ids[i]);
  const female=(cast[label]||cast.lead).skin.endsWith('female');
  const width=female?.947:1;
  const height=edge.y;
  const depth=edge.z-4.95;
  function add(x,y,z,n,u,w,slot,jaw=0) {
    const len=hypot(...n)||1;
    v.push(.001*x,.001*y,.001*z,...n.map(c=>c/len),u,w,5,slot);
    poses[0].push(0,0,0,1);
    poses[1].push(0,0,0,0);
    poses[2].push(0,-.0208*jaw,-.0088*jaw,0);
  }
  function quad(a,b,c,d,reverse=false){
    if(reverse)idx.push(a,c,b,a,d,c); else idx.push(a,b,c,a,c,d);
  }
  // Rounded incisal edges and shallow ridges at each interproximal contact.
  // Use a longer central pair above, and narrower incisors below.
  for(const lower of [false,true])for(const side of [-1,1]) {
    const sizes=lower?[5.53,6.07,6.84,7.1,7.1,8.1]:[8.43,6.68,7.54,7.16,7.17,8.6];
    let begin=0;
    const R=(lower?24:26)*width;
    for(let i=0;i<sizes.length;i++){
      const end=begin+sizes[i]*width;
      const start=v.length/10;
      const divisions=8;
      const rows=[[-.01, .76,-1.1,-.85],[.047,.91,-.27,-.36],[.15,.96,-.05,-.09],
                  [.41,1,.06,.018],[.79,.99,-.14,.19],[1,.91,-.53,.35]];
      for(let r=0;r<rows.length;r++)for(let j=0;j<=divisions;j++){
        const [a,taper,offset,normalY]=rows[r];
        const u=j/divisions,across=2*u-1;
        const t=((begin+end)*.5+(end-begin)*.504*across*taper)/R;
        const corner=across**4;
        const margin=(i===2?1.38:.54)*abs(across)**(i===2?1.4:3);
        const dz=offset-.76*corner-.365*across*across;
        const x=side*sin(t)*(R+dz);
        const y=height-(lower?3.6:2.79)+(lower?-1:1)*(a*(lower?10:11.6)+margin*(1-a)
            +(!lower&&i===1?.73:0)+.12*cos(i*2.2+side*.41));
        const recess=label==='clerk'?3.7:0;
        const z=depth-recess-(lower?5.4:0)-(R+4)*(1-cos(t))+dz*cos(t)
            -(lower?3.8:1.6)*a*a;
        const n=t+.64*across**3;
        add(x,y,z,[side*sin(n),normalY*(lower?-1:1),cos(n)],u,a,lower?2:1,lower?1:0);
        const k=v.length/10-1;
        if(j&&r)quad(k-divisions-2,k-divisions-1,k,k-1,(side>0)!==lower);
      }
      // Close the undersides with a bevel, to keep a low camera from
      // seeing the ceiling of the mouth through the incisal edge.
      const back=v.length/10;
      for(let j=0;j<=divisions;j++){
        const k=(start+j)*10;
        add(v[k]*1000,v[k+1]*1000+(lower?-.37:.37),v[k+2]*1000-3.3,
            [0,lower?1:-1,.04],j/divisions,0,lower?2:1,lower?1:0);
        if(j)quad(start+j-1,start+j,back+j,back+j-1,(side<0)!==lower);
      }
      begin=end;
    }
  }
  // A dark curved oral cavity backs the enamel. The tongue remains low
  // during a smile and follows the jaw as the character speaks.
  for(let layer=0;layer<2;layer++){
    const n=18,m=8;
    for(let j=0;j<=m;j++)for(let i=0;i<=n;i++) {
      const u=i/n,w=j/m,x=u*2-1;
      if(layer===0){
        add(x*31,height-31+46*w,depth-22-16*x*x,[x*.5,0,1],u,w,3,.2*(1-w));
      }else{
        add(x*18,height-10.6+6.1*w-2.6*x*x,depth-12-6*w*w-9*x*x,
            [x*.74,.32+w,1],u,w,4,.78);
      }
      const k=v.length/10-1;
      if(i&&j)quad(k-n-2,k-n-1,k,k-1,true);
    }
  }
  if(idx.length%3 || poses.some(p=>p.length!==v.length*.4)||!v.every(Number.isFinite))throw Error(label);
  const write=(suffix,a)=>fs.writeFileSync(path.join(out,label+'.'+suffix),Buffer.from(a.buffer));
  write('elements',new Int32Array(idx));
  write('vertices',new Float32Array(v));
  poses.forEach((p,k)=>write('channel'+k,new Float32Array(p)));
  console.log(label,'incisors',Math.round(height),Math.round(depth),'mm');
}
for(const label of (process.argv.length>2 ? process.argv.slice(2) : [...Object.keys(cast),'finger'])) build(label);
