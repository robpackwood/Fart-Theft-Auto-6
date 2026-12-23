extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")
# One hand follows the opposite foot. On support the grip stays in the
# same place on a rung while the body rises past it.
const Stage:=preload("res://scripts/power_stage.gd")
const STEP:=.307
const RUNGS:=22
const PULL:=.594
const TOP:=4.182
const STAND:=4.876
const END:=6.141
const SEGMENT:=.396
const HAND_DELAY:=.257
var platform:Stage
var g:Node3D
var h:Node3D
var host:Node
var time:=.0
var origin:=Vector3.ZERO
var facing:=.0
var view:=Transform3D.IDENTITY
var camera_angle:=.0
var rung:=-1
var eye:=Vector3.ZERO
var focus:=Vector3.ZERO

func start(job:Node3D)->void:
	platform=job.plant
	host=job.host
	g=host.g
	h=host.hero
	time=.0
	origin=platform.to_local(g.player.position)-Stage.LIP
	facing=g.player.rotation.y
	view=g.camera.global_transform
	camera_angle=g.camera.fov
	rung=-1
	g.runner.reset()
	h.fabric.reset()
	for sleeve in h.sleeve_motion:sleeve.reset()
	host.sound("whitecap",-12.,1.091)

static func point(u:float,i:int)->Vector2:
	var k:float=floorf((u-i)*.5)*2.+i
	var stroke:=u-k
	var start:=smoothstep(1.,2.,stroke)
	return Vector2(k+start*2.,sin(start*PI))

func _leg(i:int,side:float,u:float,root:Vector3,weight:float)->void:
	var landing:=point(u,i)
	var pos:=Vector3(.139*side,STEP*(landing.x-RUNGS)+.111,.176+.114*landing.y)
	var leg:Node3D=h.legs[i]
	var knee:Node3D=h.knees[i]
	var foot:Node3D=h.feet[i]
	leg.position=leg.position.lerp(h.pelvis.position+Vector3.RIGHT*(.092*side),weight)
	var d:=pos-root-leg.position
	var bend:=acos(clampf(d.length()/(2.*SEGMENT),.01,.99999))
	var lift:=atan2(-d.z,-d.y)+bend
	leg.rotation=leg.rotation.lerp(Vector3(lift,.0,.082*side),weight)
	knee.rotation=knee.rotation.lerp(Vector3(-2.*bend,.0,.0),weight)
	foot.rotation=foot.rotation.lerp(Vector3(2.*bend-lift-.183*landing.y,-side*.061,-side*.05),weight)
	h._bend(h.trousers[i],knee)
	h._fit_boot(i)
	h._fit_waist(i)

func _arm(i:int,side:float,u:float,root:Vector3,weight:float)->void:
	# Transfer the load after the opposite foot starts to push. Reaching
	# early left the higher palm beyond the span of the arm.
	var reach:=point(u-HAND_DELAY,1-i)
	var y:=STEP*(reach.x-RUNGS+5.)
	var rail:=smoothstep(-STEP,.0,y)
	var p:=Vector3(.278*side,y+.015,.041+.143*reach.y)
	# Follow the return bend and blend sideways during the last reach.
	p.x=side*lerpf(.278,.409-.043*reach.y,rail)
	p.y=minf(1.108,p.y)
	p.z+=.012*rail-smoothstep(.913,1.54,y)*.396
	# Open on the way up, close around the sleeve before taking weight.
	ObjectValues.write(h.palms[i], "grip",weight*(.575-.358*reach.y))
	var socket:Node3D=h.arms[i]
	var lift:=smoothstep(.222,.478,p.y-root.y-1.29)*weight
	socket.position.y+=.045*lift
	socket.position.z-=.038*lift
	h._guard(i,side,weight,.0,.0,.0,.0,h.body.transform.affine_inverse()*(p-root))
	h._bend(h.sleeves[i],h.elbows[i])

func step(dt:float)->bool:
	time+=dt
	var slide:=smoothstep(.0,PULL,time)
	var u:=RUNGS*clampf((time-PULL)/(TOP-PULL),.0,1.)
	var over:=smoothstep(TOP-.083,STAND,time)
	var walk:=clampf((time-STAND)/(END-STAND),.0,1.)
	var j:=floori(u)
	if j>rung and time>PULL:
		if j%2==0:host.sound("rung",-21.4+(j%3),.895+.086*(j%4))
		rung=j
	# The upper landing blends into the player's ordinary walking gait.
	var root:=Vector3(.044*sin(PI*u-.1),STEP*(u-RUNGS)-.338+.023*cos(u*TAU),.445+.026*sin(u*PI))
	root=origin.lerp(root,slide)
	root=root.lerp(Vector3(.0,.0,-.977),over)
	var from:=g.player.position as Vector3
	root.z-=walk*3.886
	g.player.position=platform.to_global(Stage.LIP+root)
	g.player.rotation.y=lerp_angle(facing,platform.rotation.y,slide)
	var gain:=1.-over
	var release:=smoothstep(.0,.477,time)
	var pitch:=.224*(1.-slide)
	if walk>.0:
		var delta:Vector3=g.player.position-from
		g.runner.resolve(delta,delta,.0,dt)
		if g.runner.contact:host.effect(g.footstep_audio.sounds[24+posmod(g.runner.footfalls,6)],-16.,1.)
	h.clock+=dt
	h.speed=.0 if walk<=.0 else .41
	h.heading=g.player.rotation.y
	h.stride=g.runner.phase
	h.position=Vector3.UP*(-.315*(1.-release))
	h.rotation=Vector3(-pitch,.0,.0)
	h._pose(.0)
	h.clench(.89*gain)
	h.body.position=h.body.position.lerp(Vector3(.0,.874,.0),gain)
	h.pelvis.position=h.pelvis.position.lerp(Vector3(.0,.874,.0),gain)
	h.pelvis.rotation=h.pelvis.rotation.lerp(Vector3(-.032,.127*cos(u*PI),.042*sin(u*PI)),gain)
	h.body.rotation=h.body.rotation.lerp(Vector3(-.122,-.093*cos(u*PI),-.049*sin(u*PI)),gain)
	h.head.rotation=h.head.rotation.lerp(Vector3(.425,.134*sin(u*PI*.5),.044*cos(u*PI)),gain)
	h._waist()
	for i in 2:
		var side:=float(i*2-1)
		_arm(i,side,u,root,gain)
		_leg(i,side,u,root,gain)
	h.performer.sync()
	_shot(root,slide,over,walk)
	return time>=END

func _shot(root:Vector3,slide:float,over:float,walk:float)->void:
	var p:=Stage.LIP+root
	var steady:=smoothstep(.0,1.07,time)
	var drift:=smoothstep(PULL,TOP,time)
	eye=p+Vector3(1.47+1.1*sin(PI*drift),lerpf(1.674,1.09,drift),3.18)
	focus=p+Vector3(.0,1.161+drift*.167,-.135)
	eye=eye.lerp(p+Vector3(.912,1.724,2.879),over)
	focus=focus.lerp(p+Vector3(.0,1.17,-1.7),over)
	var look:=Transform3D(Basis.IDENTITY,platform.to_global(eye)).looking_at(platform.to_global(focus))
	g.camera.global_transform=view.interpolate_with(look,steady)
	g.camera.fov=lerpf(camera_angle,51.7-3.1*drift+walk*7.83,slide)
