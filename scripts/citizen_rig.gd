extends RefCounted

# All residents share the animated body. Bind-space coordinates keep cuffs,
# lapels and skin attached to their bones through walk and run cycles.
const StreetOutfit:=preload("res://scripts/street_outfit.gd")
const Parts := preload("res://scripts/character_mesh.gd")
const Headwear := preload("res://scripts/citizen_headwear.gd")
const Tailor := preload("res://scripts/citizen_tailor.gd")
var builds := {}
var original: Mesh
var hats := {}
var cut_shaders: Dictionary[int, Shader] = {}
var posture := preload("res://scripts/citizen_posture.gd").new()

func _set_pattern(jacket: ShaderMaterial, style: int) -> void:
	# The combined wardrobe overflows the Metal fragment compiler on Apple
	# silicon. Specialize once per cut, keeping one draw and the same material
	# for the body and hat. Distant walkers still read the pattern uniform.
	if RenderingServer.get_current_rendering_driver_name() == "metal":
		if not cut_shaders.has(style):
			var shader := Shader.new()
			shader.code = "#define GAS_CUT %d\n" % style + preload("res://scripts/clothing.gdshader").code
			cut_shaders[style] = shader
		jacket.shader = cut_shaders[style]
	jacket.set_shader_parameter("pattern", style)

func assemble(model: Node3D, body_mesh: MeshInstance3D, jacket: ShaderMaterial, variant: int, groom: bool, work_shirt := false, everyday:StreetOutfit=null) -> void:
	# Decouple stature and silhouette from the six recurring outfits.
	# A returning street ID always gets the same cut and proportions.
	var build := 0 if groom else StreetOutfit.body(variant)
	if not groom:
		model.scale.y *= 1.0 + 0.0165 * (posmod(variant * 5 + variant/11, 7) - 3)
	var rig: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var bone := BoneAttachment3D.new()
	bone.bone_name = "Head"
	rig.add_child(bone)
	bone.on_skeleton_update()
	var kind := everyday.kind if everyday else variant % 6
	var officer:=bool(jacket.get_shader_parameter("air_uniform"))
	if officer:kind=0
	elif groom:
		kind = 7
	elif jacket.get_shader_parameter("freight_worker"):
		kind = 6
	jacket.set_shader_parameter("wardrobe", kind)
	var fabric:=everyday.fabric if everyday else posmod(variant*3+variant/6, 4)
	Parts.dress(jacket, 3 if groom else fabric,true)
	var face := preload("res://scripts/portrait.gd").new()
	face.attach(bone, jacket, variant, kind)
	face.outfit=body_mesh
	var unit := 1.0 / bone.global_basis.x.length()
	face.basis = Basis(Vector3.RIGHT, -0.23).scaled(Vector3.ONE * unit)
	var atlas: String = face.mesh.get_meta("skin")
	var fitted := atlas.ends_with("_female")
	face.position = face.basis*Vector3(0.,-.014 if fitted else -.009,.002)
	var style := Tailor.Cut.DUTY if officer else Tailor.pattern(kind,jacket.get_shader_parameter("raincoat"))
	if work_shirt:style=Tailor.Cut.TEE
	_set_pattern(jacket, style)
	if original==null:original = body_mesh.mesh
	var cut := Vector3i(build, int(fitted), style)
	body_mesh.set_meta("cut",cut)
	preload("res://scripts/performer.gd").dress_resident(rig,body_mesh,fitted)
	body_mesh.mesh = _garment(body_mesh.skin,cut)
	posture.install(model,rig,body_mesh.skin,variant,model.get_parent().has_meta("line_cook"))
	# Caps were fitted to cropped and faded cuts only. A varsity jacket
	# no longer implies the cap fits this particular head.
	var capped:=kind in [0,4,6]
	if everyday and kind in [0,4]:
		capped=face.mesh.get_meta("hair") in ["short01","short04"]
		face.finish.set_shader_parameter("cap",capped)
	model.set_meta("has_hat",capped)
	var hat:MeshInstance3D
	if model.get_meta("has_hat"):
		var stamp:=8 if officer else kind
		if kind==4 and posmod(variant/6,2)==1:stamp=9
		if not hats.has(stamp):
			hats[stamp] = Headwear.new().make(stamp)
		hat = MeshInstance3D.new()
		hat.mesh = hats[stamp]
		hat.material_override = jacket
		hat.extra_cull_margin = 1.7
		bone.add_child(hat)
		hat.position = face.position
		hat.basis = face.basis.scaled(Vector3.ONE*Headwear.SCALE)
	face.listener = preload("res://scripts/citizen_attention.gd").new(face,hat,variant)
	model.get_parent().set_meta("portrait",face)


