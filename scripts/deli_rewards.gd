extends RefCounted

# Flo puts the recovered clock on tip-jar duty. Dot's toaster runs on
# emergency power. Both can be tested while walking around the shop.
const Kit:=preload("res://scripts/breezy_pines.gd")
const Mill:=preload("res://scripts/cuckoo.gd")
const POWER:=Vector3(-.747,1.079,.119)
const TIME:=Vector3(.339,1.079,-.364)
const JAR:=Vector3(.243,1.079,.187)
var safe:Node3D
var power:Node3D
var jar:MeshInstance3D
var bob:MeshInstance3D
var clock:MeshInstance3D
var bird:=Mill.new()
var toast:MeshInstance3D
var second:MeshInstance3D
var close_up:=false
var lever:MeshInstance3D
var voices:Dictionary={}
var elapsed:=-1.

func _sound(key:String,where:Node3D,point:Vector3,clip:AudioStream,db:float)->void:
	var voice:=AudioStreamPlayer3D.new()
	voice.position=point
	voice.stream=clip
	voice.max_distance=11.
	voice.unit_size=3.43
	voice.volume_db=db
	where.add_child(voice)
	voices[key]=voice

func _clock(room:Node3D,mat:Material)->void:
	safe=Node3D.new()
	safe.name="Paid by the hour"
	room.add_child(safe)
	var money:=Kit.new()
	money.loot(0)
	jar=money.mount(safe,mat,JAR)
	money._sign(jar,"TIPS",Vector3(.0,.184,.164),.081,.223,Kit.INK)
	jar.scale=Vector3.ONE*.694
	var alarm:=Kit.new()
	alarm.loot(2)
	clock=alarm.mount(safe,mat,TIME)
	clock.scale=Vector3.ONE*.357
	clock.rotation.y=-.178
	bird.make(clock,mat)
	var brass:=Kit.new()
	brass.pendulum()
	bob=brass.mount(clock,mat,Vector3(.0,1.154,.188))
	_sound("coins",safe,JAR,preload("res://assets/odd_jobs/coins.ogg"),-12.)
	_sound("bird",safe,TIME+Vector3.UP*.68,preload("res://assets/odd_jobs/cuckoo.ogg"),-7.)

func _toaster(room:Node3D,mat:Material)->void:
	power=Node3D.new()
	power.name="Wind power"
	power.position=POWER
	room.add_child(power)
	var oven:=Kit.new()
	oven.pad_mesh(Vector3(0,.053,0),Vector3(.429,.074,.259),Kit.ONYX,Kit.PADDING,.031)
	oven.pad_mesh(Vector3(0,.168,0),Vector3(.408,.238,.246),Kit.ROSE,Kit.STEELWORK,.047)
	oven.pad_mesh(Vector3(0,.17,0),Vector3(.411,.142,.248),Kit.VERMILION,Kit.STEELWORK,.019)
	oven.pad_mesh(Vector3(.0,.269,0),Vector3(.362,.057,.214),Kit.STEEL,Kit.STEELWORK,.021)
	for side in [-1.,1.]:
		for j in [-1.,1.]:
			oven.cap(Vector3(.132*side,.0,j*.076),.021,.022,Kit.ONYX,Kit.PADDING,12)
		oven.pad_mesh(Vector3(.0,.296,side*.048),Vector3(.284,.012,.059),Kit.ONYX,Kit.MAT,.007)
		oven._bar(Vector3(.17*side,.166,.124),Vector3(.17*side,.166,.134),.013,Kit.BRASS)
	var body:=oven.mount(power,mat)
	oven._sign(body,"WIND POWER",Vector3(.0,.165,.126),.045,.257,Kit.PALE)
	oven=Kit.new()
	oven.pad_mesh(Vector3(0,0,0),Vector3(.064,.029,.114),Kit.ONYX,Kit.PADDING,.008)
	lever=oven.mount(power,mat,Vector3(.212,.117,.0))
	var glazing:=preload("res://scripts/deli_mascot.gd").glaze(true)
	for z in [-.048,.048]:
		var bread:=Kit.new()
		var p:=Vector3.ZERO
		bread.pad_mesh(p,Vector3(.212,.183,.04),Kit.TOAST,Kit.WOOD,.018)
		bread.pad_mesh(p+Vector3.UP*.081,Vector3(.237,.066,.047),Kit.TOAST,Kit.WOOD,.029)
		bread.pad_mesh(p+Vector3.BACK*.006,Vector3(.198,.169,.037),Kit.BROCADE,Kit.WOOD,.012)
		bread.pad_mesh(p+Vector3(.0,.082,.006),Vector3(.222,.046,.042),Kit.BROCADE,Kit.WOOD,.021)
		var bolt:=[Vector2(.034,.075),Vector2(-.022,.011),Vector2(.022,.011),Vector2(-.032,-.049)]
		for i in 3:
			var a:Vector2=bolt[i]
			var b:Vector2=bolt[i+1]
			bread._bar(p+Vector3(a.x,a.y,.027),p+Vector3(b.x,b.y,.027),.009,Kit.INLAY,Kit.MAT)
		var slice:=bread.mount(power,glazing,Vector3(.0,.205,z))
		if z>.0:toast=slice
		else:second=slice
	_sound("click",power,Vector3.UP*.14,preload("res://assets/odd_jobs/relay.ogg"),-14.)
	_sound("pop",power,Vector3.UP*.27,preload("res://assets/odd_jobs/spring.ogg"),-9.)

