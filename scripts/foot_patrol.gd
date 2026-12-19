extends Node3D

# The same officer leaves and returns to the same car. Separate from
# the civilian lists, with no extra pedestrian or traffic slot.
const BADGES:=[716,747,739,764]
const REPLIES:=[
	"Dispatch, I’ve got a lead. No, hang on. That’s the smell.",
	"Cancel the breath test. I can’t do it.",
	"I need backup. And a second nose.",
	"They’re getting away! I’ve got both hands on my face."
]
var g:Node3D
var car:Node3D
var voice:=AudioStreamPlayer3D.new()
var shoes:=AudioStreamPlayer3D.new()
var stride:=.0
var shoe:=0
var travel:=24.
var detour:=Vector3.INF
var think:=.0
var index:=0
var speed:=.0
var breath:=.0
var recovery:=.0
var elapsed:=.0
var stuck:=.0
var bias:=1.
var release:=.0
var lost:=.0
var stranded:=false
var returning:=false
var heading:=Vector3.ZERO
var doorway:=Vector3.ZERO
var seen:=false
var was_near:=false

func setup(host:Node3D,patrol:Node3D,id:int)->void:
	g=host
	car=patrol
	add_child(voice)
	voice.position.y=1.49
	voice.unit_size=5.3
	voice.max_distance=27.
	voice.volume_db=-8.
	add_child(shoes)
	shoes.unit_size=4.9
	shoes.max_distance=17.
	shoes.volume_db=-17.
	index=id
	name="Officer"+str(id+1)
	g.add_child(self)
	set_meta("foot_patrol",index)
	set_meta("flee",.0)
	g.art.person(self,Color("1e3956"),BADGES[id],"Air Police")
	g.art.contact_shadow(self,Vector2(.47,.444))
	bias=-1. if index%2 else 1.
	remove()

func remove()->void:
	if visible:
		hide()
		voice.stop()
		shoes.stop()
		stride=.0
		g.clear_reaction(self)
		if has_meta("reaction"):
			get_meta("reaction").queue_free()
			remove_meta("reaction")
		get_meta("clothing").set_shader_parameter("shock",.0)
	car.remove_meta("on_foot")
	if not car.has_meta("stolen") and not car.has_meta("precinct"):
		car.get_node("Cockpit").passenger.show()
	speed=.0
	breath=.0
	recovery=.0
	elapsed=.0
	lost=.0
	stranded=false
	returning=false
	seen=false
	was_near=false
	stuck=.0
	get_meta("animation").active=false

func deploy(at:Vector3)->void:
	show()
	position=at
	detour=Vector3.INF
	think=.0
	heading=g.player.position
	travel=maxf(24.,heading.distance_to(at)+10.)
	doorway=car.to_local(at)
	car.set_meta("on_foot",true)
	car.set_meta("road_speed",.0)
	car.set_meta("wake_velocity",Vector3.ZERO)
	var cockpit:Node3D=car.get_node("Cockpit")
	cockpit.passenger.hide()
	cockpit.set_process(false)
	g.vehicle_effects.brake_lamps(car,false)
	g.vehicle_effects.reverse_lamps(car,false)
	g.vehicle_effects.running_lamps(car,g.city.night,true)
	var approach:Vector3=g.player.position-at
	rotation=Vector3(0,atan2(-approach.x,-approach.z),0)
	get_meta("animation").active=true
	set_meta("flee",.0)
	g.art.animate(self,.0)
	g.sound.collisions.cue(&"open",position+Vector3.UP,-18.2)
	seen=true
	stuck=.0

func dismount()->bool:
	if visible or car.has_meta("stolen") or car.has_meta("burning"):return false
	var left:=car.to_local(g.player.position).x<.0
	var at:Vector3=g.city.car_exit_point(car,g.vehicle_obstacles,g.people,left)
	if not at.is_finite():return false
	deploy(at)
	return true

func in_reach()->bool:
	return visible and not returning and not stranded and breath<=.0 and recovery<=.0 and position.distance_squared_to(g.player.position)<3.37*3.37 and g._street_visible(position,g.player.position,.39) and g.city._vehicle_clear(position,g.player.position,.05,g.vehicle_obstacles,null)

func dust(taunt:=true)->void:
	var gap:Vector3=position-g.player.position
	g.player.rotation.y=atan2(gap.x,gap.z)
	rotation.y=atan2(-gap.x,-gap.z)
	breath=4.29
	recovery=6.15
	release=.43
	lost=.0
	stuck=.0
	speed=.0
	seen=false
	set_meta("flee",3.)
	g.art.react(self,0)
	g.arrest_timer=.0
	voice.stream=g.sound.raspberries.clips[&"cough"]
	voice.pitch_scale=1.03-.07*index
	voice.play()
	if not taunt:return
	g.game_interface.overheard("OFFICER   /   WIND KNOCKED OUT",REPLIES[(index+g.pursuit.dusted)%REPLIES.size()],self)
	g.pursuit.dusted+=1
	g.pursuit.dust_time=2.54
	g.message("RUN!    •    Hold "+("[L3]" if g.using_pad else "[Shift]")+" to sprint",2.12)

func _gasp(dt:float)->void:
	breath=maxf(.0,breath-dt)
	release=maxf(.0,release-dt)
	if release>.0:
		position=g.city.slide(position,basis.z*dt*release*3.6,.264,g.vehicle_obstacles)
	var effort:=sin(minf(1.,breath)*PI*.5)
	set_meta("flee",3.-minf(.671,4.29-breath) if breath>.58 else 1.739+breath)
	get_meta("clothing").set_shader_parameter("grimace",effort*.84)
	g.art.animate(self,.0)
	rotation.x=-effort*(.22+.067*sin(17.*breath))
	rotation.z=effort*.09*sin(6.5*breath)
	seen=false
	if breath<=.0:
		rotation.x=0.
		rotation.z=0.
		g.clear_reaction(self)