func _garment(skin:Skin,cut:Vector3i) -> Mesh:
	if not builds.has(cut):
		builds[cut] = Tailor.new().make(original, skin, cut.x, cut.y==1, cut.z)
	return builds[cut]

# The island pool can move between the shore and town. Prepare both
# sets at startup. Only the mesh changes, so animation and expressions
# survive, and entering the beach never builds a character from scratch.
func prepare_swimwear(person:Node3D) -> void:
	var model:Node3D = person.get_meta("actor_model")
	for body:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not body.has_meta("cut"):continue
		var cut:Vector3i = body.get_meta("cut")
		cut.z = Tailor.Cut.BEACH
		_garment(body.skin,cut)
		person.set_meta("outfit_mesh",body)
		return

func seaside(person:Node3D, beach:bool) -> void:
	var body:MeshInstance3D = person.get_meta("outfit_mesh")
	var cut:Vector3i = body.get_meta("cut")
	if beach:cut.z = Tailor.Cut.BEACH
	if body.mesh == builds[cut]:return
	var material: ShaderMaterial = person.get_meta("clothing")
	body.mesh = builds[cut]
	body.set_surface_override_material(0,material)
	material.set_shader_parameter("seaside", beach)
	_set_pattern(material, cut.z)

# A short additive performance over the active walk/run animation. Attach this
# only while someone is reacting. SkeletonModifier3D restores the underlying
# pose after skinning, so the hands can let go without interrupting the stride.
class Take extends SkeletonModifier3D:
	enum { HAT, NOSE, JUMP, SWOON, FAN }
	var kind: int
	var age: float

	func _aim(rig: Skeleton3D, bone: StringName, tip: StringName, direction: Vector3) -> void:
		var link := rig.find_bone(bone)
		var pose := rig.get_bone_global_pose(link)
		var axis := rig.get_bone_global_pose(rig.find_bone(tip)).origin - pose.origin
		var turn := Quaternion(axis.normalized(), direction.normalized())
		var parent := rig.get_bone_global_pose(rig.get_bone_parent(link)).basis
		var rotation := parent.get_rotation_quaternion().inverse() * turn * pose.basis.get_rotation_quaternion()
		rig.set_bone_pose_rotation(link, rotation.normalized())

	func _cover_nose(rig: Skeleton3D) -> void:
		# Solve the upper arm and forearm triangle in skeleton space. The
		# wrist stops short of the nose so the palm actually covers it.
		var head := rig.get_bone_global_pose(rig.find_bone("Head"))
		var shoulder := rig.get_bone_global_pose(rig.find_bone("LeftArm")).origin
		var elbow := rig.get_bone_global_pose(rig.find_bone("LeftForeArm")).origin
		var hand := rig.get_bone_global_pose(rig.find_bone("LeftHand")).origin
		var upper := elbow.distance_to(shoulder)
		var lower := hand.distance_to(elbow) + upper * 0.28
		var nose := head * (Basis(Vector3.RIGHT, -0.23) * Vector3(0, 0.195, 0.51) * upper)
		var distance := shoulder.distance_to(nose)
		var axis := shoulder.direction_to(nose)
		var along := (distance * distance + upper * upper - lower * lower) / (2.0 * distance)
		var bend := Vector3(0.58, -1.0, 0.34).slide(axis).normalized()
		elbow = shoulder + axis * along + bend * sqrt(maxf(0.0, upper * upper - along * along))
		_aim(rig, "LeftArm", "LeftForeArm", elbow - shoulder)
		_aim(rig, "LeftForeArm", "LeftHand", nose - elbow)
		_aim(rig, "LeftHand", "LeftHandIndex1", nose - elbow)

	func _process_modification_with_delta(_delta: float) -> void:
		var rig := get_skeleton()
		var wave := sin(age * 24.0)
		var gasp := 1.0 - smoothstep(0.18, 0.62, age)
		var peak := sin(age * 7.0)
		match kind:
			HAT:
				_aim(rig, "Head", "HeadTop_End", Vector3(0.14 * peak, 1, -0.24 * gasp))
				_aim(rig, "LeftArm", "LeftForeArm", Vector3(1, 0.65 + peak, 0.3))
				_aim(rig, "LeftForeArm", "LeftHand", Vector3(-0.59, 1, 0.08))
				_aim(rig, "RightArm", "RightForeArm", Vector3(-1, 0.26 + peak, -0.11))
				_aim(rig, "RightForeArm", "RightHand", Vector3(0.23 + 0.31 * wave, 1, 0.3))
			NOSE:
				_aim(rig, "Head", "HeadTop_End", Vector3(0.17, 1, 0.19))
				_cover_nose(rig)
				_aim(rig, "RightArm", "RightForeArm", Vector3(-0.8, -0.5, 0.84))
				_aim(rig, "RightForeArm", "RightHand", Vector3(0.62 + wave * 0.68, 1, 0.48))
			JUMP:
				_aim(rig, "Head", "HeadTop_End", Vector3(-0.14, 1, -0.38))
				_aim(rig, "LeftArm", "LeftForeArm", Vector3(1, 0.83 + wave, 0))
				_aim(rig, "LeftForeArm", "LeftHand", Vector3(0.55 * wave, 1, 0.23))
				_aim(rig, "RightArm", "RightForeArm", Vector3(-1, 0.83 - wave, 0.12))
				_aim(rig, "RightForeArm", "RightHand", Vector3(0.55 * wave, 1, 0))
				if age < 0.63:
					_aim(rig, "LeftUpLeg", "LeftLeg", Vector3(0.56, -0.84, 0.65 + 0.51 * wave))
					_aim(rig, "RightUpLeg", "RightLeg", Vector3(-0.57, -0.77, 0.76 - 0.51 * wave))
					_aim(rig, "LeftLeg", "LeftFoot", Vector3(0.19, -0.55, -1))
					_aim(rig, "RightLeg", "RightFoot", Vector3(-0.2, -0.74, -1))
			SWOON:
				_aim(rig, "Head", "HeadTop_End", Vector3(-0.39, 1, -0.37))
				_aim(rig, "LeftArm", "LeftForeArm", Vector3(0.57, 0.65, 0.51))
				_aim(rig, "LeftForeArm", "LeftHand", Vector3(-1, 0.22, -0.08))
				_aim(rig, "RightArm", "RightForeArm", Vector3(-1, 0.48 * peak, -0.4))
				_aim(rig, "RightForeArm", "RightHand", Vector3(-1, -0.23 + peak, 0.32))
			FAN:
				_aim(rig, "Head", "HeadTop_End", Vector3(0.13 * wave, 1, 0.33))
				_aim(rig, "LeftArm", "LeftForeArm", Vector3(0.5, -0.72, 0.84))
				_aim(rig, "LeftForeArm", "LeftHand", Vector3(-0.38 + 0.72 * wave, 1, 0.26))
				_aim(rig, "RightArm", "RightForeArm", Vector3(-0.5, -0.72, 0.84))
				_aim(rig, "RightForeArm", "RightHand", Vector3(0.38 + 0.72 * wave, 1, 0.26))

