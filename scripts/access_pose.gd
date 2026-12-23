extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# Pose the same clothed, jointed actor through all transitions. Goals are
# measured in world space, including the arc traced by a moving handle.
const Rig:=preload("res://scripts/cartoon_hero.gd")
var rig:Rig
var actor:Node3D
var shadow:MeshInstance3D
var rest:Transform3D
var shadow_rest:Transform3D
var show_shadow:=false
var stride:=.0

func take(g:Node3D)->void:
	actor=g.player
	rig=actor.get_meta("cartoon_hero")
	rest=rig.transform
	rig.guided=true
	rig.speed=.0
	rig.turn=.0
	stride=g.runner.phase
	shadow=actor.get_meta("actor_shadow",null)
	if shadow:
		show_shadow=shadow.visible
		shadow_rest=shadow.transform
	actor.visible=true

func release()->void:
	if not rig:return
	rig.guided=false
	rig.transform=rest
	rig.heading=actor.rotation.y
	rig.speed=.0
	rig.effort=.0
	rig.turn=.0
	rig._pose(.0)
	if shadow:
		shadow.visible=show_shadow
		shadow.transform=shadow_rest
	rig=null
	actor=null

func _shade(feet:Vector3,visible:bool)->void:
	if not shadow:return
	shadow.visible=show_shadow and visible
	if not shadow.visible:return
	shadow.global_transform=Transform3D(rig.global_basis,feet)*shadow_rest
	rig._update_shadow()

func wrist(i:int,where:Vector3,weight:float,hold:=.761)->void:
	if weight<.001:return
	var s:=float(i*2-1)
	var hand:=rig.body.to_local(where)
	rig._guard(i,s,weight,.0,.0,.0,.0,hand)
	rig.wrists[i].rotation.z=lerpf(rig.wrists[i].rotation.z,s*.31,weight)
	rig._bend(rig.sleeves[i],rig.elbows[i])
	ObjectValues.write(rig.palms[i], "grip",hold*weight)

func walk(at:Transform3D,meters:float,pace:float,look:=.0)->void:
	rig.global_transform=at
	rig.stride=stride+meters*TAU/1.349
	rig.turn=.0
	rig.speed=clampf(pace,.0,.53)
	rig.clock+=.012
	rig._pose(.0)
	rig.head.rotation.y+=look
	_shade(at.origin,true)

func step_height(at:Vector3)->float:
	return maxf(.0,rig.game.city.wet_footstep_height(at)-.023)

func _foot(i:int,target:Vector3,shoe:Basis)->void:
	var side:=float(i*2-1)
	var hip:=rig.pelvis.position+Vector3(.092*side,0,0)
	var delta:=rig.to_local(target)-hip
	var length:=clampf(delta.length(),.18,Rig.LEG_LENGTH*1.9998)
	var axis:=delta.normalized()
	var pole:=Vector3(.215*side,.0,-1.).slide(axis).normalized()
	var bend:=acos(length/(2.*Rig.LEG_LENGTH))
	var thigh:=axis*cos(bend)+pole*sin(bend)
	var x:=axis.cross(pole).normalized()
	rig.legs[i].position=hip
	rig.legs[i].basis=Basis(x,-thigh,x.cross(-thigh)).orthonormalized()
	rig.knees[i].rotation=Vector3(-2.*bend,.0,.0)
	rig._bend(rig.trousers[i],rig.knees[i])
	rig.feet[i].basis=(rig.knees[i].global_basis.inverse()*shoe).orthonormalized()
	rig._fit_waist(i)
	rig._fit_boot(i)

