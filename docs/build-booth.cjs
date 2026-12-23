// Creates a self-contained preview with identical PCM, pad order and captions.
// Run from the project root after generating the game's sound bank.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const root=path.resolve(__dirname,'..')
const read=p=>fs.readFileSync(path.join(root,p),'utf8')
const metadata=read('scripts/raspberry_bank.gd')
const names=read('scripts/raspberries.gd').split('const NAMES := {')[1].split('}')[0]
const wav=fs.readFileSync(path.join(root,'assets/raspberries.wav'))
assert.equal(wav.toString('ascii',8,12),'WAVE')
assert.equal(wav.toString('ascii',36,40),'data')
assert.equal(wav.readUInt32LE(24),44100)
assert.equal(wav.readUInt16LE(22),1)
assert.equal(wav.readUInt16LE(34),16)
const bank=wav.subarray(44)
const matches=(s,re)=>[...s.matchAll(re)].map(m=>m.slice(1))
const clips=Object.fromEntries(matches(metadata,/&"(\w+)": Vector2i\((\d+), (\d+)\)/g).map(([key,x,n])=>[key,[+x,+n]]))
const labels=s=>matches(s,/&"(\w+)":\s*"([^"<>]+)"/g)
const captions=Object.fromEntries(labels(metadata))
const sounds=labels(names).map(([id,label])=>{
  const [start,length]=clips[id]
  const caption=captions[id]
  assert(caption)
  let bars=''
  for(let k=0;k<55;k++){
    let peak=0
    for(let i=Math.floor(k*length/55);i<Math.floor((k+1)*length/55);i++)peak=Math.max(peak,Math.abs(bank.readInt16LE(2*(start+i))))
    const h=Math.max(1,Math.round(peak/1120))
    bars+='M'+(3*k)+','+(14-h/2)+'h2v'+h+'h-2z'
  }
  return {id,label,caption,start,length,bars}
})
assert.equal(new Set(sounds.map(s=>s.id)).size,40)
assert.equal(sounds.reduce((n,clip)=>n+clip.length,0)*2,bank.length)
const html=read('docs/toot-booth.html')
  .replace('__SOUNDS__',()=>JSON.stringify(sounds))
  .replace('__AUDIO__',()=>JSON.stringify(bank.toString('base64')))
  .replace('__PLAYER__',()=>read('docs/toot-player.js'))
assert(!html.includes('__AUDIO__')&&!html.includes('__PLAYER__')&&!html.includes('__SOUNDS__'))
fs.mkdirSync(path.join(root,'dist'),{recursive:true})
const dest=path.join(root,'dist/GasCity-Toot-Booth.html')
fs.writeFileSync(dest,html)
console.log('Built',dest,sounds.length,'pads',Buffer.byteLength(html),'bytes')
