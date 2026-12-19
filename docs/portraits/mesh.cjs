const fs=require('fs'),zlib=require('zlib')
const root=require('path').resolve(__dirname,'../../.build-tools/portraits')+'/'
const read=path=>fs.readFileSync(root+path,'utf8')
const mesh=path=>{
 let p=[],uv=[],f=[],groups={}
 let g=''
 for(let line of read(path+'.obj').split(/\r?\n/)){
  let [tag,...data]=line.trim().split(/\s+/)
  if(tag==='v')p.push(data.map(Number))
  if(tag==='vt')uv.push([+data[0],1-data[1]])
  if(tag==='g')g=data[0]
  if(tag==='f'){
    const vs=data.map(o=>o.split('/').map(n=>n-1))
    if(!(g in groups))groups[g]=[]
    groups[g].push(vs)
    if(g==='body'||path!=='base')f.push(vs)
  }
 }
 return {p,uv,f,groups}
}
const base=mesh('base')
const shape=(weights)=>{
 let v=base.p.map(p=>p.slice())
 for(let [label,strength] of Object.entries(weights)){
 let src=zlib.gunzipSync(fs.readFileSync(root+label+'.target.gz')).toString('utf8')
 for(let line of src.split(/\r?\n/)){
 let [i,...a]=line.trim().split(/\s+/).map(Number)
 if(a.length!==3||!Number.isFinite(i))continue
 v[i]=a.map((q,j)=>v[i][j]+q*strength)
 }}
 return v
}
const group=(name,v)=>[...new Set(base.groups[name].flat().map(vi=>vi[0]))].map(i=>v[i])
const extent=ps=>[0,1,2].map(j=>[Math.min(...ps.map(p=>p[j])), Math.max(...ps.map(p=>p[j]))])
const avg=ps=>[0,1,2].map(j=>ps.reduce((s,p)=>s+p[j],0)/ps.length)
const mean=(name,v)=>avg(group(name,v))
module.exports={mesh,base,shape,extent,mean,group,read,root,avg}
