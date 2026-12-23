// node docs/ocean-spectrum.cjs
// Periodic short-wave slopes (RG), foam strand density (B) and water
// height (A). Numerical data, read without the source_color conversion.
// The long waves and breaking geometry are animated in open_ocean.gdshader.
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib')
const n=1024,area=n*n
let state=306127
function next(){state=Math.imul(state,1664525)+1013904223>>>0;return (state+.5)/4294967296}
function gaussian(){return Math.sqrt(-2*Math.log(next()))*Math.cos(2*Math.PI*next())}
const re=new Float64Array(area),im=new Float64Array(area)
function fft(at,inc){
  for(let i=1,j=0;i<n;i++){
    let k=n/2
    while((j&k)!==0){j^=k;k>>=1}
    j^=k
    if(i<j){
      const a=at+i*inc,b=at+j*inc,r=re[a],v=im[a]
      re[a]=re[b];im[a]=im[b];re[b]=r;im[b]=v
    }
  }
  for(let width=2;width<=n;width*=2){
    const theta=2*Math.PI/width
    for(let j=0;j<width/2;j++){
      const c=Math.cos(theta*j),s=Math.sin(theta*j)
      for(let k=j;k<n;k+=width){
        const a=at+k*inc,b=a+width/2*inc
        const r=c*re[b]-s*im[b],v=s*re[b]+c*im[b]
        re[b]=re[a]-r;im[b]=im[a]-v;re[a]+=r;im[a]+=v
      }
    }
  }
}
// The real and imaginary components after transformation are two
// independent realisations of the same directional wave spectrum.
for(let i=0;i<area;i++){
  let x=i%n,y=i>>10
  if(x>n/2)x-=n
  if(y>n/2)y-=n
  const k=x*x+y*y
  if(!k)continue
  const alignment=(.62*x+.7846*y)**2/k
  const power=Math.exp(-74/k-k/54000)*(.18+.82*alignment)/k**2
  re[i]=gaussian()*Math.sqrt(power);im[i]=gaussian()*Math.sqrt(power)
}
for(let i=0;i<n;i++)fft(i*n,1)
for(let i=0;i<n;i++)fft(i,n)
const lookup=(ar,x,y)=>ar[(x&1023)+(y&1023)*n]
const rms=ar=>Math.sqrt(ar.reduce((sum,v)=>sum+v*v,0)/ar.length)
const s=rms(re),t=rms(im)
const sx=new Float32Array(area),sy=new Float32Array(area)
for(let j=0;j<area;j++){
  let x=j%n,y=j>>10
  sx[j]=lookup(re,x+1,y)-lookup(re,x-1,y)
  sy[j]=lookup(re,x,y+1)-lookup(re,x,y-1)
}
const dx=rms(sx),dy=rms(sy)
const sites=Array.from({length:128*128},()=>[next(),next()])
function cells(px,py,count){
  const x=Math.floor(px*count),y=Math.floor(py*count)
  let a=10,b=10
  for(let i=x-1;i<=x+1;i++)for(let j=y-1;j<=y+1;j++){
    const point=sites[(i&(count-1))+(j&(count-1))*128]
    let r=(px*count-i-point[0])**2+(py*count-j-point[1])**2
    if(r<a){b=a;a=r}else if(r<b)b=r
  }
  return Math.exp(-Math.abs(Math.sqrt(b)-Math.sqrt(a))*9)
}
const bytes=Buffer.alloc(area*4+n)
const byte=f=>Math.max(0,Math.min(255,Math.round(255*f)))
for(let j=0;j<area;j++){
  let x=j%n,y=j>>10
  const u=x/n+.0042*im[j]/t,v=y/n+.0042*re[j]/s
  let lace=.55*cells(u,v,32)+.33*cells(u,v,64)+.26*cells(u,v,128)
  const index=j*4+y+1
  bytes[index]=byte(.5+sx[j]*.18/dx)
  bytes[index+1]=byte(.5+sy[j]*.18/dy)
  bytes[index+2]=byte(.077+lace+.074*im[j]/t+.033*gaussian())
  bytes[index+3]=byte(.5+re[j]*.168/s)
}
function uint(v){const b=Buffer.alloc(4);b.writeUInt32BE(v>>>0);return b}
function chunk(kind,payload){
  const data=Buffer.concat([Buffer.from(kind),payload])
  let crc=-1
  for(const c of data){crc^=c;for(let j=0;j<8;j++)crc=(crc>>>1)^((crc&1)?0xedb88320:0)}
  return Buffer.concat([uint(payload.length),data,uint(~crc)])
}
const png=Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),
  chunk('IHDR',Buffer.concat([uint(n),uint(n),Buffer.from([8,6,0,0,0])])),
  chunk('IDAT',zlib.deflateSync(bytes)),chunk('IEND',Buffer.alloc(0))])
fs.writeFileSync(path.join(__dirname,'../assets/materials/sea_field.png'),png)
console.log(n+'×'+n+' ocean data, '+png.length+' bytes')
