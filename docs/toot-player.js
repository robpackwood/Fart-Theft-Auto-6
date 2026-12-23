'use strict'
const by=id=>document.getElementById(id)
const rate=44100, tempos=[90,120,150]
const banks=['Street','Second wind','Motor mouth','Showtime']
const colors=['#4ce8cc','#ff92b0','#ffca50','#bbabff']
const raw=atob(pcm)
const bytes=new Uint8Array(raw.length)
for(let i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i)
const view=new DataView(bytes.buffer)
const pads=[],steps=[],tabs=[],meter=[]
for(const clip of sounds){
  clip.wave=new Float32Array(clip.length)
  for(let n=0;n<clip.length;n++)clip.wave[n]=view.getInt16((n+clip.start)*2,true)/32768
}
let context,analyser,levels,loop,begin,stepTime,tempo=120,selected=0,bank=0,adding=false,pattern=[],voices=[],animating=false
function spacing(){return Math.round(60*rate/tempo)}
function compose(seq){
  if(seq.length===0)return sounds[selected].wave
  const step=spacing(),n=step*seq.length
  const data=new Float32Array(n)
  for(const [k,index] of seq.entries()){
    const wave=sounds[index].wave
    for(let j=0;j<Math.min(n,wave.length);j++){
      const a=Math.min(1,(n-1-j)/440)
      data[(step*k+j)%n]+=wave[j]*a
    }
  }
  let peak=.9
  for(const x of data)peak=Math.max(peak,Math.abs(x))
  for(let j=0;j<n;j++)data[j]*=.85/peak
  return data
}
function makeWav(samples){
  const buf=new ArrayBuffer(44+2*samples.length),v=new DataView(buf)
  function text(i,s){for(const c of s)v.setUint8(i++,c.charCodeAt(0))}
  const long=(i,n)=>v.setUint32(i,n,true),short=(i,n)=>v.setUint16(i,n,true)
  text(0,'RIFF');long(4,buf.byteLength-8);text(8,'WAVEfmt ');long(16,16)
  short(20,1);short(22,1);long(24,rate);long(28,rate*2);short(32,2);short(34,16)
  text(36,'data');long(40,2*samples.length)
  for(let i=0;i<samples.length;i++)v.setInt16(44+2*i,Math.round(samples[i]*32767),true)
  return buf
}
function show(msg){by('message').textContent=msg}
function eq(){
  if(!context)return
  analyser.getByteFrequencyData(levels)
  for(const [i,b] of meter.entries()){
    let peak=0
    for(let j=i*2;j<i*2+2;j++)peak=Math.max(peak,levels[j])
    b.style.height=(3+peak*37/255)+'px'
  }
  if(loop){
    const k=Math.floor((context.currentTime-begin)/stepTime)%pattern.length
    for(let j=0;j<8;j++)steps[j].classList.toggle('beat',j===k)
  }
  if(loop||voices.length||levels.some(x=>x>4))requestAnimationFrame(eq)
  else animating=false
}
function voice(data,repeat=false){
  try {
    if(!context){
      context=new (window.AudioContext||window.webkitAudioContext)()
      analyser=context.createAnalyser()
      analyser.fftSize=512
      analyser.smoothingTimeConstant=.6
      levels=new Uint8Array(analyser.frequencyBinCount)
      const gain=context.createGain()
      gain.gain.value=.68
      const guard=context.createDynamicsCompressor()
      guard.threshold.value=-5
      guard.knee.value=3
      gain.connect(guard)
      guard.connect(analyser)
      analyser.connect(context.destination)
      context.outputNode=gain
    }
    if(context.state!=='running')context.resume().catch(()=>show('Allow audio in this browser to hear the pads.'))
    const buffer=context.createBuffer(1,data.length,rate)
    buffer.getChannelData(0).set(data)
    const source=context.createBufferSource()
    source.buffer=buffer
    source.loop=repeat
    source.connect(context.outputNode)
    source.onended=()=>{source.disconnect();voices=voices.filter(v=>v!==source)}
    if(!repeat){
      if(voices.length===4)voices.shift().stop()
      voices.push(source)
    }
    source.start()
    if(!animating){animating=true;requestAnimationFrame(eq)}
    return source
  }catch(e){
    show('This browser could not start audio. Save WAV to hear the selected sound.')
    return null
  }
}
function stop(){
  if(loop)loop.stop()
  loop=null
  for(const v of voices)v.stop()
  voices=[]
  for(const s of steps)s.classList.remove('beat')
}
function toggle(){
  if(loop){stop();refresh();return}
  if(!pattern.length){hit(selected);return}
  stop()
  adding=false
  loop=voice(compose(pattern),true)
  if(!loop)return
  begin=context.currentTime
  stepTime=spacing()/rate
  refresh()
}
function button(parent,action){
  const b=document.createElement('button')
  b.onclick=action
  by(parent).append(b)
  return b
}
function flag(btn,on){btn.setAttribute('aria-pressed',String(on))}
function refresh(){
  const clip=sounds[selected]
  by('active').textContent='Pad '+String(selected+1).padStart(2,'0')+' · '+clip.label
  by('readout').textContent=clip.caption
  by('undo').disabled=!pattern.length
  flag(by('build'),adding)
  flag(by('run'),!!loop)
  by('build').textContent=adding?'Finish':pattern.length===8?'New loop':'Build loop'
  by('run').textContent=loop?'Stop':'Play'
  by('tempo').textContent=tempo+' BPM'
  for(const [i,b] of pads.entries())flag(b,i+bank*10===selected)
  for(let i=0;i<8;i++){
    const b=steps[i],has=i<pattern.length
    b.classList.toggle('loaded',has)
    b.classList.toggle('next',i===pattern.length&&adding)
    b.innerHTML='<small>0'+(i+1)+'</small>'+(has?sounds[pattern[i]].label:'+')
    b.title=has?'Play this beat':'Add the selected sound'
    b.setAttribute('aria-label','Beat '+(i+1)+(has?' · '+sounds[pattern[i]].label:' · Add selected sound'))
  }
  const n=pattern.length
  if(loop)show('Playing '+n+' beats. Tap a pad to play along.')
  else if(adding)show('Tap pads to add beats. '+n+' / 8')
  else if(n)show(n+' / 8 beats. Save WAV exports your loop.')
  else show('Tap any pad to try it. Save WAV exports the selected sound.')
}
function hit(index){
  selected=index
  if(adding&&pattern.length<8){
    pattern.push(index)
    if(pattern.length===8)adding=false
  }
  if(Math.floor(index/10)===bank){
    const b=pads[index%10]
    b.classList.add('fired')
    clearTimeout(b.timer)
    b.timer=setTimeout(()=>b.classList.remove('fired'),140)
  }
  refresh()
  voice(sounds[index].wave)
}
function selectBank(n){
  bank=(n+4)%4
  by('banks').style.setProperty('--tone',colors[bank])
  by('pads').style.setProperty('--tone',colors[bank])
  tabs.forEach((b,k)=>flag(b,k===bank))
  for(let i=0;i<10;i++){
    const clip=sounds[bank*10+i],b=pads[i]
    b.title=clip.caption
    b.classList.remove('fired')
    b.innerHTML='<small><span>'+((i+1)%10)+'</span><span>'+ (clip.length/rate).toFixed(2)+' s</span></small><strong>'+clip.label+'</strong><svg aria-hidden="true" viewBox="0 0 165 28" preserveAspectRatio="none"><path d="'+clip.bars+'" fill="currentColor"/></svg>'
    b.setAttribute('aria-label','Pad '+((i+1)%10)+' · '+clip.label)
  }
  refresh()
}
for(const [k,name] of banks.entries()){
  const tab=button('banks',()=>selectBank(k))
  tab.textContent=name
  tabs.push(tab)
}
for(let i=0;i<10;i++){
  const b=button('pads',()=>hit(bank*10+i))
  b.className='pad'
  pads.push(b)
}
for(let i=0;i<8;i++){
  steps.push(button('sequence',()=>{
    const full=i<pattern.length
    if(full){
      const k=pattern[i]
      selectBank(Math.floor(k/10))
      selected=k
      voice(sounds[k].wave)
    } else {
      stop()
      pattern.push(selected)
      if(pattern.length===8)adding=false
      voice(sounds[selected].wave)
    }
    refresh()
  }))
}
for(let i=0;i<10;i++){
  const bar=document.createElement('b')
  by('eq').append(bar)
  meter.push(bar)
}
by('build').onclick=()=>{
  stop()
  if(pattern.length===8)pattern=[]
  adding=!adding
  refresh()
}
by('run').onclick=toggle
by('undo').onclick=()=>{stop();pattern.pop();refresh()}
by('tempo').onclick=()=>{
  tempo=tempos[(tempos.indexOf(tempo)+1)%3]
  if(loop){stop();toggle()}
  refresh()
}
by('riff').onclick=()=>{
  stop()
  const at=zone=>zone[Math.floor(Math.random()*zone.length)]
  const a=at([1,5,21,25,28,33]),b=at([2,4,11,15,17,24,32])
  pattern=[a,b,a,at([3,10,12,29,34]),a,b,at([8,13,14,27,35]),at([6,16,18,19,36])]
  toggle()
}
by('download').onclick=()=>{
  const data=makeWav(compose(pattern))
  const url=URL.createObjectURL(new Blob([data],{type:'audio/wav'}))
  const a=document.createElement('a')
  a.href=url
  a.download='Gas-City-'+(pattern.length?'Loop-'+tempo:sounds[selected].id)+'.wav'
  document.body.appendChild(a)
  a.click()
  a.remove()
  setTimeout(()=>URL.revokeObjectURL(url),5000)
}
document.addEventListener('keydown',e=>{
  if(e.metaKey||e.altKey||e.ctrlKey||e.repeat)return
  const digit='1234567890'.indexOf(e.key)
  if(digit!==-1)hit(bank*10+digit)
  else switch(e.key.toLowerCase()){
    case 'q':selectBank(bank-1);break
    case 'e':selectBank(bank+1);break
    case 'r':by('build').click();break
    case 'p':toggle();break
    case 'backspace':by('undo').click();break
    case 'escape':stop();adding=false;refresh();break
    default:return
  }
  e.preventDefault()
})
document.addEventListener('visibilitychange',()=>{if(document.hidden){stop();refresh()}})
selectBank(0)