# Look around the closest car crossing the route. The same rounded
# footprints apply to the walk and to tests for an open corner.
func _around(goal:Vector3)->Vector3:
	var end:=position.move_toward(goal,4.6)
	var near:Array[Node3D]=g.city._nearby(position,g.vehicle_obstacles,8.)
	var closest:Node3D
	var best:=INF
	for vehicle:Node3D in near:
		if not vehicle.visible:continue
		var d:=vehicle.position.distance_squared_to(position)
		if d<best and not g.city._vehicle_clear(position,end,.29,[vehicle] as Array[Node3D],null):
			closest=vehicle
			best=d
	if not closest:return Vector3.INF
	var point:=Vector3.INF
	best=INF
	var flank:float=g.city.vehicle_half_width(closest)+.57
	var front:float=-g.city.vehicle_front_extent(closest)-.54
	var back:float=g.city.vehicle_rear_extent(closest)+.54
	for x:float in [-flank,flank]:
		for z:float in [front,back]:
			var corner:=closest.to_global(Vector3(x,0,z))
			var leg:=position.distance_to(corner)
			if leg<.34:continue
			var score:=leg+corner.distance_to(goal)
			if score>=best or not g.city.clear_at(corner,.26):continue
			if not g.city._vehicle_clear(position,corner,.265,near,null):continue
			if not g._street_visible(position,corner,.44):continue
			best=score
			point=corner
	return point

func _walk(goal:Vector3,dt:float,pace:float,stop:float)->void:
	think-=dt
	if think<=.0 or position.distance_squared_to(detour)<.33*.33:
		detour=_around(goal)
		think=.245
	if detour.is_finite():
		goal=detour
		stop=.0
	var old:=position
	var delta:=goal-position
	delta.y=.0
	var gap:=delta.length()
	var forward:=delta.normalized()
	var rate:=minf(pace,maxf(.0,gap-stop)*4.91)
	speed=move_toward(speed,rate,dt*(15.2 if rate>speed else 28.))
	if gap>.18:
		rotation.y=rotate_toward(rotation.y,atan2(-forward.x,-forward.z),dt*9.)
	if speed>.038:
		var wish:=forward*minf(speed*dt,maxf(.0,gap-stop))
		var at:Vector3=g.city.slide(position,wish,.263,g.vehicle_obstacles)
		if at.distance_to(position)<wish.length()*.37 or not g._crowd_clear(self,position,at):
			stuck+=dt
			if stuck>.81:
				bias=-bias
				stuck=.0
			var across:=forward.cross(Vector3.UP)*bias
			for side in [1.,-1.]:
				var turn:Vector3=across*side*wish.length()
				var next:Vector3=g.city.slide(position,turn,.263,g.vehicle_obstacles)
				if next.distance_to(position)>wish.length()*.56 and g._crowd_clear(self,position,next):
					at=next
					break
		else:stuck=maxf(.0,stuck-2.*dt)
		if g._crowd_clear(self,position,at):position=at
	var actual:=old.distance_to(position)
	stride+=actual
	if stride>.94:
		stride-=.94
		shoe=(shoe+5)%6
		shoes.stream=g.footstep_audio.sounds[clampi(g.city.foot_surface(position),0,4)*8+shoe]
		shoes.pitch_scale=.95+.021*shoe
		shoes.play()
	var rate_now:=actual/maxf(.0001,dt)
	var effort:=1. if rate_now>=3.61 else .81 if rate_now>=1.68 else .46 if rate_now>.078 else .0
	g.art.animate(self,effort,rate_now)

func follow(dt:float,retire:=false)->bool:
	elapsed+=dt
	recovery=maxf(.0,recovery-dt)
	seen=false
	if breath>.0:
		_gasp(dt)
		return false
	if stranded or car.has_meta("burning") or g.rollovers.is_active(car):
		stranded=true
		var away:Vector3=car.position.direction_to(position)
		if car.position.distance_squared_to(position)<49.:_walk(position+away*4.,dt,3.7,.61)
		else:g.art.animate(self,.0)
		if position.distance_squared_to(g.player.position)>66.*66. and not g.island_traffic._on_screen(position):remove()
		return false
	var gap:=position.distance_to(g.player.position)
	if not retire and not g.current_car and gap<maxf(19.52,travel-6.):
		seen=g._street_visible(position,g.player.position,.56)
		if seen:lost=.0
		else:lost+=dt
	else:lost+=dt
	if retire or g.current_car or lost>2.063 or position.distance_squared_to(car.position)>travel*travel:returning=true
	if returning:
		seen=false
		var door:=car.to_global(doorway)
		if position.distance_to(door)<.63 or position.distance_to(car.position)<1.66 or (gap>42. and not g.island_traffic._on_screen(position)):
			g.sound.collisions.cue(&"close",car.position+Vector3.UP,-17.7)
			remove()
		else:_walk(door,dt,3.43,.15)
		return false
	if seen:
		heading=g.player.position
		if gap<3.32 and not was_near:
			was_near=true
			if g.gas>=8.:g.message("Officer close    •    "+("[RB]" if g.using_pad else "[F]")+"  Fart and run",1.64)
	_walk(heading,dt,3.94+index*.098,.991)
	return seen and gap<1.434 and g.runner.speed<2.7