func stock(room:Node3D,mat:Material,done:Dictionary)->void:
	if not safe and done.has("heist"):_clock(room,mat)
	if not power and done.has("watt"):_toaster(room,mat)
	if safe:safe.visible=done.has("heist")
	if power:power.visible=done.has("watt")
	reset()

func reset()->void:
	close_up=false
	elapsed=-1.
	for voice in voices.values():voice.stop()
	_pose(.0)

func ready()->bool:
	return (safe and safe.visible) or (power and power.visible)

func play(g:Node3D,watch:=false)->void:
	if not ready() or elapsed>=.0:return
	g.sound.let_rip(g,false)
	close_up=watch
	elapsed=.0

# A short insert only when the player is standing still. Moving,
# inspecting the room or opening the till immediately returns control.
func detail(camera:Camera3D,room:Node3D)->bool:
	if not close_up or elapsed<.286:return false
	var bread:bool=power and power.visible
	var bird_only:=not bread
	if elapsed>(1.912 if bird_only else 2.855):return false
	var eye:Vector3
	var aim:Vector3
	if safe and safe.visible and (bird_only or elapsed<1.568):
		var pan:=smoothstep(.235,1.929,elapsed)
		eye=Vector3(.502-.086*pan,1.68,.994-.218*pan)
		aim=Vector3(.338,1.44+.089*pan,-.127)
		camera.fov=54.
	else:
		var time:=clampf(elapsed-1.55,.0,1.36)
		var pop:=smoothstep(1.687,1.981,elapsed)*(1.-smoothstep(2.078,2.474,elapsed))
		eye=Vector3(-.498-.122*time,1.593+.062*pop,1.094+.024*time)
		aim=Vector3(-.754,1.369+.274*pop,.093)
		camera.fov=53.
	camera.transform=room.transform*Transform3D(Basis.IDENTITY,eye).looking_at(aim)
	return true

func _spring(slice:MeshInstance3D,delay:float,height:float,side:float)->void:
	# Independent springs. Gravity determines time aloft. The slices
	# part just enough to read the singed bolts on both faces.
	var age:=elapsed-1.744-delay
	var hang:=2.*sqrt(2.*height/9.81)
	var t:=clampf(age/hang,.0,1.)
	var lift:=smoothstep(.0,.072,age)*(1.-smoothstep(2.79,3.1,elapsed))
	var arch:=4.*t*(1.-t)
	var impact:=maxf(.0,age-hang)
	var bounce:=.045*absf(sin(27.*impact))*exp(-11.*impact)
	slice.position.x=side*.096*arch
	slice.position.y=.209+.101*lift+height*arch+bounce
	slice.rotation.z=side*arch*(.239+.162*sin(t*TAU))

func _pose(t:float)->void:
	if safe and safe.visible:
		bob.rotation.z=.237*sin(4.21*t)
		bird.sing(elapsed-.914 if elapsed>=.0 else -1.)
		var bump:=maxf(.0,elapsed-.486)
		jar.rotation.z=.115*sin(bump*27.)*exp(-bump*5.67)
		jar.position.y=JAR.y+.084*absf(jar.rotation.z)
	if power and power.visible:
		var press:=smoothstep(.481,.778,elapsed)
		var lift:=smoothstep(.0,.067,elapsed-1.744)*(1.-smoothstep(2.79,3.1,elapsed))
		_spring(toast,.0,.436,-1.)
		_spring(second,.058,.518,1.)
		lever.position.y=.19-.107*press*(1.-smoothstep(2.79,3.1,elapsed))+.114*lift

func tick(dt:float,t:float)->void:
	if elapsed>=.0:
		var prev:=elapsed
		elapsed+=dt
		if safe and safe.visible:
			if prev<.486 and elapsed>=.486:voices.coins.play()
			if prev<.914 and elapsed>=.914:voices.bird.play()
		if power and power.visible:
			if prev<.614 and elapsed>=.614:voices.click.play()
			if prev<1.744 and elapsed>=1.744:voices.pop.play()
		if elapsed>3.143:
			elapsed=-1.
			close_up=false
	_pose(t)
