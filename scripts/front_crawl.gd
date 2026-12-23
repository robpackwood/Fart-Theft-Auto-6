extends RefCounted

# Control-space wrist and elbow paths, relative to each shoulder.
# +Y is towards the crown, +Z is towards the swimmer's back. Solve a
# two-link arm through each pull instead of rotating a rigid paddle.
const HAND:=[
	Vector3(.029,.505,-.102), Vector3(.064,.442,-.208),
	Vector3(.065,.311,-.344), Vector3(.009,.129,-.405),
	Vector3(-.036,-.041,-.41), Vector3(-.041,-.275,-.313),
	Vector3(-.019,-.451,-.173), Vector3(.029,-.506,-.051),
	Vector3(.146,-.424,.079), Vector3(.236,-.205,.141),
	Vector3(.297,.027,.118), Vector3(.254,.246,.123),
	Vector3(.121,.406,.074), Vector3(.047,.494,.013)
]
const POLE:=[
	Vector3(.82,.03,.36), Vector3(.94,.11,.69),
	Vector3(.96,.08,.52), Vector3(1.,.13,.46),
	Vector3(1.,.07,.13), Vector3(.99,-.21,.13),
	Vector3(.87,-.34,.238), Vector3(.681,-.39,.587),
	Vector3(.548,-.27,.918), Vector3(.333,-.366,.942),
	Vector3(.252,-.317,1.), Vector3(.317,-.271,.925),
	Vector3(.616,.0,.727), Vector3(.814,.01,.432)
]
const UPPER:=.289
const LOWER:=.237
const HIP:=.874
var h:Node3D
var game:Node3D
var stroke:=.0
var moving:=.0
var cycle:=.0
var entry:=-1
var drenched:={}
var shaded:=true
var last_immersion:=.0
var phase:=.0

func enter(g:Node3D,hero:Node3D)->void:
	game=g
	h=hero
	shaded=g.player.get_meta("actor_shadow").visible
	drenched.clear()
	for surface:ShaderMaterial in h.finishes.values():
		drenched[surface]=surface.get_shader_parameter("wetness")
	reset()

func reset()->void:
	stroke=.0
	moving=.0
	cycle=.0
	entry=-1
	phase=.0
	wet(.0)
	h.transform=Transform3D.IDENTITY
	h.turn=.0
	h.speed=.0
	h.fabric.reset()
	for sleeve in h.sleeve_motion:sleeve.reset()
	game.runner.reset()

func wet(amount:float)->void:
	last_immersion=amount
	for surface:ShaderMaterial in drenched:
		var saved:Variant=drenched[surface]
		var dry:float=.0 if saved==null else saved
		surface.set_shader_parameter("wetness",lerpf(dry,1.,amount) if amount>.0 else saved)
	game.player.get_meta("actor_shadow").visible=shaded and amount<.2

func leave()->void:
	wet(.0)
	drenched.clear()
	h.transform=Transform3D.IDENTITY
	h.clench(.0)
	h.fabric.reset()
	for sleeve in h.sleeve_motion:sleeve.reset()

static func sample(knots:Array,t:float)->Vector3:
	var f:=fposmod(t,1.)*knots.size()
	var i:=floori(f)
	var a:Vector3=knots[i]
	var b:Vector3=knots[(i+1)%knots.size()]
	return a.cubic_interpolate(b,knots[i-1],knots[(i+2)%knots.size()],f-i)

static func arm_frame(target:Vector3,pole:Vector3)->Basis:
	var span:=target.length()
	var axis:=target/span
	var along:=(span*span+UPPER*UPPER-LOWER*LOWER)/(2.*span)
	var away:=sqrt(maxf(.0,UPPER*UPPER-along*along))
	var bend:=(pole-axis*pole.dot(axis)).normalized()
	var elbow:=axis*along+bend*away
	var x:=elbow.cross(target).normalized()
	var y:=-elbow.normalized()
	return Basis(x,y,x.cross(y))

func _arm(i:int,side:float,angle:float,blend:float)->void:
	var t:=fposmod(angle/TAU,1.)
	var tread:=Vector3(.329+.106*sin(angle),-.132+.051*sin(2.*angle),-.211+.108*cos(angle))
	var target:=tread.lerp(sample(HAND,t),moving)
	var pole:=Vector3(.963,-.43,.76).lerp(sample(POLE,t),moving)
	target.x*=side
	pole.x*=side
	var basis:=arm_frame(target,pole)
	var child_angle:=acos(clampf((target.length_squared()-UPPER*UPPER-LOWER*LOWER)/(2.*UPPER*LOWER),-.9999,.9999))
	var arm:Node3D=h.arms[i]
	var forearm:Node3D=h.elbows[i]
	var wrist:Node3D=h.wrists[i]
	arm.basis=arm.basis.slerp(basis,blend)
	forearm.basis=forearm.basis.slerp(Basis(Vector3.RIGHT,child_angle),blend)
	var pull:=smoothstep(.016,.19,t)*(1.-smoothstep(.433,.627,t))
	var flex:=.174+.211*pull+.237*sin(angle)*(.7+.3*moving)
	var wrist_pose:=Basis(Vector3.UP,side*(.51-.21*pull))*Basis(Vector3.RIGHT,flex)
	wrist.basis=wrist.basis.slerp(wrist_pose,blend)
	h._bend(h.sleeves[i],forearm)