func car_pose(door:Node3D,u:float,exiting:bool)->void:
	var s:float=door.side
	var outside:=0 if s<0 else 1
	var profile:Dictionary=door.section
	var low:bool=profile.id in [1,2]
	var seat_y:float=[.467,.296,.287,.498,.523,.629,.723,.681,.548,.727,.478][profile.id]
	var seat_z:float=[-.087,.064,.067,-.065,-.043,-.047,.063,-.038,-.013,.067,.227][profile.id]
	var seated:=smoothstep(.408,.813,u)
	var turn:=smoothstep(.251,.641,u)
	var lean:=smoothstep(.0,.164,u)*(1.-smoothstep(.277,.418,u))
	var duck:=smoothstep(.343,.547,u)*(1.-smoothstep(.641,.859,u))
	var weight:=smoothstep(.34,.545,u)
	var slide:=smoothstep(.411,.735,u)
	var reach:=smoothstep(.029,.123,u)*(1.-smoothstep(.289,.387,u))
	var arch:=sin(PI*smoothstep(.115,.48,u))
	var yaw:=s*(1.223*(1.-turn)-.276*sin(turn*PI))
	var stance:float=profile.width+.426+.328*arch
	var shift:=smoothstep(.321,.471,u)*(1.-smoothstep(.618,.804,u))
	var hip:=Vector3(s*stance,.863-.109*lean,profile.end+.14+.132*arch)
	hip.x=lerpf(hip.x,s*.455,slide)
	# If boarding through the opposite door, slide the rest of the
	# way onto the driver's cushion once both knees clear the sill.
	if s>0.:hip.x-=.886*smoothstep(.657,.942,u)
	hip.y=lerpf(hip.y,seat_y,weight)-duck*(.068 if low else .031)
	hip.z=lerpf(hip.z,seat_z,seated)-shift*(.28 if low else .219)
	var foot_level:Vector3=door.to_global(Vector3(s*stance,0,profile.end+.14))
	var curb:=step_height(foot_level)
	hip.y+=curb*(1.-weight)
	foot_level.y+=curb
	var rotation:Basis=door.global_basis.orthonormalized()*Basis(Vector3.UP,yaw)
	rig.global_transform=Transform3D(rotation,door.to_global(hip)-rotation.y*Rig.HIP)
	rig.pelvis.position=Vector3.UP*Rig.HIP
	rig.pelvis.rotation=Vector3.ZERO
	rig.body.position=rig.pelvis.position
	rig.body.rotation=Vector3(-.061-.294*lean-.554*duck-.087*seated,s*(.159*lean-.156*duck),s*(.399*duck+.055*lean))
	rig.head.rotation=Vector3(.061+.241*duck-.257*lean,s*(-.234*lean+.388*arch),-s*.171*duck)
	rig._waist()
	rig.grip=-1.
	rig.clench(.044)
	for i in 2:
		var sign_x:=float(i*2-1)
		var first:=i!=outside
		var step:=smoothstep(.311,.598,u) if first else smoothstep(.563,.817,u)
		var duration:=sin(PI*step)
		var start:=Vector3(s*(profile.width+.416+.384*arch),Rig.ANKLE,profile.end+.155+sign_x*s*.149+.141*arch)
		start.y+=step_height(door.to_global(start))
		var finish:=Vector3(hip.x+sign_x*.132,maxf(.254,seat_y-.237),seat_z-.532)
		var point:=start.lerp(finish,step)
		if not first:point.z-=shift*.192*(1.-step)
		point.z-=.122*duration
		point.y+=duration*(profile.low+.071)
		if first:point.x=lerpf(point.x,s*.366,smoothstep(.48,.598,u)*(1.-smoothstep(.598,.746,u)))
		var shoe:=door.global_basis.orthonormalized()*Basis(Vector3.UP,s*(1.186*(1.-step))-.124*sign_x)*Basis(Vector3.RIGHT,.242*step-.194*duration)
		_foot(i,door.to_global(point),shoe)
		rig.arms[i].position=Vector3(sign_x*rig.shoulder_span(),Rig.SHOULDER,0)
		rig.arms[i].rotation=Vector3(-.134+seated*.39,-sign_x*.104,sign_x*(.316+.144*duck))
		rig.elbows[i].rotation=Vector3(.391+.602*duck+.913*seated,.131*sign_x,-.15*sign_x)
		rig.wrists[i].rotation=Vector3(-.123,.143*sign_x,-.19*sign_x)
		rig._bend(rig.sleeves[i],rig.elbows[i])
		var wheel:=Vector3(-.426+sign_x*.165,seat_y+.396,seat_z-.475)
		wrist(i,door.to_global(wheel),smoothstep(.611 if first else .851,.811 if first else .997,u),.51)
	wrist(outside,door.knob(),reach)
	var pull:=smoothstep(.429,.628,u)*(1.-smoothstep(.881,.986,u))
	wrist(outside,door.knob(true),pull,.66)
	var brace:=smoothstep(.278,.439,u)*(1.-smoothstep(.519,.717,u))
	wrist(1-outside,door.to_global(Vector3(s*.728,profile.belt-.028,profile.front+.059)),brace,.32)
	if exiting:rig.head.rotation.y+=.347*s*sin(u*PI)
	_shade(foot_level,u<.561)
