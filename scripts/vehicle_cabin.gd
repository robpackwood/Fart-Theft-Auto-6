extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

# Mounted in chassis space, so the seats, driver and loose objects all ride
# the same suspension. The steering and wheel physics remain on the axles.
const Parts := preload("res://scripts/character_mesh.gd")
const Hero := preload("res://scripts/cartoon_hero.gd")
const Riders := preload("res://scripts/rider_clothes.gd")
const DYES:=["345658","76433a","40556f","8e744e","364c48","695458",
	"526476","3b3d48","646059","4d4939","855342","3f4857"]
const GLASS_RANGE := 22.0
const TRIMS := preload("res://assets/detail/traffic_cabins.res")
const Units := preload("res://scripts/units.gd")
var cluster: MeshInstance3D
var satnav := false
var fix:=Vector4.INF
var points:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var last_reading := Vector4.ZERO
var driver: MeshInstance3D
var head: MeshInstance3D
var hair_drag:=Vector3.ZERO
var hair_velocity:=Vector3.ZERO
var passenger: MeshInstance3D
var freshener: MeshInstance3D
var car: Node3D
var game: Node3D
var glass: MeshInstance3D
var opened := 0.0
const MIRRORS:=preload("res://assets/detail/rearview.res")
var attention:=preload("res://scripts/driver_attention.gd").new()
var motion:=preload("res://scripts/cabin_motion.gd").new()
var hanging_angle:=.0
var published:=Vector3.INF
var steering := 0.0
var steering_rim: MeshInstance3D
var liners: Dictionary = {}
var traffic_body:ArrayMesh
var guest_body:ArrayMesh
var rider: MeshInstance3D
var response:=0.
var conversation:=.0
var discomfort:=.0
var outfits:Dictionary
var avatar:Hero
var seated_look:=-1
var seated_outfit:=-1
var tee:MeshInstance3D
var hat:MeshInstance3D
var shades:MeshInstance3D

