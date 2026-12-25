extends RefCounted

# Coverage relative to the fair-weather panorama, rainfall, sea fog,
# low-angle sunlight. The second vector carries wind, gusts, bearing, charge.
enum { BREEZE, CLEAR, HIGH, MIST, DRIZZLE, SUNSHOWER, SQUALL, STORM, BREAKS }
const TITLE:=["Trade winds","Clear skies","High cloud","Sea fog","Drizzle","Sunshower","Coastal squall","Thunderstorm","After the rain"]
const AIR:=[
	Vector4(0.,0.,0.,0.),Vector4(-.93,0.,0.,.12),Vector4(.542,0.,.109,0.),
	Vector4(.678,0.,.988,0.),Vector4(.847,.234,.35,0.),Vector4(.168,.408,.048,.79),
	Vector4(.964,.862,.472,0.),Vector4(1.,1.,.274,0.),Vector4(.291,0.,.156,.92)
]
const WIND:=[
	Vector4(1.,.14,0.,0.),Vector4(.648,.065,.251,0.),Vector4(1.105,.167,-.616,0.),
	Vector4(.391,.074,.386,0.),Vector4(.946,.154,-.865,0.),Vector4(1.145,.214,-.27,0.),
	Vector4(1.775,.395,.841,.192),Vector4(1.446,.282,.384,1.),Vector4(.927,.105,.144,0.)
]
const NEXT:=[
	[CLEAR,HIGH,MIST,SUNSHOWER], [BREEZE,HIGH,SUNSHOWER], [MIST,DRIZZLE,SQUALL,BREEZE],
	[HIGH,DRIZZLE,BREEZE], [SQUALL,STORM,SUNSHOWER,BREAKS], [BREAKS,BREEZE,DRIZZLE],
	[STORM,DRIZZLE,BREAKS], [DRIZZLE,SQUALL,BREAKS], [CLEAR,BREEZE,HIGH]
]
const DWELL:=[118.,102.,69.,47.,73.,61.,42.,69.,54.]
const FILM:=[0.,0.,0.,.046,.511,.694,.93,1.,.607]
var phase:=BREEZE
var previous:=BREEZE
var air:Vector4=AIR[BREEZE]
var draft:Vector4=WIND[BREEZE]
var film:=.0
var runoff:=preload("res://scripts/runoff.gd").new()
var elapsed:=.0
var length:=.0
var hold:=98.
var locked:=false
var drift:=Vector2.ZERO
var waves:=.36
var glow:=.0
var discharge:DirectionalLight3D
var step_left:=.0
var wet_clock:=.0
var applied:=-1.
var last_air:=Vector4.INF
var random:=RandomNumberGenerator.new()
var strike_gap:=1.65
var bolt:=Vector4(.0,-1.,.0,.0)
var rain:float:
	get:return air.y

func _init()->void:
	# Separate from traffic spawning, mission rolls and audio shuffles.
	random.randomize()

func caption()->String:
	return TITLE[phase] if locked else "Auto  /  "+TITLE[phase]

func _next()->int:
	var options:Array=NEXT[phase]
	var ix:=random.randi_range(0,options.size()-1)
	if options[ix]==previous:ix=(ix+1)%options.size()
	return options[ix]

func begin(next:int,seconds:float)->void:
	previous=phase
	phase=next
	elapsed=.0
	length=seconds
	hold=DWELL[next]*random.randf_range(.81,1.26)

func select(c:Node3D,camera:Camera3D,which:int,pin:=true)->void:
	locked=pin
	begin(which,.0)
	air=AIR[phase]
	draft=WIND[phase]
	film=FILM[phase]
	runoff.settle(rain,phase==BREAKS)
	runoff.apply(c)
	wet_clock=.0
	c.flash_left=.0
	c.thunder_delay=.0
	glow=.0
	c.storm_countdown=16.
	sync(c,camera,true)

func cycle(c:Node3D,camera:Camera3D,direction:=1)->void:
	var id:=phase+direction
	if id<0:id=TITLE.size()-1
	if id==BREEZE or id>=TITLE.size():
		select(c,camera,BREEZE,false)
	else:
		select(c,camera,id)

