// Gas City crash foley. Source recordings: Kenney, Impact Sounds 1.0 (CC0).
// https://kenney.nl/assets/impact-sounds
// Run with: node docs/crash-studio.cjs /path/to/kenney_impact-sounds.zip /path/to/godot
// The game plays the resulting bank directly. Decoding needs no plug-ins.
const fs = require("node:fs"), path = require("node:path")
const {execFileSync} = require("node:child_process")
const {noise, reseed, wav, SR, TAU} = require("./music-studio.cjs")
const {abs, ceil, exp, max, min, round, sin, sqrt, tanh} = Math
const root = path.resolve(__dirname,"..")
const temp = path.join(root,".build-tools","collision-audio")
fs.mkdirSync(temp,{recursive:true})
if (process.argv.length === 4) {
  const zip = path.join(temp,"impact.zip")
  if (path.resolve(process.argv[2]) !== zip) fs.copyFileSync(process.argv[2],zip)
  fs.writeFileSync(path.join(temp,"project.godot"),"config_version=5\n[application]\nconfig/name=\"Collision Audio Bench\"\n")
  fs.writeFileSync(path.join(temp,"decode.gd"),`extends SceneTree

func _initialize() -> void:
	var archive := ZIPReader.new()
	if archive.open("res://impact.zip") != OK:
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://pcm"))
	for file in archive.get_files():
		if not file.ends_with(".ogg") or not file.begins_with("Audio/"):
			continue
		var clip := AudioStreamOggVorbis.load_from_buffer(archive.read_file(file))
		var source := clip.instantiate_playback()
		source.start()
		var samples := source.mix_audio(AudioServer.get_mix_rate() / 44100.0, ceili(clip.get_length()*44100)+1024)
		var mono := PackedFloat32Array()
		mono.resize(samples.size())
		for i in samples.size():
			mono[i] = (samples[i].x+samples[i].y)*0.5
		var out := FileAccess.open("res://pcm/"+file.get_file().get_basename()+".f32",FileAccess.WRITE)
		out.store_buffer(mono.to_byte_array())
		out.close()
		source.stop()
	archive.close()
	quit()`)
  execFileSync(process.argv[3],["--headless","--audio-driver","Dummy","--path",temp,"--script","res://decode.gd"],{
    stdio:"inherit",env:{...process.env,APPDATA:path.join(temp,"profile"),LOCALAPPDATA:path.join(temp,"local")}
  })
} else if (!fs.existsSync(path.join(temp,"pcm","impactGlass_medium_000.f32"))) {
  throw Error("Pass the Kenney Impact Sounds 1.0 ZIP and Godot 4.7 executable as arguments.")
}
const clips = new Map()
function sample(name,index) {
  const base = name+"_00"+index+".f32"
  if (!clips.has(base)) {
    const raw = fs.readFileSync(path.join(temp,"pcm",base))
    clips.set(base,new Float32Array(raw.buffer,raw.byteOffset,raw.length/4))
  }
  return clips.get(base)
}
const materials = ["vehicle","glass","metal","wood","fabric","plastic","masonry","scrape","roll","skid","foliage"]
const N = round(SR*1.2), takes=6, bank=new Float32Array(N*takes*materials.length)
const rand = (a,b)=>a+(b-a)*(.5+.5*noise())
const seed = 93731
const clamp = v=>max(0,min(1,v))
function render(mat,take) {
  reseed(seed+materials.indexOf(mat)*22313+take*101)
  const hard = take>=3, dst = new Float32Array(N)
  const size = rand(.91,1.05), contact = .0016
  // Resample the recordings at different physical scales. Preserve leading
  // edges but leave a short guard at the splice and end of each cell.
  function layer(name,at,gain,rate=1,cut=1,index=Math.floor(rand(0,5))) {
    const src=sample(name,index), j=round(SR*(at+contact))
    const n=min(N-j,ceil(SR*cut),Math.floor((src.length-1)/rate))
    for(let i=0;i<n;i++) {
      const u=i*rate, k=u|0
      dst[j+i] += (src[k]+(src[k+1]-src[k])*(u-k))*gain*min(1,i/10,(n-i)/180)
    }
  }
  // Falling resonances. Closely spaced doublets model flexing sheet metal.
  function mode(at,hz,gain,life,drop=.02,attack=.0009) {
    const j=round((at+contact)*SR), n=min(N-j,ceil(life*SR*7))
    let phase=rand(0,TAU)
    for(let i=0;i<n;i++) {
      const t=i/SR
      phase+=TAU*hz*(1+drop*exp(-t*47))/SR
      dst[j+i]+=gain*sin(phase)*exp(-t/life)*min(1,t/attack)
    }
  }
  function rub(at,lo,hi,gain,life,attack=.001) {
    const j=round((at+contact)*SR), n=min(N-j,ceil(life*SR*6))
    const a=1-exp(-TAU*hi/SR),b=1-exp(-TAU*lo/SR)
    let l=0,h=0,h2=0
    for(let i=0;i<n;i++) {
      h+=(noise()-h)*a; h2+=(h-h2)*a; l+=(h2-l)*b
      const t=i/SR
      dst[j+i]+=(h2-l)*gain/sqrt(a)*exp(-t/life)*clamp(t/attack)
    }
  }
  function chassis(power) {
    const weight=size*(hard?1:1.5)
    mode(.003,47*weight,.40*power,.078,.91,.005)
    mode(.008,82*weight,.19*power,.064,.23,.003)
    rub(.002,46,310,.66*power,.061,.003)
    rub(0,250,3300,.42*power,.021)
    layer("impactSoft_heavy",.004,.58*power,weight*.79)
    for (const f of [141,194,269,390,541,837]) {
      mode(rand(.002,.024),f*weight,.088*power,rand(.046,.093),rand(-.06,.09))
    }
  }
  function clatter(name,bounces,first,gain,scale) {
    let t=first, gap=rand(.053,.116)
    for(let i=0;i<bounces;i++) {
      layer(name,t,gain,scale*rand(.83,1.12))
      t+=gap; gap*=rand(.62,.81); gain*=rand(.48,.75)
    }
  }
  if(mat==="vehicle") {
    chassis(1.28)
    layer("impactMetal_heavy",.001,.91,size*.72,1,take%5)
    layer("impactPlate_heavy",.013,.91,size*(hard?.62:.91))
    layer("impactTin_medium",.064,.46,size*.77)
    if(hard) {
      // Multiple asynchronous folds in the front clip and rails.
      layer("impactMining",.022,.42,.77*size)
      for(let i=0;i<18;i++) {
        const t=rand(.006,.22)
        layer(i%2?"impactMetal_medium":"impactTin_medium",t,.36*exp(-t*6),rand(.44,1.26),.2)
        rub(t,420,4100,.34*exp(-t*6),rand(.009,.054))
      }
      rub(.023,68,750,.43,.135,.019)
      clatter("impactPlate_medium",4,.24,.24,size*.88)
    } else {
      clatter("impactGeneric_light",2,.11,.23,size)
    }
  } else if(mat==="glass") {
    // A fracture followed by independent small pieces. Decaying inter-bounce
    // intervals let each shard settle at a different moment.
    layer("impactGlass_heavy",.012,.56,1.12*size,1,take%5)
    rub(.019,1830,11700,.54,.035)
    for(let i=0;i<(hard?23:9);i++) {
      let t=rand(.014,.041)+rand(0,1)**2*(hard?.49:.21)
      let interval=rand(.028,.152), gain=rand(.12,.25)*exp(-t*2)
      const hz=rand(1720,5460)
      layer(i%2?"impactGlass_light":"impactGlass_medium",t,gain,rand(.89,1.91))
      for(let j=0;j<4;j++) {
        const decay=rand(.008,.022)
        mode(t,hz,.36*gain,decay,0,.00025)
        mode(t,hz*1.58,.23*gain,decay,0,.00025)
        rub(t,2440,12300,.71*gain,.0028,.0001)
        t+=interval; interval*=.67; gain*=.63
      }
    }
  } else if(mat==="metal") {
    layer("impactMetal_heavy",0,.82,size*(hard?.68:1.02),1,take%5)
    layer("impactPlate_heavy",.008,.82,size*.81)
    layer("impactBell_heavy",.011,.37,size*.52)
    for(const f of [204,292,417,658,917,1202,1996]) {
      mode(.003,size*f,.097,rand(.12,.24),.007)
      mode(.01,size*f*1.008,.07,rand(.071,.23),.01)
    }
    if(hard) clatter("impactMetal_light",5,.115,.34,size*.84)
  } else if(mat==="wood") {
    layer("impactWood_heavy",0,1,size*.82,1,take%5)
    layer("impactPlank_medium",.021,.76,size*.96)
    if(hard) {
      for(let i=0;i<16;i++) {
        const t=rand(.007,.125)
        rub(t,310,4490,.62,rand(.001,.007),.0004)
        mode(t,rand(380,1200),.16,.009)
      }
      clatter("impactWood_medium",4,.21,.33,.86*size)
    } else layer("impactWood_light",.086,.34,size)
  } else if(mat==="fabric") {
    layer("footstep_carpet",0,.89,size*.78,1,take%5)
    layer("impactSoft_medium",.003,.37,.85*size)
    // Tension release, canopy flap and frame rattle.
    for(let i=0;i<6;i++) {
      const t=i*.056+rand(0,.024)
      rub(t,65,430,.87*exp(-t*4),.035,.007)
      rub(t,390,4910,.33*exp(-t*6),.042,.011)
    }
    layer("impactTin_medium",.042,.17,size*1.47)
    if(hard) clatter("impactMetal_light",3,.19,.23,1.26*size)
  } else if(mat==="plastic") {
    layer("impactGeneric_light",0,.86,size*.88,1,take%5)
    layer("impactTin_medium",.014,.42,size*.89)
    for(let f of [176,354,502,740]) mode(.004,f*size,.18,.034,.17)
    clatter("impactGeneric_light",hard?6:2,hard?.17:.067,.47,size*1.32)
  } else if(mat==="masonry") {
    chassis(1.4)
    layer("impactMining",.005,.65,size*.63,1,take%5)
    layer("footstep_concrete",0,.78,size*.58)
    rub(.019,66,709,.5,.13,.026)
    if(hard) {
      layer("impactPlate_medium",.014,.57,size*.69)
      for(let i=0;i<27;i++) {
        const t=rand(.036,.53)
        layer("footstep_concrete",t,.24*exp(-t*4),rand(1.2,2))
        rub(t,923,6300,.31*exp(-t*3),.014)
      }
    }
  } else if(mat==="scrape") {
    const duration=hard?.45:.24
    let t=0
    while(t<duration) {
      const gain=rand(.33,.99)*min(1,(duration-t)*8)
      rub(t,212,3190,gain,.021,.003)
      rub(t,1020,8960,gain*.41,.014)
      mode(t,221*size,gain*.28,.036,.13)
      mode(t,1780*size,gain*.095,.026,.01)
      if(noise()>.4) layer("impactMetal_light",t,gain*.25,size*.75)
      t+=rand(.007,.023)
    }
  } else if(mat==="roll") {
    chassis(1.65)
    layer("impactPunch_heavy",0,.62,size*.79,1,take%5)
    layer("impactPlate_heavy",.005,.57,size*.76)
    layer("impactSoft_heavy",.084,.48,size*.71)
    mode(.108,51*size,.41,.089,.17)
    clatter("impactTin_medium",3,hard?.205:.13,hard?.34:.18,size*.68)
  } else if(mat==="skid") {
    let phase=0,rough=0,fluctuation=0
    const duration=hard?.62:.38
    for(let i=0;i<ceil(duration*SR);i++) {
      const u=i/(duration*SR)
      rough+=(noise()-rough)*.11
      fluctuation+=(noise()-fluctuation)*.014
      const hz=887*size*(1-.26*u+.05*sin(u*18)+fluctuation*.53+rough*.21)
      phase+=TAU*hz/SR
      const env=clamp(u*19)*clamp((1-u)*5)
      dst[i]+=env*(.23*sin(phase)+.12*sin(phase*1.016)+.05*sin(phase*2)+.94*rough)
    }
    for(let i=0;i<17;i++) rub(i*duration/18,290,4610,.16,.031,.019)
  } else if(mat==="foliage") {
    layer("footstep_grass",0,.69,size*.93,1,take%5)
    layer("footstep_grass",.065,.57,size*1.31)
    rub(.012,210,3080,.55,.12,.06)
    for(let i=0;i<37;i++) {
      const t=rand(.018,.46)
      rub(t,760,8600,.19*exp(-t*3.9),rand(.005,.027),.002)
    }
    if(hard) layer("impactWood_light",.05,.43,size*.83)
  }
  // A short spray of wall returns around the dry hit. Keep it mono until
  // the game's 3D panner knows the camera and contact positions.
  const dry=dst.slice()
  for(let j=0;j<28;j++) {
    const dt=rand(.014,.21), offset=round(dt*SR), gain=noise()*.17*exp(-dt*9)
    let reflected=0
    for(let i=offset;i<N;i++) {
      reflected+=.61*(dry[i-offset]-reflected)
      dst[i]+=gain*reflected
    }
  }
  // Remove rumble below 28 Hz and manage crest factor using the loudest
  // short window, without bringing up the quiet tail at the end.
  let dc=0, peak=0, windowEnergy=0, peakEnergy=0
  const width=round(.084*SR)
  for(let i=0;i<N;i++) {
    dc+=.004*(dst[i]-dc)
    dst[i]=(dst[i]-dc)*min(1,(N-i-1)/2600)
    peak=max(peak,abs(dst[i]))
    windowEnergy+=dst[i]**2-(i>=width?dst[i-width]**2:0)
    peakEnergy=max(peakEnergy,windowEnergy)
  }
  const gain=min(2.6/peak,.253/sqrt(peakEnergy/width))
  for(let i=0;i<N;i++) dst[i]=.925*tanh(gain*dst[i])
  return dst
}
materials.forEach((material,m)=>{
  for(let t=0;t<takes;t++) bank.set(render(material,t),N*(m*takes+t))
})
wav(path.join(root,"assets","street-impacts.wav"),[bank],SR)