func mount(parent: Node3D, upholstery: ShaderMaterial, parts: Dictionary) -> void:
	name = "Cockpit"
	outfits=parts
	car = parent
	game = car.get_parent()
	glass = car.get_meta("cabin_glass")
	car.add_child(self)
	var id:int=car.get_meta("series",0)
	if id in [1,2]:
		position=Vector3(0,-.11,.123)
		scale.y=.918
		scale.z=float(car.get_meta("length_ratio",1.))
	if id>=5:
		position=Vector3(0,[.165,.287,.255,.061,.295][id-5],.12 if id in [6,9] else .067)
		scale.z=1. if id not in [6,9] else .901
	if car.get_meta("wagon", false):
		position = Vector3(0,0.033,0.368)
		scale.z = 1.05
	const Fleet := preload("res://scripts/fleet.gd")
	var design := Fleet.design(car)
	var special := Fleet.workshop(design)
	var workshop: Resource = special if special else TRIMS.get_meta("design_%d"%design)
	if parts.is_empty():
		_build(parts)
	var finish: Material = parts["finish"]
	var interior := "Touring" if car.has_meta("bean_01") else "Cabin"
	var leather := upholstery
	if special:
		satnav=true
		_add(parts["dash"],finish,Vector3.ZERO)
		cluster = _add(preload("res://assets/detail/console.res"),parts["instruments"],Vector3.ZERO)
	else:
		if not parts.has(design):
			var seat := upholstery.duplicate() as ShaderMaterial
			seat.set_shader_parameter("fabric",workshop.get_meta("fabric"))
			seat.set_shader_parameter("accent",workshop.get_meta("light"))
			var panel := ShaderMaterial.new()
			panel.shader = preload("res://scripts/instrument_cluster.gdshader")
			panel.set_shader_parameter("deck",workshop.get_meta("deck"))
			panel.set_shader_parameter("backlight",workshop.get_meta("light"))
			parts[design] = [seat,panel]
		leather = parts[design][0]
		cluster = _add(workshop.get_meta("Instruments"),parts[design][1],Vector3.ZERO)
	cluster.name = "CenterStack"
	cluster.visibility_range_end = 11.
	_add(workshop.get_meta(interior),leather,Vector3.ZERO).name = interior
	if car.has_meta("bean_01"):
		var wrapped:=ShaderMaterial.new()
		wrapped.shader=preload("res://scripts/touring_wheel.gdshader")
		wrapped.set_shader_parameter("relief",preload("res://assets/materials/brown_leather_nor_gl.jpg"))
		steering_rim=_add(preload("res://assets/detail/TouringWheel.res"),wrapped,Riders.MOUNT+Riders.HUB)
	else:
		steering_rim = _add(workshop.get_meta("Steering"),leather,Riders.MOUNT+Riders.HUB)
	steering_rim.name = "SteeringRim"
	steering_rim.rotation.x = Riders.TILT
	steering_rim.visibility_range_end = 13.
	var door: Node3D = game.boarding.door
	for side: float in [-1.,1.]:
		liners[side] = _add(door.trim_for(door.model(car),side)[0],door.lining,Vector3.ZERO)
		liners[side].transform = transform.affine_inverse()
	var at := Riders.MOUNT
	driver = _add(parts["driver"],parts["lead_jacket"],at)
	ObjectValues.write(driver, "garment_tint",Hero.PURPLE)
	ObjectValues.write(driver, "complexion",Hero.SKIN)
	driver.visible = false
	var cut:=posmod(car.get_index(),3)
	guest_body=parts["guests"][cut]
	passenger = _add(guest_body,parts["daily_jacket"],Vector3(-at.x,at.y,at.z))
	ObjectValues.write(passenger, "garment_tint",Color(DYES[posmod(car.get_index(),DYES.size())]))
	traffic_body=parts["motorists"][cut]
	passenger.visible = car.get_meta("occupied", false)
	# The traffic shells have their own mount. The touring and police
	# interiors use the full assembly, with the same card and optics.
	var mount_at:=Vector3(0.,1.209,-.719) if not satnav else Vector3(0.,1.233,-.759)
	var key:="standard" if not satnav else "touring"
	freshener=_add(MIRRORS.get_meta(key),game.art.rearview,mount_at)
	freshener.name="Rearview"
	freshener.extra_cull_margin=.072
	freshener.visibility_range_end=13.
	attention.phase=fposmod(float(car.get_index())*.61803399,.99999)
	hanging_angle=sin(float(car.get_index())*21.67)*.219-.097
	_pendulum(.0,1.)
	# The passenger rides the body transform, including the move into
	# the driver's seat on AI cars. The player's head follows steering.
	var face_id:=car.get_index()
	if car.has_meta("courier"):
		var pip:bool=car.get_meta("courier")=="PIP"
		face_id=13 if pip else 19
		passenger.mesh=traffic_body
		passenger.position.x=at.x
		passenger.visible=true
		ObjectValues.write(passenger, "garment_tint",Color("cd4b2f" if pip else "182e52"))
		set_process(false)
	_occupant(face_id)
	if game.player.has_meta("cartoon_hero"):
		avatar=game.player.get_meta("cartoon_hero")
		var face:MeshInstance3D=avatar.face
		head = _add(face.mesh,face.material_override,at+Vector3(0,0.005,-0.034))
		head.lod_bias=face.lod_bias
		preload("res://scripts/portrait.gd").attach_groom(head)
		head.scale = avatar.face.scale*.965
		head.visible = false

func story_rider(variant:int, jacket:Color, cut:int)->void:
	guest_body=outfits["guests"][cut]
	passenger.mesh=guest_body
	ObjectValues.write(passenger, "garment_tint", jacket)
	_occupant(variant, variant % 6)