func tick(c:Node3D,camera:Camera3D,dt:float,travel:=true,indoors:=false)->void:
	# Position is integrated rather than multiplied by clock time, so
	# picking up speed never makes a cloud jump backwards.
	drift+=Vector2(.845,.387).rotated(draft.z)*dt*.00178*draft.x
	waves=lerpf(waves,clampf((draft.x-.54)*.783,.0,1.),1.-exp(-dt*.081))
	if not locked and travel:
		if elapsed>=length:
			hold-=dt
			if hold<=0.:begin(_next(),random.randf_range(15.,29.))
		if elapsed<length:
			elapsed=minf(length,elapsed+dt)
			var u:=elapsed/length
			# Clouds approach first. Rain starts under cover, then standing
			# water collects in the wheel tracks. Drying takes longer.
			air=AIR[previous].lerp(AIR[phase],smoothstep(.0,.894,u))
			var r:float=AIR[phase].y
			var falling:bool=r<AIR[previous].y
			air.y=lerpf(AIR[previous].y,r,smoothstep(.0 if falling else .224,.675 if falling else .97,u))
			draft=WIND[previous].lerp(WIND[phase],smoothstep(.0,1.,u))
			if elapsed>=length:wet_clock=.0
		elif phase==BREAKS:
			wet_clock+=dt
		var target:float=FILM[phase]
		if phase==BREAKS:target*=1.-.772*smoothstep(4.,48.,wet_clock)
		if rain>.0:target=maxf(target*minf(rain*4.,1.),rain*.96)
		elif AIR[phase].y>.0:target=.0
		film=move_toward(film,target,dt*(.064 if target>film else .014))
	if rain>.02:wet_clock=.0
	runoff.advance(rain,dt,not travel)
	runoff.apply(c)
	step_left-=dt
	if step_left<=.0 or (rain>.02)!=c.wet:
		step_left=.08
		sync(c,camera)
		if indoors and c.rain_sheets:c.rain_sheets.hide()

func sync(c:Node3D,camera:Camera3D,force:=false)->void:
	var changes:bool=(rain>.02)!=c.wet
	# Avoid invalidating shadow maps and the sky during settled weather.
	if force or changes or air!=last_air:
		if changes:
			c._rain_flag(camera,rain>.02)
		else:
			lighting(c)
		if c.rain_sheets and c.wet:
			c.rain_material.set_shader_parameter("strength",.107+rain*.193)
		last_air=air
		RenderingServer.global_shader_parameter_set("gas_front",air)
	if force or changes or absf(applied-film)>.003 or film!=applied and (film==.0 or film==1.):
		for mat:ShaderMaterial in [c.asphalt,c.lot_asphalt,c.lamp_pool_material,c.outer_terrain,
				c.sidewalk,c.facade_sidewalk]+c.paint_materials.values():
			mat.set_shader_parameter("wetness",film)
		if (film>.131)!=(applied>.131):c.forward_lighting.reflections()
		applied=film
	publish()

func publish()->void:
	RenderingServer.global_shader_parameter_set("gas_air",Vector4(drift.x,drift.y,waves,glow))

# A distant sheet of cloud scatters the flash. Keep its bearing locked
# to the channel drawn in the cloud dome, without moving the sun atlas.
func _discharge(c:Node3D)->void:
	if not discharge:
		discharge=DirectionalLight3D.new()
		discharge.name="CloudFlash"
		discharge.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		discharge.light_cull_mask=1
		discharge.light_color=Color("b5caff")
		discharge.light_volumetric_fog_energy=.39
		discharge.light_specular=.46
		discharge.hide()
		c.add_child(discharge)
	discharge.light_energy=glow*1.94
	discharge.visible=glow>.001
	if discharge.visible:
		var axis:=Vector3(bolt.x,bolt.w*.73,bolt.y).normalized()
		discharge.global_basis=Basis.looking_at(-axis)

