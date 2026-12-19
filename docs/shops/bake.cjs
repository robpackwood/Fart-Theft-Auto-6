// node docs/shops/bake.cjs [optional shop indices]
// The 24 stores stay in island_signs.res order. Unused alpha is glass.
const fs=require("fs"),zlib=require("zlib"),path=require("path")
const dir=path.resolve(__dirname,"../../.build-tools/displays")
const {W,H,start,finish}=require('./shelf.cjs')
const stock=require('./stock.cjs')
fs.mkdirSync(dir,{recursive:true})
const crc=Array.from({length:256},(_,v)=>{for(let i=0;i<8;i++)v=(v>>>1)^((v&1)?0xedb88320:0);return v})
function png(w,h,rgba){
 const tag=(name,bin)=>{
  const block=Buffer.alloc(bin.length+12)
  block.writeUInt32BE(bin.length);block.write(name,4);bin.copy(block,8)
  let hash=-1
  for(const value of block.subarray(4,-4))hash=crc[(hash^value)&255]^(hash>>>8)
  block.writeUInt32BE((~hash)>>>0,8+bin.length);return block
 }
 const head=Buffer.from([0,0,0,0,0,0,0,0,8,6,0,0,0]);head.writeUInt32BE(w);head.writeUInt32BE(h,4)
 const raw=Buffer.alloc(h*(w*4+1))
 for(let j=0;j<h;j++)rgba.copy(raw,1+j*(w*4+1),j*4*w,(j+1)*4*w)
 return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),tag('IHDR',head),tag('IDAT',zlib.deflateSync(raw)),tag('IEND',Buffer.alloc(0))])
}
const ids=process.argv.slice(2).map(Number)
if(ids.some(id=>!Number.isInteger(id)||id<0||id>=24))throw Error("Shop indices must be integers from 0 through 23")
const atlas=Buffer.alloc(W*H*4*24)
for(let id=0;id<24;id++){
 const target=path.join(dir,'goods'+id)
 const rebuild=!ids.length || ids.includes(id) || !fs.existsSync(target+'.bin')
 if(rebuild){
  start(id)
  if(!stock[id])throw Error('Undefined shop '+id)
  stock[id]()
  const pixels=finish()
  fs.writeFileSync(target+'.bin',pixels)
  fs.writeFileSync(target+'.png',png(W,H,pixels))
  console.log('Built display',id)
 }
 const part=fs.readFileSync(target+'.bin')
 if(part.length!==W*H*4)throw Error('Wrong size '+id)
 for(let y=0;y<H;y++)part.copy(atlas,((Math.floor(id/4)*H+y)*W*4+(id%4)*W)*4,y*W*4,(y+1)*W*4)
}
fs.writeFileSync(path.join(dir,'market.rgba'),atlas)