func _occupant(face_id:int,kind:=-1)->void:
	if rider:rider.free()
	var visitor:=preload("res://scripts/portrait.gd").new()
	rider=visitor
	visitor.in_cabin=true
	visitor.attach(passenger,null,face_id,kind)
	ObjectValues.write(passenger, "complexion",visitor.complexion)
	ObjectValues.write(passenger,"tailoring",float(str(visitor.mesh.get_meta("skin")).ends_with("_female")))
	visitor.rotation.y=PI
	visitor.position=Vector3(0,.006,-.036)
	visitor.visibility_range_end=GLASS_RANGE
	visitor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _add(mesh: Mesh, finish: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = finish
	part.visibility_range_end = GLASS_RANGE
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	add_child(part)
	return part

# Cars are pooled before the player picks a character. Rebind the
# single visible driver's face and clothing on entry. Seated limbs are
# cached across the fleet, and the standing actor owns all cosmetics.
func fit_driver()->void:
	if not head or not avatar:return
	var face:MeshInstance3D=avatar.face
	var id:=avatar.lead_id
	seated_outfit=avatar.outfit_serial
	if seated_look!=id:
		seated_look=id
		ObjectValues.write(driver,"driver_fit",id)
		head.mesh=face.mesh
		head.lod_bias=face.lod_bias
		head.material_override=face.material_override
		var groom:MeshInstance3D=head.get_node("Groom")
		groom.mesh=face.get_node("Groom").mesh
		groom.material_override=head.material_override
		if id>0:
			var size:="short_sleeves_"+str(id)
			if not outfits.has(size):outfits[size]=Riders.new().short_sleeves(id==2)
			driver.mesh=outfits[size]
			ObjectValues.override_material(driver,outfits["daily_jacket"])
			if not tee:
				tee=MeshInstance3D.new()
				driver.add_child(tee)
				tee.position=Vector3(.0,-.557,.01)
				tee.scale=Vector3(.978,1.,.892)
				tee.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tee.mesh=avatar.jacket.mesh
			tee.material_override=avatar.jacket.material_override
			tee.show()
		else:
			driver.mesh=outfits["driver"]
			ObjectValues.override_material(driver,outfits["lead_jacket"])
			ObjectValues.write(driver, "garment_tint",Hero.PURPLE)
			if tee:tee.hide()
		ObjectValues.write(driver, "complexion",avatar.face.complexion)
	if id>0:
		var stamp:Variant=avatar.finish(Hero.PURPLE).get_shader_parameter("shirt")
		var shirt:=int(stamp) if stamp!=null else 0
		var tint:Color=Color("1a1c27" if id==2 else "1b202b")
		if shirt>0:tint=[Color(.94,.475,.122),Color(.062,.53,.49),Color(.925,.153,.216)][shirt-1]
		ObjectValues.write(driver, "garment_tint",tint)
	hat=_wear(hat,face.get_node_or_null("Hat") as MeshInstance3D)
	shades=_wear(shades,face.get_node_or_null("Eyewear") as MeshInstance3D)

func _wear(proxy:MeshInstance3D,source:MeshInstance3D)->MeshInstance3D:
	if source and source.visible and source.mesh:
		if not proxy:
			proxy=MeshInstance3D.new()
			proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			proxy.visibility_range_end=GLASS_RANGE
			head.add_child(proxy)
		proxy.mesh=source.mesh
		proxy.material_override=source.material_override
		proxy.transform=source.transform
		proxy.show()
	elif proxy:
		proxy.hide()
	return proxy

func assign_patrol(parts:Dictionary,officer:Node3D)->void:
	# The car is constructed before it receives a unit. Share the badge
	# holder's exact fitting, with an independent seated expression.
	_occupant(officer.BADGES[officer.index],0)
	var portrait=officer.get_meta("portrait")
	var original:MeshInstance3D=portrait.listener.hat
	if original:
		var cap:=MeshInstance3D.new()
		cap.name="DutyCap"
		cap.mesh=original.mesh
		cap.material_override=original.material_override
		cap.transform=portrait.transform.affine_inverse()*original.transform
		cap.visibility_range_end=GLASS_RANGE
		cap.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rider.add_child(cap)
	if not parts.has("uniform"):
		parts["uniform"]=Riders.new().seated(true,3)
	traffic_body=parts["uniform"]
	ObjectValues.write(passenger, "garment_tint",Color("1b304a"))
	passenger.mesh=traffic_body
	passenger.position.x=-.434
	passenger.visible=true
	rider.finish.set_shader_parameter("smile",.015)
	set_process(false)

func _gauges(speed: float, rpm: float, gear: int, on: bool) -> void:
	if satnav and on:_route()
	var reading := Vector4(Units.mph(speed),clampf(rpm/7000.,0.,1.),float(gear),1.) if on else Vector4.ZERO
	if last_reading.is_equal_approx(reading):return
	if last_reading.w!=reading.w and car.has_meta("bean_01"):
		ObjectValues.write(steering_rim,&"key_on",on)
	last_reading = reading
	ObjectValues.write(cluster, "readings",reading)

# Read the displayed route only. The phone owns pathfinding and any
# mission updates that change the pin. A negative count hides the end
# marker on partial routes that continue past this display.
const ROUTE_PAIRS:=[&"turns_ab",&"turns_cd",&"turns_ef",&"turns_gh"]
func _route()->void:
	var map:PanelContainer=game.destination_map
	var guided:bool=game.current_car==car and map.destination.is_finite()
	var count:=clampi(map.route.size()-1,0,8) if guided else 0
	var end:bool=count>0 and count==map.route.size()-1 and not map.route_is_partial()
	var at:=Vector4(car.position.x,car.position.z,car.rotation.y,count if end else -count)
	if at!=fix:
		fix=at
		ObjectValues.write(cluster,&"navigator",at)
	for i in range(0,count,2):
		var a:Vector2=map.route[i+1]
		var b:Vector2=map.route[i+2] if i+2<=count else a
		var pair:=Vector4(a.x,a.y,b.x,b.y)
		var j:=i>>1
		if pair!=points[j]:
			points[j]=pair
			ObjectValues.write(cluster,ROUTE_PAIRS[j],pair)

func _pendulum(speed:float,dt:float)->void:
	if game.paused and published.is_finite():return
	var pose:=motion.advance(dt,game.game_time,car.position,car.rotation.y,speed,
		car.get_meta("side_speed",.0),car.get_meta("body_pitch",.0),car.get_meta("body_roll",.0),hanging_angle)
	if pose.distance_squared_to(published)>.00000004:
		ObjectValues.write(freshener,"pendulum",pose)
		published=pose

func _focus(turn:float,speed:float,dt:float,effort:float,player:=false)->void:
	_pendulum(speed,dt)
	attention.advance(dt,game.game_time,turn,speed,motion.force,car.get_meta("body_pitch",.0),
		car.get_meta("body_roll",.0),effort)
	if player:
		avatar.face.road_gaze(attention.focus,dt)
	else:
		rider.road_gaze(attention.focus,dt,true)

func _rider_pose(nod:float,lean:float,brace:float)->void:
	var pose:=attention.angles+Vector3(nod,.0,lean)
	rider.basis=Basis.from_euler(pose)*Basis(Vector3.UP,PI)
	rider.position=Vector3(.0,.006,-.036)+attention.offset+Vector3(0.,-.017,-.022)*brace

func _hands(actor: MeshInstance3D, angle: float, pitch: float) -> void:
	steering_rim.basis = Basis(Vector3.RIGHT,Riders.TILT)*Basis(Vector3.BACK,angle)
	ObjectValues.write(actor, "controls",Vector2(angle,pitch))

# Called by traffic only inside the cabin's visible range. The body,
# wheel, driver's gaze and display all use the same simulation step.
func traffic_pose(turn: float, speed: float, dt: float) -> void:
	var look := clampf(turn,-1.,1.)
	steering = lerpf(steering,look,1.-exp(-dt*10.))
	_hands(passenger,steering*.46,0.)
	_focus(look,speed,dt,.0)
	_rider_pose(-.027,.0,.0)
	_gauges(speed,960.+absf(speed)*241.,1,true)

func race_pose(turn:float,brake:float,hit:float,dt:float)->void:
	steering=lerpf(steering,clampf(turn,-1.,1.),1.-exp(-dt*11.))
	response=lerpf(response,clampf(.24*brake+hit,.0,1.),1.-exp(-dt*17.))
	var speed:float=car.get_meta("speed",.0)
	_hands(passenger,steering*.46,-response*.016)
	_gauges(speed,1500.+absf(speed)*91.,1,true)
	_focus(turn,speed,dt,response)
	_rider_pose(-.037-.103*response,.0,response)
	# Normal blinks are already timed by the portrait shader.
	var face:=Vector3(.06*response,response*.68,.0)
	if face!=rider.expression:
		rider.expression=face
		rider.finish.set_shader_parameter("reaction",face)

func patrol_pose(turn:float,cough:float,dt:float)->void:
	# Driven by the pursuit step, so animation freezes with the chase.
	var speed:float=car.get_meta("road_speed",.0)
	_gauges(speed,960.+absf(speed)*174.,-1 if speed<-.2 else 1,not car.has_meta("on_foot"))
	var aim:=clampf(turn,-1.,1.)
	steering=lerpf(steering,aim,1.-exp(-dt*8.))
	var exertion:=(.38+.62*pow(maxf(.0,sin((2.27-cough)*13.)),2.))*smoothstep(.0,.3,cough)
	response=lerpf(response,exertion,1.-exp(-dt*17.))
	if response<.001:response=0.
	_hands(passenger,steering*.46,-response*.016)
	_focus(aim,car.get_meta("road_speed",.0),dt,response)
	_rider_pose(-.034-.191*response,-.075*response,response)
	var face:=Vector3(.08*response,clampf(response*1.4,0.,1.),.0)
	if face!=rider.expression:
		rider.expression=face
		rider.finish.set_shader_parameter("reaction",face)

func _process(dt: float) -> void:
	if has_meta("door_moving"):
		driver.hide()
		if head:head.hide()
		return
	var driving: bool = game.current_car == car
	if not driving and not car.has_meta("stolen") and (car.has_meta("patrol") or car in game.traffic):
		driver.visible=false
		if head:head.visible=false
		# Traffic membership is assigned just after make_car returns.
		# Once seated in an AI car the pose doesn't require more updates.
		passenger.mesh = traffic_body
		passenger.rotation = Vector3.ZERO
		passenger.position.x = Riders.MOUNT.x
		passenger.visible = not car.has_meta("precinct") and not car.has_meta("on_foot")
		set_process(false)
		return
	var seated: bool = game.passenger if driving else car.get_meta("occupied", false)
	if passenger.visible != seated:
		passenger.visible = seated
	if seated and passenger.position.x<.0:
		# Reusing a car can turn its AI driver into a passenger. Move
		# the entire rig, release the wheel and use the lap-hand mesh.
		passenger.position.x=-Riders.MOUNT.x
		passenger.mesh=guest_body
		passenger.rotation=Vector3.ZERO
		ObjectValues.write(passenger,"controls",Vector2.ZERO)
		_rider_pose(.0,.0,.0)
	if driving and avatar and (not driver.visible or avatar.lead_id!=seated_look or avatar.outfit_serial!=seated_outfit):
		fit_driver()
		attention.reset()
		conversation=.0
		discomfort=.0
		hair_drag=Vector3.ZERO
		hair_velocity=Vector3.ZERO
	if driving != driver.visible:
		driver.visible = driving
		if head:
			head.visible = driving
	if game.paused or game.photo_mode.active:return
	if driving or opened > 0.0:
		var next := move_toward(opened,float(driving and game.windows_open),dt*1.92)
		if next != opened:
			opened = next
			ObjectValues.write(glass, "window_travel",opened)
	if not driving:
		if motion.rates!=Vector3.ZERO or absf(published.x)+absf(published.z)>.001:
			_pendulum(.0,dt)
		if last_reading.w>.0:
			_gauges(.0,.0,0,false)
		return
	var speed: float = car.get_meta("speed",.0)
	var motor: RefCounted = game.sound.motor
	if motor.vehicle==car:
		_gauges(speed,motor.rpm,motor.gear,true)
	else:
		_gauges(speed,960.,-1 if speed<-.2 else 1,true)
	var yaw: float = clampf(car.get_meta("yaw_rate",0.0),-1.0,1.0)
	var tilt: float = car.get_meta("body_pitch",0.0)
	var pulse := sin(float(game.game_time)*2.0)
	steering = lerpf(steering,yaw*0.47,1.0-exp(-dt*9.0))
	_hands(driver,steering,clampf(tilt*0.19,-0.014,0.014)+pulse*0.002)
	if head:
		_focus(yaw,speed,dt,avatar.mood.w,true)
		head.position=driver.position+Vector3(0.,.005,-.034)+attention.offset
		head.basis = Basis.from_euler(attention.angles+Vector3(.054,.0,.0)) * Basis(Vector3.UP,PI).scaled(avatar.face.scale*.965)
		if avatar.lead_id==2:
			# Keep the ends in the seat frame. Window airflow and lateral
			# loading replace the on-foot wind when that body is hidden.
			var surface:ShaderMaterial=head.material_override
			var target:=Vector3(-.009*yaw,.001*absf(yaw),clampf(-tilt*.043,-.005,.004)-.006*opened)
			var count:=maxi(1,ceili(minf(dt,.08)*120.))
			var step:=minf(dt,.08)/count
			for i in count:
				hair_velocity+=((target-hair_drag)*138.-hair_velocity*14.)*step
				hair_drag=(hair_drag+hair_velocity*step).limit_length(.017)
			surface.set_shader_parameter("shoulder_frame",Transform3D(Basis(Vector3.UP,-attention.angles.y),Vector3.ZERO))
			surface.set_shader_parameter("sleeve_lift",.0)
			surface.set_shader_parameter("trailing",hair_drag*.62)
			surface.set_shader_parameter("loose_ends",hair_drag)
			surface.set_shader_parameter("parting_drag",hair_velocity*.044)
	else:
		_pendulum(speed,dt)
	if seated:_guest_pose(dt)

func _guest_pose(dt:float)->void:
	# A comment from the right seat turns the speaker toward the
	# driver. Fade the turn through gaps between syllables.
	var spoken:Variant=rider.finish.get_shader_parameter("speech")
	var voice:Vector4=spoken if spoken is Vector4 else Vector4.ZERO
	var talking:=smoothstep(.023,.23,maxf(voice.x,voice.w))
	var smell:=smoothstep(12.,83.,float(game.cabin))
	var load:=motion.force.limit_length(8.)
	var now:float=game.game_time
	var breath:=sin(now*1.81+attention.phase*TAU)
	conversation=lerpf(conversation,talking,1.-exp(-dt*(13. if talking>conversation else 3.14)))
	discomfort=lerpf(discomfort,smell,1.-exp(-dt*4.6))
	var look:=maxf(conversation,discomfort*.41)
	passenger.rotation=Vector3(.017*breath+.062*discomfort,.084*look,-.0035*load.x)
	var pose:=Vector3(-.018+.007*breath+.097*discomfort,.015+.482*look,.036*look-.003*load.x)
	rider.basis=Basis.from_euler(pose)*Basis(Vector3.UP,PI)
	rider.position=Vector3(.0016*load.x,.006+.001*breath,-.036+.0019*load.y)
	rider.road_gaze(Vector2(.00348*look,-.00017+.00027*look),dt,true)
	var reaction:=Vector3(.13*discomfort,.59*discomfort,.0)
	if reaction.distance_squared_to(rider.expression)>.000001:
		rider.expression=reaction
		rider.finish.set_shader_parameter("reaction",reaction)

func _build(parts: Dictionary) -> void:
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.roughness = 0.52
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	parts["finish"] = finish
	var instruments := ShaderMaterial.new()
	instruments.shader = preload("res://scripts/instruments.gdshader")
	instruments.set_shader_parameter("chart",preload("res://assets/detail/navigator.res"))
	parts["instruments"] = instruments
	var panel := Parts.new()
	var black := Color("191e27")
	panel.oval(Vector3(-0.425,0.87,-1.04),Vector3(0.266,0.086,0.144),black)
	panel.oval(Vector3(0,0.883,-1.063),Vector3(0.11,0.024,0.081),black)
	for side: float in [-1.0,1.0]:
		# The front beltline moves with the door. Only the rear padding
		# is fixed, behind the seat and B-pillar.
		panel.sweep([Vector3(.794*side,.909,.511),Vector3(.794*side,.921,1.123)],[.044,.052],black)
	parts["dash"] = panel.bake()
	# Cache the seated cut in both poses. Reclaiming a traffic car
	# changes the grip and belt side, while preserving the original outfit.
	parts["guests"]=[]
	parts["motorists"]=[]
	for cut in 3:
		parts["guests"].append(Riders.new().seated(false,cut))
		parts["motorists"].append(Riders.new().seated(true,cut))
	parts["driver"]=parts["motorists"][2]
	parts["traffic"]=parts["motorists"][0]
	for lead: bool in [false,true]:
		var outfit := ShaderMaterial.new()
		outfit.shader = preload("res://scripts/rider_clothes.gdshader")
		outfit.set_shader_parameter("sports_jacket",lead)
		outfit.set_shader_parameter("pin",Riders.HUB)
		outfit.set_shader_parameter("grip_start",Riders.new().wrist_point(1.)-Riders.HUB)
		outfit.set_shader_parameter("arm_skin",preload("res://assets/portraits/epidermis.res"))
		outfit.set_shader_parameter("inkwork",preload("res://assets/type/inkwork.res"))
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			outfit.set_shader_parameter("knit_tile",preload("res://assets/detail/twill.res"))
			outfit.set_shader_parameter("dial_tile",preload("res://assets/detail/timepiece.res"))
		preload("res://scripts/surface_library.gd").skin(outfit)
		outfit.set_shader_parameter("hands_map",preload("res://assets/portraits/palm_color.res"))
		Parts.dress(outfit,3 if lead else 2)
		parts["lead_jacket" if lead else "daily_jacket"] = outfit
