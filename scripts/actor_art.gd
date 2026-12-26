extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

var city: Node3D
var motion_rate:=1.
const StreetOutfit:=preload("res://scripts/street_outfit.gd")
const Gait := preload("res://scripts/citizen_gait.gd")
const Pose := preload("res://scripts/citizen_posture.gd")
const PEDESTRIAN := preload("res://assets/pedestrian.glb")
const SEDAN := preload("res://assets/sedan.glb")
var fleet:=preload("res://scripts/fleet.gd").new()
var sedan_mesh: ArrayMesh
var sedan_wheels: Dictionary = {}
var rims:=preload("res://scripts/wheel_styles.gd").new()
var hardware: Dictionary = {}
var sedan_distance := preload("res://scripts/vehicle_distance.gd").new()
var sedan_trim := preload("res://scripts/vehicle_trim.gd").new()
var leather := ShaderMaterial.new()
var cabin_parts := {}
var wagon_body := preload("res://scripts/vehicle_wagon.gd").new()
var reflected:=preload("res://scripts/reflected_traffic.gd").new()
var car_glass := ShaderMaterial.new()
var washers:=preload("res://scripts/windscreen.gd").new()
var rearview := ShaderMaterial.new()
var outfits: Array[ShaderMaterial] = []
var clothing_wetness := 0.0
var glass_wetness := 0.0
var applied_clothing_wetness := 0.0
var wagon_rubber := ShaderMaterial.new()
var sedan_rubber := ShaderMaterial.new()
# Keep these lists in sync with _reflection_sky, update_weather,
# VehicleEffects and Bodywork. New paint colours use a different material.
const PAINT_UPDATES: Array[StringName] = [&"wet", &"sun_tint", &"sun_strength", &"sky_color", &"horizon_color", &"night"]
const LAMP_UPDATES: Array[StringName] = [&"lit", &"braking", &"reversing", &"signal_side", &"lamp_power"]
var vehicle_paints: Dictionary = {}
var vehicle_shadow := ShaderMaterial.new()
var shadow_plane := PlaneMesh.new()
var ground_materials: Array[ShaderMaterial] = []
var residents := preload("res://scripts/citizen_rig.gd").new()
const StreetView := preload("res://scripts/far_walker.gd")

# These performers have no walking AI. Keep their pose updates independent
# of the player's movement so a photo camera can approach a stationary cast.
class StreetCast extends Node:
	var actors: Array[Node3D] = []
	var doorway: Node

	func _process(_delta: float) -> void:
		var camera := get_viewport().get_camera_3d()
		if not camera:
			return
		# During a shop transition the interior camera sees only the room.
		# A second camera still shows the street through the open door.
		if (camera.cull_mask & 1) == 0 and doorway and doorway.plate and doorway.plate.visible:
			camera = doorway.lens
		var eye := camera.global_position
		var street := (camera.cull_mask & 1) != 0
		for person in actors:
			if not person.is_visible_in_tree():
				continue
			var player: AnimationPlayer = person.get_meta("animation")
			var near := street and eye.distance_squared_to(person.global_position) < 54.0 * 54.0
			if player.active != near:
				player.active = near

var street_cast: StreetCast