func react(person: Node3D, id: int) -> void:
	if person.has_meta("reaction"):
		return
	var model: Node3D = person.get_meta("actor_model")
	var rig: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var take := Take.new()
	take.kind = Take.NOSE if person.has_meta("foot_patrol") else Take.HAT if model.get_meta("has_hat") else [Take.NOSE, Take.NOSE, Take.JUMP, Take.SWOON, Take.FAN, Take.FAN][id % 6]
	take.influence = 0.0
	rig.add_child(take)
	person.set_meta("reaction", take)

func pose_reaction(person: Node3D, elapsed: float) -> float:
	var take: Take = person.get_meta("reaction")
	var cloth: ShaderMaterial = person.get_meta("clothing")
	take.age = elapsed
	var jump := take.kind == Take.JUMP
	var finish := 0.63 if jump else 1.26
	take.influence = smoothstep(0.0, 0.16, elapsed) * (1.0 - smoothstep(finish * 0.67, finish, elapsed))
	cloth.set_shader_parameter("shock", 1.0 - smoothstep(0.16, 0.49, elapsed))
	if take.kind == Take.HAT:
		cloth.set_shader_parameter("hat_flight", minf(1.0, elapsed / 0.83))
	if elapsed >= finish:
		person.remove_meta("reaction")
		take.queue_free()
		return 0.0
	var t := elapsed / finish
	return 1.93 * t * (1.0 - t) if jump else 0.0