func lighting(c:Node3D)->void:
	_discharge(c)
	var dark:bool=c.night
	var amber:float=c.low_sun
	var transition:float=0. if dark else c.twilight
	RenderingServer.global_shader_parameter_set("gas_twilight",transition)
	var cover:=clampf(air.x,.0,1.)
	var haze:=air.z
	var light:=air.w
	var f:RefCounted=c.forward_lighting
	var sun:DirectionalLight3D=c.sun
	var fill:DirectionalLight3D=c.fill
	var env:Environment=c.atmosphere
	# The clock flips shop signs at 06:00 and 19:00. Sky and street lighting
	# instead share one continuous day-to-night weight on both renderers.
	var darkness:=1. if dark else transition
	var blue:=Color("1963c8").lerp(Color("483494"),amber).lerp(Color("091037"),darkness)
	var pale:=Color("d4e2eb").lerp(Color("ffab7b"),amber).lerp(Color("42567c"),darkness)
	var cloud:=Color("526487").lerp(Color("6c6b96"),amber).lerp(Color("181e36"),darkness)
	var low:=Color("96a4b7").lerp(Color("847890"),amber).lerp(Color("303c59"),darkness)
	var mist:=Color("bfcbd2").lerp(Color("dbaca3"),amber).lerp(Color("404858"),darkness)
	var zenith:=blue.lerp(cloud,cover).lerp(mist,haze*.54)
	var horizon:=pale.lerp(low,cover).lerp(mist,haze*.799)
	var fog:=Color("88b5ed").lerp(Color("e67885"),amber).lerp(Color("273963"),darkness)
	fog=fog.lerp(low,cover*.76).lerp(mist,haze)
	var shade:=clampf(.489*cover+.527*haze-.185*light,.0,.873)
	var clear:=1.-shade
	var low_angle:=amber*(1.-darkness)
	var altitude:=smoothstep(.18,.36,sun.global_basis.z.y)
	var daylight:=lerpf(1.54,1.57,amber)*lerpf(.86,1.,altitude)*clear
	var moonlight:=.49*(1.-shade*.625)
	var warmth:=Color("fff1db").lerp(Color("ffbd7a"),light).lerp(Color("ffb26e"),amber).lerp(Color("c1d1de"),shade)
	var bounce:=Color("d9e8ff").lerp(Color("d8d0dc"),amber).lerp(Color("c0d3f4"),cover)
	var night_bounce:=Color("c7b0e1").lerp(Color("98a8ff"),cover)
	var day_fill:=lerpf(.39,.41,amber)
	var night_fill:=.29
	var day_ambient:=lerpf(.44,.45,amber)*(1.+.13*shade)+.098*glow
	var night_ambient:=.41*(1.+.13*shade)+.098*glow
	var ambient:=Color("c4d9f4").lerp(Color("c5c7ef"),amber).lerp(mist,.42*shade)
	var moon_ambient:=Color("a3b8d7").lerp(mist,.42*shade)
	var density:=lerpf(.00096,.00156,low_angle)
	if f.active:
		# Apply each grade before interpolation so the last twilight frame
		# matches the first night frame even in rain or a lightning flash.
		daylight*=1.+clear*lerpf(.17,.21,amber)
		moonlight*=1.+clear*.17
		day_fill*=1.-clear*.32
		night_fill*=(1.-clear*.22)*(1.+.14*rain)
		day_ambient*=(1.-clear*.18)*(1.+.066*clear*amber)
		night_ambient*=1.-clear*.26
		moon_ambient=moon_ambient.lerp(Color("79a3ee"),clear*.58)
		bounce=bounce.lerp(Color("9dbbfe"),clear*.46*amber)
		warmth=warmth.lerp(Color("ff9355"),clear*.32*amber)
		night_bounce=night_bounce.lerp(Color("f1b6a1"),.31*rain)
		fog=fog.lerp(Color("183776"),.65*(1.-haze)*darkness)
		# The low sun sets the strength of the warm forward scatter.
		density=lerpf(.00062,.00135,low_angle)+cover*.00125
		if not f.balanced:density*=.68
		env.volumetric_fog_density=lerpf(.00046,.00155,low_angle)+.0017*cover+.0071*haze*haze
		env.volumetric_fog_albedo=Color.WHITE.lerp(mist,haze*.29)
		sun.light_volumetric_fog_energy=lerpf(lerpf(.93,1.55,amber),.72,darkness)
		env.volumetric_fog_anisotropy=lerpf(.31,.52,low_angle)
		env.glow_hdr_threshold=lerpf(lerpf(.98,.91,amber),.73,darkness)
		env.glow_intensity=lerpf(lerpf(.14,.31,amber),.43,darkness)
		env.adjustment_contrast=lerpf(1.08,1.02,darkness)
		env.adjustment_saturation=lerpf(.98,.935,darkness)
		# Fade the overcast moon's shadow before releasing its four maps.
		var moon:=1.-smoothstep(.38,.85,cover)
		sun.shadow_opacity=lerpf(.92,.61*moon,darkness)*(1.-shade*.924)
		var cast:=darkness<1. or moon>.0
		if sun.shadow_enabled!=cast:sun.shadow_enabled=cast
		sun.shadow_blur=lerpf(1.29,1.67,low_angle)+.69*shade
	sun.light_energy=lerpf(daylight,moonlight,darkness)
	sun.light_color=warmth.lerp(Color("89a6ff").lerp(Color("95acdf"),shade),darkness)
	fill.light_energy=lerpf(day_fill,night_fill,darkness)*(1.+.136*cover)
	fill.light_color=bounce.lerp(night_bounce,darkness)
	env.ambient_light_color=ambient.lerp(moon_ambient,darkness)
	env.ambient_light_energy=lerpf(day_ambient,night_ambient,darkness)
	env.fog_light_color=fog
	if glow>.0:
		# Broad sky response for rough clear coats, distant haze and
		# water beyond the reflection grid. Glass resolves the channel.
		zenith=zenith.lerp(Color("a2c1ff"),glow*.21)
		horizon=horizon.lerp(Color("748fcc"),glow*.26)
		env.fog_light_color=env.fog_light_color.lerp(Color("889fdb"),glow*.19)
	env.fog_density=density+.0009*rain+.00062*cover+.0113*haze*haze
	env.fog_sky_affect=haze*.49
	c.skyline.sky_horizon_color=horizon
	c.skyline.sky_top_color=zenith
	var glass_sky:=Color("4774af").lerp(Color("ab637d"),amber).lerp(Color("162445"),darkness)
	c.skyline_buildings.set_shader_parameter("haze",glass_sky)
	c.skyline_buildings.set_shader_parameter("horizon",horizon)
	c.outer_terrain.set_shader_parameter("horizon",horizon)
	c.island.sky(sun.global_basis.z,zenith,horizon,clear*(1.-darkness))