func _init(world: Node3D) -> void:
	city = world
	car_glass.shader = preload("res://scripts/car_glass.gdshader")
	washers.setup(car_glass)
	rearview.shader = preload("res://scripts/rearview.gdshader")
	preload("res://scripts/block_light.gd").apply(rearview)
	reflected.bind(rearview)
	reflected.bind(car_glass)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		car_glass.set_shader_parameter("wiper_film",load("res://assets/detail/wipers.res"))
	preload("res://scripts/block_light.gd").apply(car_glass)
	vehicle_shadow.shader = preload("res://scripts/vehicle_shadow.gdshader")
	car_glass.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
	_update_wheel_weather()
	city.rain_changed.connect(_update_wheel_weather)
	for kind in 3:
		var patch := ShaderMaterial.new()
		patch.shader = preload("res://scripts/actor_ground.gdshader")
		patch.set_shader_parameter("actor_kind", kind)
		ground_materials.append(patch)
	sedan_mesh = _combine_sedan()
	leather.shader = preload("res://scripts/vehicle_leather.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		leather.set_shader_parameter("seat_vents",load("res://assets/detail/vented.res"))
	leather.set_shader_parameter("relief",preload("res://assets/materials/brown_leather_nor_gl.jpg"))
	leather.set_shader_parameter("fabric_map",preload("res://assets/materials/poly_wool_herringbone_diff.jpg"))
	sedan_distance.build(sedan_mesh)

func _update_wheel_weather() -> void:
	rims.casting.set_shader_parameter("wet", city.wet)
	sedan_trim.saddle.set_shader_parameter("wet", city.wet)

func person(root: Node3D, jacket: Color, variant: int, district := "", groom := false) -> void:
	var model: Node3D = PEDESTRIAN.instantiate()
	var size := 0.318
	model.position.x = float(variant % 3 - 1) * 0.015
	model.scale = Vector3.ONE * size
	model.rotation.y = PI
	root.add_child(model)
	root.set_meta("actor_model", model)
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var clothing := ShaderMaterial.new()
	clothing.shader = preload("res://scripts/clothing.gdshader")
	preload("res://scripts/surface_library.gd").skin(clothing)
	clothing.set_shader_parameter("skin_grain",preload("res://assets/portraits/epidermis.res"))
	clothing.set_shader_parameter("hands_map",preload("res://assets/portraits/palm_color.res"))
	clothing.set_shader_parameter("body_hair",preload("res://assets/portraits/beard.res"))
	clothing.set_shader_parameter("graphics",preload("res://assets/type/locals.res"))
	# The same resident wears the same print on either side of a street
	# corner. Leave some unprinted tees, workwear and jackets in the mix.
	var design:=posmod(variant*7+variant/6*5+variant/24*3,12)
	if variant>10 and posmod(variant/6,4)==3:design=-1
	var kitchen := district == "Street kitchen"
	var everyday:StreetOutfit=root.get_meta("street_outfit") if root.has_meta("street_outfit") else null
	if everyday:
		jacket=everyday.cloth(jacket)
		design=everyday.transfer
	clothing.set_shader_parameter("transfer_id",-1 if kitchen else design)
	clothing.set_shader_parameter("jacket", jacket.darkened(0.05))
	clothing.set_shader_parameter("groom", groom)
	clothing.set_shader_parameter("blink_phase", fposmod(variant * 0.618034, 1.0))
	clothing.set_shader_parameter("freight_worker", district == "Freight District" and variant % 2 == 0)
	clothing.set_shader_parameter("raincoat", district == "North Gas City" and variant % 2 != 0)
	clothing.set_shader_parameter("air_uniform",district=="Air Police")
	clothing.set_shader_parameter("office_badge", district == "Downtown" and variant % 3 == 0)
	clothing.set_shader_parameter("visitor_badge", not kitchen and variant % 6 == 3)
	clothing.set_shader_parameter("outfit", everyday.trousers if everyday else posmod(variant * 3 + variant / 4, 4))
	clothing.set_shader_parameter("wetness", applied_clothing_wetness)
	outfits.append(clothing)
	residents.assemble(model, mesh, clothing, variant, groom, kitchen, everyday)
	mesh.set_surface_override_material(0, clothing)
	root.set_meta("clothing", clothing)
	var animation: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	root.set_meta("animation", animation)
	root.set_meta("rest_phase",fposmod(.094+variant*.381966,.93))
	animate(root, 0.0)

func react(person: Node3D, id: int) -> void:
	residents.react(person, id)

# Hiding a room or choosing another clerk leaves AnimationPlayer running
# by default. Follow inherited visibility too, including a door preview.
func pause_when_hidden(person: Node3D) -> void:
	var player: AnimationPlayer = person.get_meta("animation")
	var sync := func() -> void:
		player.active = person.is_visible_in_tree()
	person.visibility_changed.connect(sync)
	sync.call()

func street_performer(person: Node3D, variant: int, limit := StreetView.LIMIT) -> void:
	if not street_cast:
		street_cast = StreetCast.new()
		street_cast.name = "StreetCast"
		city.add_child(street_cast)
	var shared: StreetView = city.get_parent().island_crowds.distant
	shared.install(person, city.forward_lighting.active, variant, limit)
	street_cast.actors.append(person)
	pause_when_hidden(person)

func animate(root: Node3D, effort: float, meters_second:=INF) -> void:
	var pavement: float = maxf(0.023, city.wet_footstep_height(root.position)) if root.get_parent() == city.get_parent() else 0.023
	var shadow: MeshInstance3D = root.get_meta("actor_shadow") if root.has_meta("actor_shadow") else null
	if shadow != null:
		shadow.position.y = pavement + 0.009
	if root.has_meta("cartoon_hero"):
		var hero: Node3D = root.get_meta("cartoon_hero")
		hero.position.y = pavement - 0.023
		hero.effort = effort
		return
	var model: Node3D = root.get_meta("actor_model")
	model.position.y = pavement - 0.023
	if root.has_meta("reaction"):
		model.position.y += residents.pose_reaction(root, 3.0 - float(root.get_meta("flee", 0.0)))
	if root.has_meta("street_view"):
		StreetView.stride(root,effort,model.position)
	var player: AnimationPlayer = root.get_meta("animation")
	var key := Pose.IDLE
	var rate := 1.
	if effort>=.9:
		key=Pose.SPRINT
		rate=Gait.SPRINT
	elif effort>=.8:
		key=Pose.RUN
		rate=Gait.RUN
	elif effort>=.05:
		key=Pose.WALK
		rate=Gait.WALK
	var change := player.current_animation!=key
	var tempo := 1.0
	if key!=Pose.IDLE and is_finite(meters_second):
		tempo=clampf(absf(meters_second)/rate,.36,1.63)
		if meters_second<0.:tempo=-tempo
	player.speed_scale=tempo*motion_rate
	if change:
		# Keep the same foot forward when crossing the walk/run boundary.
		var phase := 0.
		var match_step := key!=Pose.IDLE && player.current_animation!=Pose.IDLE && player.is_playing() && player.current_animation_length>.01
		if match_step:phase=player.current_animation_position/player.current_animation_length
		player.play(key,.17)
		if match_step:
			player.seek(phase*player.current_animation_length)
		elif key==Pose.IDLE && not root.has_meta("reaction"):
			player.seek(float(root.get_meta("rest_phase",0.))*player.current_animation_length)

func license_plate(car: Node3D, registration: String, depth: float) -> void:
	# Shared materials, unique weathering. Keep the same accents when a car
	# is borrowed, repaired or returned to traffic.
	var rng := RandomNumberGenerator.new()
	rng.seed = String(car.get_meta("registration_id",registration)).hash()
	var stamp := Vector4(rng.randf(),rng.randf(),rng.randf(),rng.randf())
	if car.has_meta("bean_01"):
		stamp.z = 0.19
		stamp.w = 0.87
	for panel in car.get_children():
		if panel is MeshInstance3D and (panel.has_meta("deformable") or panel.name == &"StreetBody"):
			ObjectValues.write(panel, "body_finish",stamp)
	var mount := Node3D.new()
	mount.name = "LicensePlate"
	var series:int=car.get_meta("series",0)
	var height:float=[.636,.496,.49,.636,.636,.71,.548,.781,.644,.755][series]
	mount.position=Vector3(0,height,depth-(.21 if series==6 else 0.))
	car.add_child(mount)
	mount.add_child(preload("res://scripts/registration.gd").press(registration,stamp.x))

var coach_trim:=ShaderMaterial.new()
# Centres of the lens surfaces in chassis metres, measured by mirror_fit.gd.
# The two donor shells use chrome. The estate uses door-mounted local glass.
const WINGS:=[
	Vector4(1.013,.983,-.540705,0.),Vector4(1.038,.858,-.327178,0.),
	Vector4(1.048,.879,-.379977,0.),Vector4(1.10135,1.10064,-1.11715,1.),
	Vector4(1.10135,1.12826,-1.13584,1.),Vector4(1.047,1.120,-.56502,0.),
	Vector4(1.055,1.272,-.556,0.),Vector4(1.075,1.227,-.686775,0.),
	Vector4(.993,1.076,-.517756,0.),Vector4(1.092,1.304,-.722554,0.),
	Vector4.ZERO,Vector4(1.011,1.029,-.733,0.),Vector4(1.015,1.016,-.747,0.),
	Vector4(1.077,1.26,-.8348,0.),Vector4(1.04,.891,-.547982,0.)]

func _wing_surface(surface:ShaderMaterial)->void:
	preload("res://scripts/block_light.gd").apply(surface)
	reflected.bind(surface)
	_reflection_sky(surface)

func mirror_trim()->ShaderMaterial:
	if not coach_trim.shader:
		coach_trim.shader=preload("res://scripts/coach_trim.gdshader")
		_wing_surface(coach_trim)
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			coach_trim.set_shader_parameter("brightwork",load("res://assets/detail/brightwork.res"))
	return coach_trim

var tail_stock:=ShaderMaterial.new()

func outlets(car:Node3D)->void:
	var id:int=fleet.design(car)
	var sockets:Array=preload("res://scripts/exhaust_routes.gd").OUTLETS[id]
	if sockets.is_empty():return
	if not tail_stock.shader:
		tail_stock.shader=preload("res://scripts/outlets.gdshader")
		tail_stock.set_shader_parameter("grain",preload("res://scripts/material_grain.gd").grain())
		preload("res://scripts/block_light.gd").apply(tail_stock)
	var bank:=MeshInstance3D.new()
	bank.name="ExhaustOutlets"
	bank.mesh=preload("res://assets/detail/outlets.res").get_meta("Bank%d"%id)
	bank.material_override=tail_stock
	bank.set_meta("deformable",true)
	bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bank.visibility_range_end=26. if id==6 else 16.
	ObjectValues.write(bank,"chassis_ratio",car.get_meta("length_ratio",1.))
	car.add_child(bank)


func sedan(parent:Node3D,color:Color,finish:int=0)->void:
	var id:int=parent.get_meta("series",0)
	if id in [3,4]:
		_beater(parent,id,color,finish)
	else:
		_modern(parent,id,color,finish)
	_wheels(parent,id)

func _modern(parent:Node3D,id:int,color:Color,finish:int)->void:
	mirror_trim()
	var ratio:float=parent.get_meta("length_ratio",1.)
	var special:=fleet.workshop(fleet.design(parent))
	var custom:=parent.has_meta("bean_01")
	var stripes:=1 if id==1 else (finish if id==0 else 0)
	var high:=ShaderMaterial.new()
	high.shader=preload("res://scripts/coach_led.gdshader")
	var stop:=ShaderMaterial.new()
	stop.shader=high.shader
	stop.set_shader_parameter("imported_tail",true)
	ObjectValues.watch(high, LAMP_UPDATES)
	ObjectValues.watch(stop, LAMP_UPDATES)
	parent.set_meta("rear_lens",stop)
	parent.set_meta("front_lens",high)
	var mouth:=Vector3(.677,.218 if id in [1,2] else .293,2.33*ratio)
	if special and special.has_meta("tailpipe"):
		mouth=special.get_meta("tailpipe")
	parent.set_meta("tailpipe",mouth)
	var lacquer:=vehicle_paint(color,finish if id==0 else (2 if id==6 else 1),custom)
	var mats:=[lacquer,car_glass,coach_trim,high,stop]
	for close in [true,false]:
		var panel:=MeshInstance3D.new()
		panel.mesh=special.get_meta("coach" if close else "street") if special else fleet.coach(id,close)
		panel.rotation.y=-PI*.5
		panel.scale=Vector3(.94,.94,1.065)
		if close:
			parent.set_meta("roll_envelope",panel.mesh.get_meta("roll_envelope"))
			panel.name="Coachwork"
			panel.visibility_range_end=sedan_distance.BODY_RANGE
			panel.set_meta("deformable",true)
			parent.set_meta("cabin_glass",panel)
		else:
			panel.name="StreetBody"
			panel.visibility_range_begin=sedan_distance.BODY_RANGE
			panel.custom_aabb=parent.get_meta("cabin_glass").get_aabb()
		for i in mats.size():panel.set_surface_override_material(i,mats[i])
		parent.add_child(panel)
		ObjectValues.write(panel, "chassis_ratio",ratio)
		ObjectValues.write(panel,"wing_frame",WINGS[fleet.design(parent)])
		ObjectValues.write(panel, "sedan_livery",stripes)
		ObjectValues.write(panel, "sedan_rear_glass",true)
		var limits:Vector2=[Vector2(.92,1.43),Vector2(.8,1.24),Vector2(.81,1.22),Vector2.ZERO,Vector2.ZERO,
			Vector2(1.05,1.64),Vector2(1.21,1.9),Vector2(1.16,1.79),Vector2(1.01,1.53),Vector2(1.24,1.87)][id]
		ObjectValues.write(panel, "panel_state",Vector4(limits.x,limits.y,0.,0.))

func _beater(parent: Node3D, id:int, color: Color, finish:int) -> void:
	var car := MeshInstance3D.new()
	car.set_meta("deformable", true)
	car.mesh = sedan_mesh
	car.rotation.y = -PI / 2.0
	# The imported car runs along X, so Z controls just its track width.
	car.scale = Vector3(0.94, 0.94, 1.065)
	for i in sedan_mesh.get_surface_count():
		var source := sedan_mesh.surface_get_material(i)
		if source.resource_name == "paint":
			car.set_surface_override_material(i, vehicle_paint(color, finish))
		elif source.resource_name.begins_with("glass"):
			car.set_surface_override_material(i, car_glass)
		elif source.resource_name in ["black.001", "chrome", "white"]:
			if not hardware.has(i):
				var hardware_finish := ShaderMaterial.new()
				hardware_finish.shader = preload("res://scripts/vehicle_hardware.gdshader")
				hardware_finish.set_shader_parameter("detail_map",source.albedo_texture)
				hardware_finish.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
				hardware_finish.set_shader_parameter("polished",source.resource_name == "chrome")
				_wing_surface(hardware_finish)
				hardware[i] = hardware_finish
			car.set_surface_override_material(i,hardware[i])
		elif source.resource_name in ["redlens", "clearlens"]:
			var lens := ShaderMaterial.new()
			var tail: bool = source.resource_name == "redlens"
			lens.shader = preload("res://scripts/vehicle_lens.gdshader")
			if RenderingServer.get_current_rendering_method()=="forward_plus":
				lens.set_shader_parameter("reflector",load("res://assets/detail/lenticular.res"))
			lens.set_shader_parameter("imported_tail", tail)
			lens.set_shader_parameter("sagging_nose",id == 4)
			lens.set_shader_parameter("lens_texture", source.albedo_texture)
			ObjectValues.watch(lens, LAMP_UPDATES)
			car.set_surface_override_material(i, lens)
			parent.set_meta("rear_lens" if tail else "front_lens", lens)
		if source.resource_name.begins_with("rubber"):
			if sedan_rubber.shader == null:
				sedan_rubber.shader = preload("res://scripts/tire_rubber.gdshader")
				preload("res://scripts/surface_library.gd").tire(sedan_rubber)
				sedan_rubber.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
				sedan_rubber.set_shader_parameter("imported", true)
				sedan_rubber.set_shader_parameter("wet", city.wet)
				sedan_rubber.set_shader_parameter("rubber_color", source.albedo_texture)
			car.set_surface_override_material(i, sedan_rubber)
	parent.add_child(car)
	var stripes:=1 if finish==3 else (0 if finish>=4 else finish)
	ObjectValues.write(car, "sedan_livery", stripes)
	ObjectValues.write(car, "sedan_rear_glass", true)
	parent.set_meta("cabin_glass", car)
	sedan_distance.body(car, parent, stripes)
	fleet.fit(parent,car,sedan_trim)
	ObjectValues.write(car,"wing_frame",WINGS[id])
	ObjectValues.write(parent.get_node("StreetBody"),"wing_frame",WINGS[id])

func _wheels(parent:Node3D,id:int)->void:
	var radius:=.399 if id in [6,9] else (.376 if id in [5,7] else .332)
	# The older donor shell has a 630 mm opening at the rolled lip.
	var vintage:=id in [3,4]
	if vintage:radius=.298
	var scale_factor:=radius/.332
	var track:float=[1.112,1.164,1.168,1.065,1.065,1.146,1.144,1.164,1.091,1.189][id]
	var axles: Array[Node3D] = []
	for center: Vector3 in sedan_wheels:
		var pivot := Node3D.new()
		pivot.position = Vector3(center.x * track, radius, center.z*float(parent.get_meta("length_ratio",1.)))
		parent.add_child(pivot)
		var wheel := MeshInstance3D.new()
		wheel.mesh = rims.build(sedan_wheels[center],fleet.design(parent),center.x)
		if id in [3,4]:
			ObjectValues.write(wheel, "steel_age",.94 if id == 3 else .58)
		wheel.scale = Vector3(1.08 if vintage else (1.32 if id in [1,2,6,9] else 1.23),1.065*scale_factor,1.065*scale_factor)
		for i in wheel.mesh.get_surface_count():
			var source := wheel.mesh.surface_get_material(i)
			if source.resource_name.begins_with("rubber"):
				if sedan_rubber.shader == null:
					sedan_rubber.shader = preload("res://scripts/tire_rubber.gdshader")
					preload("res://scripts/surface_library.gd").tire(sedan_rubber)
					sedan_rubber.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
					sedan_rubber.set_shader_parameter("imported", true)
					sedan_rubber.set_shader_parameter("wet", city.wet)
					sedan_rubber.set_shader_parameter("rubber_color", source.albedo_texture)
				wheel.set_surface_override_material(i, sedan_rubber)
		wheel.set_meta("roll_axis", Vector3.LEFT)
		wheel.set_meta("roll_radius", radius)
		pivot.add_child(wheel)
		sedan_distance.wheel(wheel, pivot, id)
		pivot.get_node("StreetWheel").scale=Vector3(scale_factor,.88 if vintage else 1.,scale_factor)
		sedan_trim.fit_caliper(pivot,wheel.scale)
		axles.append(pivot)
	parent.set_meta("axles", axles)

func _combine_sedan() -> ArrayMesh:
	var model: Node3D = SEDAN.instantiate()
	var surfaces: Dictionary = {}
	_collect_sedan(model, Transform3D.IDENTITY, surfaces)
	var result := ArrayMesh.new()
	for material in surfaces:
		var surface: SurfaceTool = surfaces[material]
		surface.set_material(material)
		surface.commit(result)
	for center: Vector3 in sedan_wheels:
		var wheel := ArrayMesh.new()
		for material in sedan_wheels[center]:
			var surface: SurfaceTool = sedan_wheels[center][material]
			surface.set_material(material)
			surface.commit(wheel)
		sedan_wheels[center] = wheel
	model.free()
	return result

func _collect_sedan(node: Node3D, parent: Transform3D, surfaces: Dictionary) -> void:
	var transform := parent * node.transform
	if node is MeshInstance3D:
		var parts := surfaces
		var mesh_transform := transform
		var part := String(node.name)
		if part.begins_with("Brake caliper") or part.begins_with("Ventilated brake rotor") or part.begins_with("Brake rotor hat") or part.begins_with("Rotor drill recess"):
			return
		if part.begins_with("107 reused") or part.begins_with("Siped tread blocks"):
			var to_car := Transform3D(Basis(Vector3.UP, -PI / 2.0).scaled(Vector3.ONE * 0.94), Vector3.ZERO)
			var bounds: AABB = node.mesh.get_aabb()
			var at := to_car * transform * bounds.get_center()
			var center := Vector3(0.761 * signf(at.x), 0.311, 1.318 * signf(at.z))
			if not sedan_wheels.has(center):
				sedan_wheels[center] = {}
			parts = sedan_wheels[center]
			mesh_transform = to_car * transform
			mesh_transform.origin -= center
		for i in node.mesh.get_surface_count():
			var material: Material = node.get_active_material(i)
			# Seats, instruments and steering are fitted to the chassis separately.
			if material.resource_name == "interior" or part.begins_with("Steering"):
				continue
			if part.begins_with("Rear registration plate") or part.begins_with("Front license plate"):
				continue
			if not parts.has(material):
				var surface := SurfaceTool.new()
				surface.begin(Mesh.PRIMITIVE_TRIANGLES)
				parts[material] = surface
			parts[material].append_from(node.mesh, i, mesh_transform)
	for child in node.get_children():
		if child is Node3D:
			_collect_sedan(child, transform, surfaces)

func estate(parent: Node3D, material: Material) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	body.mesh = wagon_body.windows if material==car_glass else wagon_body.shell
	body.set_meta("deformable", true)
	body.set_meta("estate_panel", true)
	body.material_override = material
	if material!=car_glass:ObjectValues.write(body, "wagon_body",true)
	parent.add_child(body)
	return body

func shell(parent: Node3D, profiles: Array[Vector4], material: Material) -> MeshInstance3D:
	# Profiles give lengthwise position, half-width, sill height and top height.
	var rings: Array[PackedVector3Array] = []
	for p in profiles:
		rings.append(PackedVector3Array([
			Vector3(-p.y * 0.75, p.z, p.x), Vector3(-p.y, lerpf(p.z, p.w, 0.30), p.x),
			Vector3(-p.y * 0.96, lerpf(p.z, p.w, 0.78), p.x), Vector3(-p.y * 0.69, p.w, p.x),
			Vector3(p.y * 0.69, p.w, p.x), Vector3(p.y * 0.96, lerpf(p.z, p.w, 0.78), p.x),
			Vector3(p.y, lerpf(p.z, p.w, 0.30), p.x), Vector3(p.y * 0.75, p.z, p.x)
		]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for row in range(rings.size() - 1):
		for i in 8:
			var next := (i + 1) % 8
			triangle(surface, rings[row][i], rings[row + 1][next], rings[row + 1][i])
			triangle(surface, rings[row][i], rings[row][next], rings[row + 1][next])
	for i in range(1, 7):
		triangle(surface, rings[0][0], rings[0][i + 1], rings[0][i])
		triangle(surface, rings[-1][0], rings[-1][i], rings[-1][i + 1])
	surface.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.material_override = material
	parent.add_child(part)
	return part

func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func contact_shadow(parent: Node3D, size: Vector2) -> void:
	if parent.get_meta("wagon",false):
		wagon_body.fit(parent)
		sedan_trim.fit_wagon(parent)
		for hub: Node3D in parent.get_meta("axles"):
			var close := hub.get_child(0) as MeshInstance3D
			sedan_distance.wheel(close,hub,rims.WAGON)
			var middle := hub.get_node("StreetWheel") as MeshInstance3D
			middle.position = close.position
			middle.scale = Vector3(0.38/0.33,1.32,0.38/0.33)
			for cap: GeometryInstance3D in close.get_children():
				cap.visibility_range_end = minf(24.,cap.visibility_range_end) if cap.visibility_range_end > 0. else 24.
	if parent.has_meta("cabin_glass"):
		preload("res://scripts/vehicle_cabin.gd").new().mount(parent,leather,cabin_parts)
	var kind := 2 if size.x > 1.0 else (1 if parent.has_meta("cartoon_hero") else 0)
	var shadow: MeshInstance3D = preload("res://scripts/sole_shadow.gd").new() if kind==0 else MeshInstance3D.new()
	shadow.mesh = shadow_plane
	shadow.position.y = 0.032
	var radius := size if kind == 2 else Vector2.ONE * (1.14 if kind == 1 else 0.83)
	shadow.scale = Vector3(radius.x, 1.0, radius.y)
	shadow.extra_cull_margin = 1.5
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.material_override = vehicle_shadow if kind == 2 else ground_materials[kind]
	parent.add_child(shadow)
	if kind == 2 and parent.has_meta("axles"):
		# Wheel hubs include the stretch of each chassis. The wagon's rubber
		# sits inboard of its steering pivot, so include the child offset.
		var footprint:=Vector4.ZERO
		for hub:Node3D in parent.get_meta("axles"):
			var center:Vector3=hub.transform*(hub.get_child(0) as Node3D).position
			var offset:=0 if center.z<0. else 2
			footprint[offset]=absf(center.x)
			footprint[offset+1]=center.z
		ObjectValues.write(shadow, &"axle_centers",footprint)
		ObjectValues.write(shadow, &"body_half",Vector2(size.x*.71,size.y*.854))
	parent.set_meta("actor_shadow", shadow)
	if kind == 1:
		parent.get_meta("cartoon_hero")._update_shadow()
	elif kind==0 and parent.has_meta("actor_model"):
		shadow.bind_model(parent.get_meta("actor_model"))




func vehicle_paint(color: Color, finish: int = 0, touring := false) -> ShaderMaterial:
	# Keep the clearcoat independent of the repair bay's three liveries.
	var key := Vector4(color.r, color.g, color.b, float(-1-finish if touring else finish))
	if not vehicle_paints.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://scripts/vehicle_paint.gdshader")
		surface.set_shader_parameter("touring",touring)
		surface.set_shader_parameter("tread_throw",preload("res://assets/detail/tread_throw.res"))
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			surface.set_shader_parameter("clear_finish",load("res://assets/detail/lacquer.res"))
			surface.set_shader_parameter("wheel_spray",load("res://assets/detail/silt.res"))
			surface.set_shader_parameter("beaded_coat",load("res://assets/detail/beads.res"))
			if finish>=5:
				surface.set_shader_parameter("metal_scale",load("res://assets/detail/scale_rust.res"))
		preload("res://scripts/block_light.gd").apply(surface)
		reflected.bind(surface)
		surface.set_shader_parameter("paint_color", color)
		surface.set_shader_parameter("department",preload("res://assets/department.res"))
		surface.set_shader_parameter("finish", finish)
		surface.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
		surface.set_shader_parameter("road_grit",preload("res://assets/materials/asphalt_03_diff.jpg"))
		surface.set_shader_parameter("wet", city.wet)
		_reflection_sky(surface)
		ObjectValues.watch(surface, PAINT_UPDATES)
		vehicle_paints[key] = surface
	return vehicle_paints[key]

func update_weather() -> void:
	update_glass_sky()
	for paint: ShaderMaterial in vehicle_paints.values():
		paint.set_shader_parameter("wet", city.wet)
	for rubber: ShaderMaterial in [sedan_rubber, wagon_rubber]:
		if rubber.shader != null:
			rubber.set_shader_parameter("wet", city.wet)

func _reflection_sky(surface: ShaderMaterial) -> void:
	if city.sun != null:
		surface.set_shader_parameter("sun_tint",city.sun.light_color)
	surface.set_shader_parameter("sun_strength",0.0 if city.night else 0.12 if city.wet else 1.0)
	surface.set_shader_parameter("sky_color", city.skyline.sky_top_color)
	surface.set_shader_parameter("horizon_color", city.skyline.sky_horizon_color)
	surface.set_shader_parameter("night", city.night)

func update_glass_sky() -> void:
	for patch in ground_materials:
		patch.set_shader_parameter("night", city.night)
	_reflection_sky(car_glass)
	_reflection_sky(rearview)
	if coach_trim.shader:_reflection_sky(coach_trim)
	for trim:ShaderMaterial in hardware.values():_reflection_sky(trim)
	for paint: ShaderMaterial in vehicle_paints.values():
		_reflection_sky(paint)
	vehicle_shadow.set_shader_parameter("night", city.night)
	rims.casting.set_shader_parameter("night",city.night)
	sedan_trim.saddle.set_shader_parameter("night",city.night)

func update_surface_weather(delta: float) -> void:
	var moisture:=sqrt(city.weather.rain)
	var next := move_toward(glass_wetness, moisture, delta * (0.65 if city.wet else 0.082))
	if next != glass_wetness:
		glass_wetness = next
		car_glass.set_shader_parameter("wetness", glass_wetness)
	clothing_wetness = move_toward(clothing_wetness, moisture, delta * (0.22 if city.wet else 0.047))
	var level := snappedf(clothing_wetness, 0.025)
	if is_equal_approx(level, applied_clothing_wetness):
		return
	applied_clothing_wetness = level
	for outfit in outfits:
		outfit.set_shader_parameter("wetness", level)


func tire_material() -> ShaderMaterial:
	if wagon_rubber.shader == null:
		wagon_rubber.shader = preload("res://scripts/tire_rubber.gdshader")
		preload("res://scripts/surface_library.gd").tire(wagon_rubber)
		wagon_rubber.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
		wagon_rubber.set_shader_parameter("wet", city.wet)
	return wagon_rubber
