extends Node3D

const Press:=preload("res://scripts/press.gd")
const Roadside:=preload("res://scripts/roadside.gd")
const River:=preload("res://scripts/river.gd")
const LINES:=[
	"The bubbles gave you away.",
	"Local fish report a gas leak.",
	"Your airbag just filed for overtime.",
	"The tide came in. You passed wind. The tide went out.",
	"Next time, aim the exhaust down."
]
var active:=false
var wet_age:=0.
var force:=0.
var distance_m:=0.
var direction:=Vector3.ZERO
var contact:=Vector3.ZERO
var elapsed:=0.
var airborne:=0.
var travel:=0.
var yaw:=0.
var dive:=0.
var heel:=0.
var origin:=Vector3.ZERO
var incident:=0
var river:=false
var card:=ColorRect.new()
var caption:Label
var shadow:Node3D
var shot_side:=1.
var echo:=preload("res://scripts/harbor_echo.gd").new()
var surf:=AudioStreamPlayer.new()
var plunge:=AudioStreamPlayer.new()
var spray:=MultiMeshInstance3D.new()
var foam:=ShaderMaterial.new()

func build(g:Node3D)->void:
	name="Lifeguard"
	surf.stream=preload("res://assets/breakers.wav")
	plunge.stream=preload("res://assets/kerplunk.wav")
	add_child(echo)
	add_child(surf)
	add_child(plunge)
	foam.shader=preload("res://scripts/spray.gdshader")
	foam.set_shader_parameter("water_detail",preload("res://assets/materials/sea_field.png"))
	var drops:=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.use_custom_data=true
	drops.mesh=QuadMesh.new()
	drops.instance_count=4140
	drops.custom_aabb=AABB(Vector3(-13.,-3.,-32.),Vector3(26.,12.,44.))
	var rng:=RandomNumberGenerator.new()
	rng.seed=881
	for i in drops.instance_count:
		drops.set_instance_transform(i,Transform3D.IDENTITY)
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	spray.multimesh=drops
	spray.material_override=foam
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	spray.hide()
	var ui:Control=g.game_interface
	ui.add_child(card)
	ui.move_child(card,ui.gameplay.get_index())
	card.name="FishOutOfWater"
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.color=Color("081e31f9")
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.hide()
	Press.outline(Press.text(card,"IN DEEP SHIP",Rect2(0,260,1280,92),72,Press.MINT,true,HORIZONTAL_ALIGNMENT_CENTER),5)
	caption=Press.text(card,"",Rect2(0,365,1280,62),29,Press.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)

func ambience(g:Node3D,shore:float)->void:
	echo.update_echo(g)
	var gain:float=1.-smoothstep(7.,68.,shore)
	if gain<.005:
		if surf.playing:surf.stop()
		return
	var cabin:bool=g.current_car and not g.windows_open and not active
	surf.volume_db=linear_to_db(gain)-20.+(4. if g.city.wet else 0.)-(10. if cabin else 0.)
	surf.pitch_scale=.917 if g.city.wet else 1.
	if not surf.playing:surf.play()

func freeze(state:bool)->void:
	echo.freeze(state)
	for stream:AudioStreamPlayer in [plunge,surf]:
		if stream.stream_paused!=state:stream.stream_paused=state

func try_enter(g:Node3D,velocity:Vector3)->bool:
	var car:Node3D=g.current_car
	var p:=Vector2(car.position.x,car.position.z)
	var island:RefCounted=g.city.island
	river=River.water_depth(p)>.0
	if not river and island.inland(p)>-.22:return false
	echo.cancel()
	active=true
	elapsed=0.
	distance_m=0.
	origin=Vector3(p.x,0,p.y)
	yaw=car.rotation.y
	var out:=Vector2(signf(River.center(p.y)-p.x),0) if river else Vector2(
		island.inland(p-Vector2.RIGHT)-island.inland(p+Vector2.RIGHT),
		island.inland(p-Vector2.DOWN)-island.inland(p+Vector2.DOWN)).normalized()
	var momentum:=Vector2(velocity.x,velocity.z)
	var speed:=momentum.length()
	# Resolve glancing hits away from the bank, including an entry in reverse.
	momentum+=out*maxf(0.,maxf(7.,speed*(.8 if river else .38))-momentum.dot(out))
	direction=Vector3(momentum.x,0,momentum.y).normalized()
	var waterline:=River.level(p.y) if river else -.074
	airborne=sqrt(maxf(0.,-2.*waterline/9.81)) if river else 0.
	var launch:=direction*minf(10.,airborne*maxf(5.,speed))
	if river:
		# Do not carry a sideways launch through the next bridge abutment.
		launch.z=clampf(launch.z,-maxf(0.,River.crossing(p)-2.),maxf(0.,River.crossing(p)-2.))
		island.river.walk.finish.set_shader_parameter("breach",Vector3(p.x,p.y,3.6))
	contact=origin+launch+Vector3.UP*waterline
	force=clampf(.22+speed/53.+airborne*.29,.28,1.32)
	travel=minf(21.,maxf(5.6,speed*.37))
	if river:
		direction=direction.lerp(Vector3(out.x,0,0),.9).normalized()
		travel=clampf(travel,3.,minf(8.,16.-absf(launch.x)))
	spray.position=contact
	spray.rotation.y=atan2(-direction.x,-direction.z)
	wet_age=-airborne
	dive=-direction.dot(-car.basis.z)
	heel=-direction.dot(car.basis.x)
	shot_side=1. if River.crossing(p+Vector2(0,5))>River.crossing(p-Vector2(0,5)) else -1.
	if river:shot_side*=direction.x
	g._hide_headlights(car)
	car.set_meta("speed",0.)
	shadow=car.get_meta("actor_shadow") if car.has_meta("actor_shadow") else null
	if shadow:shadow.hide()
	g.player.position=origin
	g.sound.suspend()
	g.radio.update(g,0.,false,true)
	g.game_interface.gameplay.hide()
	g.pursuit.pause(true)
	caption.text=LINES[incident%LINES.size()]
	incident+=1
	return true