func _leg(i:int,side:float,angle:float,blend:float)->void:
	var thigh:Node3D=h.legs[i]
	var knee:Node3D=h.knees[i]
	var foot:Node3D=h.feet[i]
	var tuck:=.5+.5*sin(phase*3.+i*PI+.67)
	var kick:=.24*cos(angle)-.4
	var sweep:=lerpf(.274+.229*sin(angle+.59),.047,moving)
	var dip:=lerpf(-kick,.065+.196*sin(phase*3.+i*PI),moving)
	var bend:=lerpf(-.795-.31*cos(angle),-.098-.509*tuck*tuck,moving)
	var pitch:=lerpf(-.28,-.806+.135*cos(phase*3.+i*PI+.73),moving)
	thigh.position=thigh.position.lerp(h.pelvis.transform*Vector3(.092*side,0,0),blend)
	thigh.basis=thigh.basis.slerp(h.pelvis.basis*Basis(Vector3.BACK,side*sweep)*Basis(Vector3.RIGHT,dip),blend)
	knee.basis=knee.basis.slerp(Basis(Vector3.RIGHT,bend),blend)
	foot.basis=foot.basis.slerp(Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,-.093*side),blend)
	h._bend(h.trousers[i],knee)
	h._fit_boot(i)
	h._fit_waist(i)

func pose(dt:float,pace:float,wading:float,turn:float,kick:float,pitch:float,dive:float)->void:
	# Entry into deep water transitions from wading to an upright scull.
	# Raising the hips and flattening the chest follows actual water speed.
	var effort:=smoothstep(.19,2.411,pace)
	moving=move_toward(moving,effort,dt*(1.96 if effort>moving else 1.219))
	var previous:=phase
	phase+=dt*TAU*lerpf(.416,.662+.232*smoothstep(2.,7.,pace),moving)
	stroke=fposmod(phase,TAU)
	entry=-1
	if moving>.41 and wading>.74 and floori(previous/PI)!=floori(phase/PI):entry=posmod(floori(phase/PI),2)
	h.clock+=dt
	h.heading=game.player.rotation.y
	h.turn=.0
	h.stride=game.runner.phase
	h.speed=lerpf(clampf(pace/game.runner.RUN,.0,.778),.04,wading)
	h.transform=Transform3D.IDENTITY
	h._pose(.0)
	if wading<.001:return
	var angle:=lerpf(-.246,-1.28-.079*kick,moving)+pitch*.652-.293*dive
	var heave:=lerpf(-.461,-.032,moving)+.028*sin(stroke*2.-.56)-.759*dive
	var frame:=Basis(Vector3.RIGHT,angle)
	# Rotate about the pelvis rather than the character's standing heels.
	h.rotation.x=angle*wading
	h.position=(Vector3.UP*heave-frame*(Vector3.UP*HIP))*wading
	var roll:=-.472*sin(stroke)*moving
	var bank:=clampf(turn,-1.,1.)*.128
	var breathe:=pow(maxf(.0,sin(stroke-.391)),3.)*moving
	h.body.position=h.body.position.lerp(Vector3(0.,HIP,.0),wading)
	h.body.rotation=h.body.rotation.lerp(Vector3(-.029+.049*sin(2.*stroke),roll+bank,-.069*cos(stroke)),wading)
	h.pelvis.position=h.pelvis.position.lerp(Vector3(0.,HIP,.0),wading)
	h.pelvis.rotation=h.pelvis.rotation.lerp(Vector3(.0,roll*.41,.061*cos(stroke)),wading)
	var neck:=Vector3(.193+moving*.464-.15*breathe,-.894*breathe-roll*.432+.16*turn,.114*breathe)
	h.head.rotation=h.head.rotation.lerp(neck,wading)
	h.clench(.15*wading)
	h._waist()
	for i in 2:
		var side:=float(i*2-1)
		_arm(i,side,stroke+i*PI,wading)
		_leg(i,side,stroke+i*PI,wading)
	h.performer.sync()