func wind(base:Vector3,time:float)->Vector3:
	var shear:=sin(time*.084)*(.30+.4*rain)
	var gust:=sin(time*.49)+draft.w*.38*sin(time*1.172)
	return base.rotated(Vector3.UP,draft.z+shear)*(draft.x+draft.y*gust)

func lightning(c:Node3D,dt:float)->bool:
	var after:=dt
	if draft.w>.47:c.storm_countdown-=dt
	if c.storm_countdown<=0.:
		after=-c.storm_countdown
		c.storm_countdown=random.randf_range(18.,39.)
		var facing:=Vector2.from_angle(random.randf_range(-PI,PI))
		bolt=Vector4(facing.x,facing.y,random.randf_range(.0,19.),random.randf_range(.457,.833))
		RenderingServer.global_shader_parameter_set("gas_strike",bolt)
		c.flash_left=.447
		strike_gap=random.randf_range(1.38,4.62)
		c.thunder_delay=strike_gap
	if c.flash_left>.0:
		c.flash_left=maxf(.0,c.flash_left-after)
		glow=smoothstep(.0,.397,c.flash_left)*(.725+.275*cos(27.*c.flash_left))
		lighting(c)
		publish()
	if c.thunder_delay>.0:
		c.thunder_delay=maxf(.0,c.thunder_delay-after)
		return c.thunder_delay==.0
	return false

# Timed events own their lighting while they run. Restore the weather front
# at the same point in its transit when the player returns to the street.
func save_front()->Dictionary:
	var state:={}
	for key in [&"phase",&"previous",&"air",&"draft",&"film",&"elapsed",&"length",&"hold",&"locked",&"wet_clock"]:
		state[key]=get(key)
	state[&"drainage"]=runoff.levels
	return state

func resume(c:Node3D,camera:Camera3D,state:Dictionary)->void:
	if state.is_empty():return
	runoff.levels=state[&"drainage"]
	runoff.apply(c)
	state.erase(&"drainage")
	for key in state:set(key,state[key])
	state.clear()
	c.flash_left=.0
	c.thunder_delay=.0
	glow=.0
	sync(c,camera,true)