func tick(g:Node3D,delta:float)->void:
	elapsed+=delta
	wet_age=elapsed-airborne
	if wet_age>=0. and wet_age-delta<=.00001 and not plunge.playing:
		plunge.volume_db=-9.+force*6.
		plunge.pitch_scale=1.12-.14*force
		plunge.play()
	var t:=maxf(wet_age,0.)
	var car:Node3D=g.current_car
	var fall:=minf(elapsed/maxf(.001,airborne),1.) if airborne>0. else 1.
	spray.visible=wet_age>=0. and wet_age<1.8
	if spray.visible:foam.set_shader_parameter("strike",Vector3(t,force,travel))
	var plan:=origin.lerp(contact,fall)
	plan.y=contact.y*fall*fall
	# Quadratic drag kills the initial surge. Trapped air holds the cabin
	# up briefly while the heavier end dips, then the roof goes under.
	distance_m=travel*(1.-1./(1.+t*2.65))
	var sink:=smoothstep(.52,2.95,t)
	var rebound:=sin(t*8.)*exp(-t*2.1)
	var pitch:float=dive*(.16*fall+.46*sink+.22*rebound)
	var roll:float=heel*(.07*fall+.38*sink)-.1*rebound
	car.rotation=Vector3(pitch,yaw,roll)
	car.position=plan+direction*distance_m
	car.position.y-=.35*rebound*force+.49*smoothstep(0.,.72,t)+sink*3.35
	g.player.position=car.position
	var lateral:=direction.cross(Vector3.UP)*shot_side
	var aim:=car.position
	aim.y=maxf(contact.y,aim.y+.67)
	var orbit:=smoothstep(0.,2.3,elapsed)
	var eye:=aim-direction*(6.2-2.1*orbit)+lateral*(2.6+orbit*3.5)
	eye.y=maxf(2.25 if river else 1.45,aim.y+2.1+orbit*.64)
	g.camera.position=g.camera.position.lerp(eye,1.-exp(-delta*7.))
	g.camera.fov=lerpf(g.camera.fov,54.-orbit*7.,1.-exp(-delta*4.))
	g.camera.look_at(aim)
	g.city.island.ocean.track(g)
	g.city.update_weather(g.camera,g.wind)
	g.sound.rain(g.city.wet,false,false)
	if t>=2.35:
		card.show()
		card.modulate.a=smoothstep(2.35,3.04,t)
	if t>=4.05:recover(g)

func recover(g:Node3D)->void:
	active=false
	plunge.stop()
	spray.hide()
	card.hide()
	g.game_interface.gameplay.show()
	g.city.island.river.walk.finish.set_shader_parameter("breach",Vector3.ZERO)
	var car:Node3D=g.current_car
	if shadow:shadow.show()
	car.rotation=Vector3(0,yaw,0)
	car.set_meta("speed",0.)
	g.bodywork.restore(car)
	g.terrain.begin_step()
	var foot:=Vector3.INF
	if not (g.campaign.race.active or g.campaign.alibi.active or g.lunch.active and car==g.lunch.cart or g.tax.active and car==g.tax.truck or g.wedding.active and car==g.wedding.wedding_car or not g.wedding.active and g.mission==2 and car==g.cars[0]):
		foot=Roadside.tow(g,car,origin)
		if not foot.is_finite():car.position=Vector3(2.55,0,5)
	g.reset_after_loss(true)
	if not g.wedding.active and not g.tax.active and not g.lunch.active and not g.campaign.race.active and not g.campaign.alibi.active:
		if foot.is_finite():
			g.player.position=foot
			g.player.look_at(car.position)
		g.message("LIFEGUARD    Your car's dry. Your seat's another story.",3.1)
	g._center_view()
	g.camera_subject=null
	g.update_camera(1.)
	g.city.island.ocean.track(g)
	g.terrain.finish_step(g)
	g.vehicle_effects.project_lamps(g)
	g.update_hud()
