extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

const Parts := preload("res://scripts/character_mesh.gd")
const Tailor := preload("res://scripts/tailored_clothes.gd")
const FINISH := preload("res://scripts/cartoon_hero.gdshader")
const INK := Color("261438")
const PURPLE := Color("692e86")
const CUFF := Color("3d2155")
const PANTS := Color("33304b")
const ROSE := Color("cf365d")
const CREAM := Color("fff2d6")
const GOLD := Color("ffbd45")
const SKIN := Color("d79f84")
const HEAD_SCALE := Vector3(1.033,.981,1.)
const HIP := 0.874
const LEG_LENGTH := 0.396
const Denim:=preload("res://scripts/player_denim.gd")
const LEG_PROFILE:=[
	[-0.774,0.051,0.052,0.0],[-0.752,0.057,0.063,0.0],
	[-0.728,0.055,0.059,0.001],[-0.679,0.057,0.067,0.004],
	[-0.612,0.064,0.075,0.011],[-0.536,0.073,0.081,0.018],
	[-0.489,0.072,0.079,0.014],[-0.445,0.067,0.073,0.004],
	[-0.397,0.066,0.075,-0.004],[-0.376,0.067,0.078,-0.005],
	[-0.332,0.071,0.083,-0.006],[-0.271,0.078,0.095,-0.004],
	[-0.202,0.085,0.103,-0.004],[-0.133,0.092,0.111,-0.001],
	[-0.055,0.094,0.116,0.01],[0.007,0.083,0.094,0.011],
	[0.039,0.052,0.071,0.009],[0.049,0.002,0.002,0.008]
]
const Capture:=preload("res://scripts/captured_pose.gd")
const Stride := preload("res://scripts/stride.gd")
const ANKLE := Stride.ANKLE
var transfer:=preload("res://scripts/travel_pose.gd").new()
var planting:=preload("res://scripts/foot_plant.gd").new()
var shoe_targets := PackedVector3Array([Vector3.ZERO,Vector3.ZERO])
const SHOULDER := 0.444
const UPPER_ARM := 0.289

var finishes: Dictionary = {}
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var feet: Array[Node3D] = []
var ankle_cuffs:Array[MeshInstance3D]=[]
var original_cuffs:Array[Mesh]=[]
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var lead_id:=0
var outfit_serial:=0
var cuffs:Array[MeshInstance3D]=[]
var jacket := MeshInstance3D.new()
var sleeves: Array[MeshInstance3D] = []
var trousers: Array[MeshInstance3D] = []
var guided:=false
var stage_target:=Vector3.INF
var hauling:=false
var wrists: Array[Node3D] = []
var palms:Array[MeshInstance3D]=[]
var fingers := palm_material()

static func palm_material() -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://scripts/hand.gdshader")
	skin.set_shader_parameter("palm",preload("res://assets/portraits/palm_color.res"))
	preload("res://scripts/surface_library.gd").skin(skin)
	skin.set_shader_parameter("pores",preload("res://assets/portraits/epidermis.res"))
	return skin

var grip := 0.
var jersey:MeshInstance3D
const ClothMotion:=preload("res://scripts/fabric_motion.gd")
var fabric:=ClothMotion.new()
var cotton:=preload("res://scripts/shirt_dynamics.gd").new()
var sleeve_motion:=[ClothMotion.new(),ClothMotion.new()]
var performer:=preload("res://scripts/performer.gd").new()
var pelvis: Node3D
var body: Node3D
var head: Node3D
var face := preload("res://scripts/portrait.gd").new()
var pride := 0.
var mood := Vector4.ZERO
var speech_pose := Vector4.ZERO
var listening:=.0
var greeting:=2.
var passing_by:=false
var focus_turn:=Vector2.ZERO
var game: Node3D
var effort := 0.0
var stride := 0.0
var speed := 0.0
var clock := 0.0
var heading := 0.0
var turn := 0.0

func finish(color: Color) -> ShaderMaterial:
	if not finishes.has(color):
		var surface := ShaderMaterial.new()
		surface.shader = FINISH
		Parts.dress(surface, 3)
		preload("res://scripts/surface_library.gd").skin(surface)
		surface.set_shader_parameter("patches",preload("res://assets/type/locals.res"))
		finishes[color] = surface
	return finishes[color]

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func _ready() -> void:
	game = get_parent().get_parent()
	heading = get_parent().rotation.y
	name = "TitleCharacter"
	pelvis = _joint(self, Vector3.UP * HIP)
	body = _joint(self, Vector3.UP * HIP)
	head = _joint(body, Vector3(0, 0.574, -0.014))
	_build_jacket()
	_build_face()
	for side: float in [-1.0, 1.0]:
		_build_arm(side)
		_build_leg(side)
	_pose(0.0)
	# Keep the fitting forms for the cabin, outfit previews and IK
	# measurements. The continuous rig is the visible body on foot.
	jacket.hide()
	for part in sleeves+trousers:part.hide()
	performer.attach(self)

func choose_lead(id:int)->void:
	if id==0 or lead_id==id:return
	lead_id=id
	planting.reset()
	speech_pose=Vector4.ZERO
	_unfocus()
	face.finish.set_shader_parameter("speech",speech_pose)
	var woman:=id==2
	var make:=preload("res://scripts/player_tee.gd")
	jacket.mesh=make.new().shirt(woman)
	if not jersey:
		jersey=MeshInstance3D.new()
		jersey.name="Cotton"
		body.add_child(jersey)
		jersey.material_override=finish(PURPLE)
		ObjectValues.write(jersey, "hinge",-1.)
	# Blender settled the outer shell over the hips. Keep the live waist,
	# shoulder and knee controls on the same node.
	jersey.mesh = preload("res://assets/detail/singer_tee.res") if woman else preload("res://assets/detail/finger_tee.res")
	fabric.reset()
	cotton.reset()
	cotton.publish(jersey)
	for spring in sleeve_motion:spring.reset()
	var material:=finish(PURPLE)
	material.set_shader_parameter("lead_id",id)
	material.set_shader_parameter("knit_tile",preload("res://assets/detail/twill.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("ink_surface",load("res://assets/detail/plastisol.res"))
		material.set_shader_parameter("dial_tile",load("res://assets/detail/timepiece.res"))
	material.set_shader_parameter("arm_skin",preload("res://assets/portraits/epidermis.res"))
	fingers.set_shader_parameter("bare_arm",true)
	material.set_shader_parameter("screen_print",preload("res://assets/type/hearts.res") if woman else preload("res://assets/type/finger.res"))
	material.set_shader_parameter("inkwork",preload("res://assets/type/inkwork.res"))
	for i in 2:
		cuffs[i].hide()
		sleeves[i].mesh=make.new().sleeve_and_trim(woman,i==0)
		sleeves[i].show()
		arms[i].position.x=shoulder_span()*(-1. if i==0 else 1.)
		var scale_hand:=.993 if woman else 1.058
		palms[i].scale=Vector3(scale_hand if i==0 else -scale_hand,scale_hand,scale_hand)
		var side:=-1. if i==0 else 1.
		var cut:=LEG_PROFILE.slice(0,14)
		cut.append_array([[Denim.JOIN,.092,.111,.0],[-.055,.094,.116,.01],[.024,.082,.094,.01]])
		trousers[i].mesh=Denim.new().cut(cut,side,woman,PANTS)
		_fit_waist(i)
		var footwear:MeshInstance3D=feet[i].get_child(0)
		if woman:
			var boot:=preload("res://scripts/city_boot.gd")
			footwear.mesh=boot.new().foot(side)
			ankle_cuffs[i].mesh=boot.new().shaft(side)
			_fit_boot(i)
		else:
			var shoe:=Tailor.new()
			shoe.sneaker(side,Color("5e4132"),Color("322723"),Color("ebe0ce"),Color("8d6946"))
			footwear.mesh=shoe.bake()
			ankle_cuffs[i].mesh=original_cuffs[i]
	pelvis.get_child(0).hide()
	head.position.y=.524 if woman else .54
	face.cast_lead(woman)
	fingers.set_shader_parameter("complexion",face.complexion)
	performer.select_body(woman)
	face.scale=Vector3(1.063,1.039,1.023) if woman else Vector3(.995,.965,.969)

func shoulder_span()->float:
	return .153 if lead_id==2 else .178 if lead_id==1 else .198

func make_shirt()->ArrayMesh:
	var mesh := Tailor.new()
	# A ribbed waistband, fabric folds, fitted waist and a broader yoke.
	mesh.garment([
		[-0.022, 0.158, 0.118, 0.004], [0.016, 0.208, 0.155, 0.002],
		[0.077, 0.197, 0.146, 0.0], [0.093, 0.186, 0.138, 0.001],
		[0.124, 0.192, 0.138, -0.001], [0.16, 0.177, 0.13, -0.003],
		[0.205, 0.182, 0.132, -0.002], [0.279, 0.192, 0.141, -0.002],
		[0.362, 0.21, 0.15, -0.006], [0.425, 0.218, 0.142, -0.002],
		[0.475, 0.215, 0.121, 0.002], [0.504, 0.172, 0.109, 0.003],
		[0.534, 0.111, 0.089, 0.002], [0.542, 0.035, 0.056, 0.001]
	], PURPLE, Parts.JACKET, 1.0, 52)
	mesh.shape([[.507,.083,.087,-.007],[.531,.076,.076,-.012],[.547,.064,.068,-.012],[.542,.059,.059,-.012]],INK,Parts.KNIT,.6,52)
	_round_waist(mesh)
	return mesh.bake()

func _build_jacket() -> void:
	var belt := Parts.new()
	belt.shape([
		[-0.093, 0.024, 0.044, 0.0], [-0.074, 0.108, 0.08, 0.003],
		[-0.044, 0.174, 0.105, 0.005], [0.001, 0.188, 0.128, 0.008],
		[0.051, 0.159, 0.095, 0.007]
	], PANTS.darkened(0.24), Parts.SOLID, 0.21, 32)
	belt.shape([
		[-0.044, 0.178, 0.137, 0.005], [-0.038, 0.201, 0.146, 0.004],
		[0.049, 0.19, 0.14, 0.004], [0.058, 0.147, 0.115, 0.004]
	], CUFF, Parts.KNIT, 0.4, 32)
	_round_waist(belt)
	belt.attach(pelvis, finish(PURPLE))
	var mesh := Tailor.new()
	# A ribbed waistband, fabric folds, fitted waist and a broader yoke.
	mesh.garment([
		[-0.022, 0.158, 0.118, 0.004], [0.016, 0.208, 0.155, 0.002],
		[0.077, 0.197, 0.146, 0.0], [0.093, 0.186, 0.138, 0.001],
		[0.124, 0.192, 0.138, -0.001], [0.16, 0.177, 0.13, -0.003],
		[0.205, 0.182, 0.132, -0.002], [0.279, 0.192, 0.141, -0.002],
		[0.362, 0.21, 0.15, -0.006], [0.425, 0.218, 0.142, -0.002],
		[0.475, 0.215, 0.121, 0.002], [0.504, 0.172, 0.109, 0.003],
		[0.534, 0.111, 0.089, 0.002], [0.542, 0.035, 0.056, 0.001]
	], PURPLE, Parts.JACKET, 1.0, 52)
	mesh.track_collar(PURPLE)
	# Bound crew neck beneath the open lapels.
	mesh.shape([[.518,.066,.062,-.012],[.53,.074,.069,-.013],
		[.537,.074,.071,-.013],[.543,.07,.07,-.013],
		[.545,.067,.067,-.013],[.544,.064,.065,-.013],
		[.536,.059,.057,-.012],[.520,.055,.052,-.009]],
		CREAM.darkened(.174),Parts.KNIT,.46,64)
	for side: float in [-1.0, 1.0]:
		mesh.oval(Vector3(side * 0.148, 0.213, -0.08), Vector3(0.005, 0.012, 0.007), GOLD, 0.1, -0.52 * side, Parts.METAL)
	mesh.oval(Vector3(0, 0.390, -0.154), Vector3(0.010, 0.014, 0.007), GOLD, 0.21, -0.16, Parts.METAL)
	var pull := []
	var gauges := []
	for i in 15:
		var t := i*TAU/14.0
		pull.append(Vector3(0.009*cos(t), 0.373 + 0.017*sin(t), -0.165+0.004*sin(t)))
		gauges.append(0.0027)
	mesh.sweep(pull, gauges, GOLD, 0.06, Parts.METAL, 6)
	# Uniform distances along the hanging chain keep the upper links
	# interlocked when the path turns steeply up behind the lapel.
	var chain := Curve3D.new()
	chain.bake_interval = 0.001
	# Follow the curved front of the jersey. The outer links disappear
	# into the collar just behind the ribbed edge at each side.
	var knots := [Vector3(0,.452,-.136), Vector3(.019,.458,-.132),
		Vector3(.032,.469,-.126), Vector3(.045,.488,-.1155),
		Vector3(.054,.507,-.104), Vector3(.059,.516,-.098),
		Vector3(.063,.524,-.09), Vector3(.064,.531,-.076),
		Vector3(.063,.531,-.058), Vector3(.061,.529,-.031),
		Vector3(.054,.523,-.004), Vector3(.038,.513,.014)]
	for i in range(1-knots.size(),knots.size()):
		var p:Vector3 = knots[absi(i)]
		p.x *= signi(i)
		chain.add_point(p)
	for i in range(1,chain.point_count-1):
		var slope := (chain.get_point_position(i+1)-chain.get_point_position(i-1))/6.0
		chain.set_point_in(i,-slope)
		chain.set_point_out(i,slope)
	var length := chain.get_baked_length()
	var links := roundi(length/0.0122)
	for i in links:
		var t := (i+0.5)*length/links
		var center := chain.sample_baked(t,true)
		var along := (chain.sample_baked(t+0.003,true)-chain.sample_baked(t-0.003,true)).normalized()
		var out := Vector3(center.x*2.0,0.06,center.z).normalized()
		var normal := out.cross(along).normalized().rotated(along, (0.71 if i % 2 else -0.71))
		var path := []
		var widths := []
		for j in 17:
			var angle := j * TAU / 16.0
			path.append(center + 0.009 * along * sin(angle) + 0.0049 * normal * cos(angle))
			widths.append(0.0021)
		mesh.sweep(path, widths, GOLD, 0.06, Parts.METAL, 8)
	_round_waist(mesh)
	jacket.mesh = mesh.bake()
	jacket.material_override = finish(PURPLE)
	ObjectValues.write(jacket, "hinge",-1.)
	body.add_child(jacket)

# Tailor the lower jacket with its zipper, piping, pockets and waistband.
# Taper before the collar and the leg joints, retaining the original reach.
func _round_waist(piece:Parts) -> void:
	for i in piece.positions.size():
		var p:=piece.positions[i]
		var t:=smoothstep(-.09,.09,p.y)*(1.-smoothstep(.20,.425,p.y))
		var fullness:=t*(.72+.28*(1.-smoothstep(-.12,.02,p.z)))
		p.x*=1.+.105*t
		p.z=p.z*(1.+.19*fullness)-.015*fullness
		piece.positions[i]=p

func _build_arm(side: float) -> void:
	var arm := _joint(body, Vector3(side * 0.198, SHOULDER, 0.0))
	var elbow := _joint(arm, Vector3.DOWN * UPPER_ARM)
	arms.append(arm)
	elbows.append(elbow)
	var sleeve := Tailor.new()
	sleeve.garment([
		[-0.507,0.043,0.046,0],[-0.493,0.053,0.054,0],
		[-0.467,0.054,0.057,0.001],[-0.441,0.052,0.061,0.003],
		[-0.383,0.064,0.068,0.004],[-0.341,0.065,0.069,0.007],
		[-0.302,0.065,0.067,0.009],[-0.281,0.062,0.068,0.008],
		[-0.255,0.064,0.072,0.004],[-0.213,0.068,0.075,-0.002],
		[-0.179,0.072,0.079,-0.004],[-0.134,0.077,0.084,-0.007],
		[-0.076,0.075,0.084,-0.004],[-0.039,0.077,0.087,0.0],
		[-0.008,0.078,0.089,0.001],[0.028,0.070,0.079,0.0],
		[0.055,0.052,0.064,0.0],[0.068,0.032,0.038,0.0],[0.075,0.001,0.001,0.0]
	],PURPLE,Parts.STRIPE,side)
	sleeves.append(_hinge(arm,sleeve,UPPER_ARM))
	var lower := Tailor.new()
	lower.shape([[-.232,.006,.013,.0],[-.242,.018,.024,.0],[-.246,.026,.031,.0],[-0.246,0.03,0.032,0.0],[-0.244,0.04,0.042,0.0],
		[-0.240,0.042,0.044,0.0],[-0.211,0.045,0.047,0.0],[-0.202,0.051,0.052,0.0],
		[-0.199,0.044,0.045,0.0]],CUFF,Parts.KNIT,0.55)
	lower.shape([[-0.235,0.043,0.046,0.0],[-0.231,0.044,0.046,0.0]],ROSE,Parts.KNIT,0.55)
	lower.shape([[-0.227,0.044,0.046,0.0],[-0.224,0.044,0.046,0.0]],CREAM,Parts.KNIT,0.55)
	if side < 0.0:
		lower.timepiece()
	lower.attach(elbow, finish(PURPLE))
	cuffs.append(elbow.get_child(-1))
	var wrist := _joint(elbow,Vector3.DOWN*0.237)
	wrists.append(wrist)
	var hand := MeshInstance3D.new()
	hand.name = "Hand"
	hand.mesh = preload("res://assets/portraits/palm.res")
	hand.material_override = fingers
	hand.scale.x = -side
	wrist.add_child(hand)
	palms.append(hand)

func clench(amount: float) -> void:
	if amount == grip and not hauling and not game.backlot.carrying:return
	hauling=game.backlot.carrying
	grip = amount
	for hand in palms:
		ObjectValues.write(hand, "grip",grip)

# Pose a single continuous garment using the existing arm and leg pivots.
func _hinge(pivot: Node3D, cloth: Tailor, joint: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = cloth.bake()
	part.material_override = finish(PURPLE)
	part.extra_cull_margin = 0.63
	pivot.add_child(part)
	ObjectValues.write(part, "hinge",joint)
	return part

func _bend(mesh: MeshInstance3D, joint: Node3D) -> void:
	var q := joint.quaternion
	ObjectValues.write(mesh, "rotation_at_joint",Vector4(q.x,q.y,q.z,q.w))

func _build_leg(side: float) -> void:
	var hip := _joint(self, Vector3(side * 0.091, HIP, 0))
	var knee := _joint(hip, Vector3.DOWN * LEG_LENGTH)
	var ankle := _joint(knee, Vector3.DOWN * LEG_LENGTH)
	legs.append(hip)
	knees.append(knee)
	feet.append(ankle)
	var jeans := Tailor.new()
	jeans.garment(LEG_PROFILE,PANTS,Parts.THIGH,side)
	trousers.append(_hinge(hip,jeans,LEG_LENGTH))
	var calf := Parts.new()
	calf.shape([[-0.393,0.047,0.048,0.0],[-0.389,0.054,0.053,0],
		[-0.375,0.055,0.057,0],[-0.369,0.051,0.054,0]],PANTS,Parts.KNIT,0.45)
	calf.attach(knee, finish(PURPLE))
	ankle_cuffs.append(knee.get_child(-1))
	original_cuffs.append(ankle_cuffs.back().mesh)
	var shoe := Tailor.new()
	shoe.sneaker(side,CUFF,INK,CREAM,ROSE)
	shoe.attach(ankle, finish(PURPLE))

func _build_face() -> void:
	face.attach(head, finish(PURPLE), -1, -1)
	face.rotation.y = PI
	face.position = Vector3(0.0,0.007,-0.018)
	face.scale = HEAD_SCALE

# The close-up and the head in the driver's seat share this material.
# A squeeze releases before the laugh, which lasts beyond the cloud.
func perform(delta: float, kick: float) -> void:
	var seated: bool = game.current_car != null
	var joy := 0.
	var pant := 0.
	var brace := 0.
	var wince := 0.
	if kick > .45:
		pride = 1.
	else:
		pride = maxf(0.,pride-delta*.70)
	joy = smoothstep(.0,.49,pride)*(1.-smoothstep(.81,.98,pride))
	if seated:
		var steering: float = absf(game.current_car.get_meta("yaw_rate",0.))
		brace = .13+.63*smoothstep(.35,1.37,steering)
		joy = maxf(joy,.66*game.nitrous.power)
		wince = smoothstep(.82,1.05,game.impact_cooldown)
		kick *= .56
	else:
		var bout: RefCounted = game.boxing
		pant = maxf(smoothstep(.45,1.,speed),smoothstep(0.,1.,bout.tired))
		wince = maxf(smoothstep(.12,.37,bout.hurt),.6*smoothstep(.013,.058,game.runner.compression))
		brace = maxf(bout.ready,.36*pant)
		if game.jump_height>.2:
			joy = maxf(joy,.68*smoothstep(.2,1.1,game.jump_height))
	var next := Vector4(
		move_toward(mood.x,pant,delta*(1.34 if pant>mood.x else .51)),
		move_toward(mood.y,brace,delta*4.1),
		move_toward(mood.z,joy,delta*4.9),
		move_toward(mood.w,maxf(kick,wince),delta*13.4))
	if next != mood:
		mood = next
		face.finish.set_shader_parameter("effort",mood)
	if seated and not game.current_car.has_node("Cockpit"):
		# A full cabin owns eye and neck movement together. Vehicles
		# without an interior still steer the gaze away from the camera.
		var yaw:=float(game.current_car.get_meta("yaw_rate",0.))
		face.road_gaze(Vector2(clampf(yaw*.0025,-.003,.003),-.00017),delta)

# Story conversations can hold locomotion still while dialogue plays.
# The driver and the pedestrian share the same face material.
func speak(pose:Vector4,delta:float)->void:
	if speech_pose==pose:return
	var speed:=39. if pose.x>speech_pose.x else 24.
	speech_pose=speech_pose.lerp(pose,1.-exp(-speed*delta))
	if speech_pose.distance_squared_to(pose)<.000016:speech_pose=pose
	face.finish.set_shader_parameter("speech",speech_pose)

func _unfocus()->void:
	stage_target=Vector3.INF
	face.partner_eye=Vector3.INF
	listening=.0
	focus_turn=Vector2.ZERO

# Track only the active spatial voice. The eyes find the speaker first,
# then the neck follows. Distances and angles are relative to the player's
# own facing, so orbiting the camera can't change the pose.
func listen_to(talker:MeshInstance3D,dt:float)->void:
	var active:=is_instance_valid(talker) and talker!=face and talker.is_visible_in_tree()
	_follow_mark(talker.to_global(Vector3(.0,.1127,.103)) if active else Vector3.INF,dt,true)

func watch_mark(point:Vector3,dt:float)->void:
	stage_target=point
	_follow_mark(point,dt,false)

func _follow_mark(eyes:Vector3,dt:float,greet:bool)->void:
	var interest:=.0
	face.partner_eye=Vector3.INF
	if eyes.is_finite():
		var delta:=to_local(eyes)-Vector3(.0,body.position.y+head.position.y+.1127,-.091)
		var reach:=delta.length()
		var offset:=atan2(-delta.x,-delta.z)
		interest=(1.-smoothstep(.934,1.648,absf(offset)))*(1.-smoothstep(4.6,8.1,reach))*smoothstep(.2,.61,reach)
		interest*=1.-smoothstep(.24,.63,speed)
		if interest>.041:
			var look:=Vector2(clampf(offset,-.854,.854),clampf(atan2(delta.y,Vector2(delta.x,delta.z).length()),-.244,.219))
			focus_turn=focus_turn.lerp(look,1.-exp(-dt*8.64))
			face.partner_eye=eyes
	if greet and interest>.34 and listening<.015 and greeting>=2.:
		greeting=.0
		passing_by=speed>.083
	listening=lerpf(listening,interest,1.-exp(-dt*(11.32 if interest>listening else 5.12)))
	if listening<.001 and interest==.0:_unfocus()

func _process(delta: float) -> void:
	if not game.running or game.paused:return
	if not game.photo_mode.active:speak(game.sound.voices.hero_pose(),delta)
	if game.campaign.frozen() or game.photo_mode.active or game.destination_map.visible or game.game_interface.choice_overlay.visible:
		return
	if game.wrecks.dead or game.campaign.shifts.paused or game.midway.trip.seated:return
	delta*=game.wrecks.scale_time
	var beat := clampf(1.0 - game.fart_cooldown / 0.55, 0.0, 1.0)
	var kick := smoothstep(0.0, 0.16, beat) * (1.0 - smoothstep(0.25, 1.0, beat))
	perform(delta,kick)
	if guided:
		planting.reset()
		if not stage_target.is_finite():_unfocus()
		return
	if not visible or not get_parent().visible:
		planting.reset()
		_unfocus()
		speed = 0.0
		turn = 0.0
		heading = get_parent().rotation.y
		return
	clock += delta
	# Let the shoulders trail quick steering changes for a few frames. The
	# gameplay root and facing direction always respond immediately.
	var facing: float = get_parent().rotation.y
	turn = clampf(turn * exp(-10.0 * delta) + angle_difference(heading, facing), -0.37, 0.37)
	heading = facing
	speed = move_toward(speed, effort, delta * 6.6)
	stride = game.runner.phase
	greeting=minf(2.,greeting+delta)
	var spatial=game.sound.voices.locals
	if spatial.duration>.0 or listening>.0:
		var talking:bool=not game.pranks.enabled and not game.backlot.carrying and game.boxing.ready<.1 and game.jump_height<.05
		listen_to(spatial.speaker_face() if talking else null,delta)
	street_pose(delta,kick)
	if game.campaign.shifts.playing and game.campaign.shifts.carrying:
		game.campaign.shifts.art.serve(self)
		_update_shadow()
	elif game.pranks.enabled and game.pranks.prop.visible:
		carry(game.pranks.prop.transform,1.,game.pranks.recoil)
		_update_shadow()

func street_pose(dt:float,kick:float)->void:
	# Only live foot travel owns a world-space contact history. Staged
	# poses, vehicles, flight and deliberate kicking keep authored targets.
	var meters:float=game.runner.speed
	if kick>.001 or game.runner.flight or game.jump_height>.01 or game.boxing.ready>.01 \
			or absf(effort-minf(1.,meters/Stride.SPRINT))>.032:
		planting.reset()
	else:
		planting.begin(get_parent().global_transform,dt,meters)
		if planting.fresh:transfer.reset(meters)
		elif planting.active:transfer.advance(dt,meters,-planting.change.basis.get_euler().y,stride)
	_pose(kick)
	planting.active=false

# Place both shoes first. This gives the pelvis a reachable height at
# touchdown, even with one foot on the curb and the other on the street.
func _support(at: float, shift: float, walk: float, spread: float, airborne: float) -> float:
	var actor := get_parent() as Node3D
	var height := at
	var meters:=planting.speed if planting.active else speed*Stride.SPRINT
	if planting.active:walk=smoothstep(.0,.73,meters)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var step := Vector3(-side*.11,ANKLE,0.)
		if walk > 0.:
			step = step.lerp(Stride.sample(stride+i*PI,meters),walk)
		var x:=side*(.092+spread)
		if planting.active:
			var yaw:=-side*(.26-.18*walk-.028*smoothstep(.0,.62,speed))
			step=planting.place(i,step,side*spread,yaw,stride+i*PI)
			x=planting.feet[i].at.x
		if airborne < .04:
			var probe := actor.global_transform * Vector3(x,0.,-step.x)
			var curb := maxf(0.,game.city.wet_footstep_height(probe)-.023)
			var grade:float = game.Relief.ground(probe)-game.Relief.ground(actor.global_position)
			step.y += clampf(curb-game.runner.ground+grade,-.115,.15)
			var u := fposmod(stride+i*PI,TAU)/PI
			var support := Stride.contact_span(Stride.length_at(meters))
			var flight := maxf(0.,minf(u-support,2.-u))
			var grounded := planting.feet[i].support if planting.active else 1.-walk*smoothstep(.0,.13,flight)
			if grounded>0.:
				var lateral := x-side*.092-shift
				var reach := sqrt(maxf(.01,(LEG_LENGTH*1.994)**2-lateral*lateral-step.x*step.x))
				var limit := maxf(at-.087,step.y+reach)
				# Ease the transition into a bent knee before it locks.
				var blend := maxf(0.,.024-absf(height-limit))
				height = lerpf(height,minf(height,limit)-blend*blend/.096,grounded)
		shoe_targets[i] = step
	return height

# The greeting is a rotation over the walking pose. Basis.slerp also
# interpolates scale, which accumulates error when Euler edits reuse a joint.
func _gesture(joint:Node3D,target:Basis,weight:float)->void:
	var start:=joint.basis.get_rotation_quaternion()
	joint.basis=Basis(start.slerp(target.get_rotation_quaternion(),weight).normalized())

func _pose(kick: float) -> void:
	var run := smoothstep(0.6, 1.0, speed)
	var move := smoothstep(0.0, 0.62, speed)
	var still := 1.0 - move
	var airborne := smoothstep(0.0, 1.55, game.jump_height)
	var breath := sin(clock * 2.4)
	var stance := sin(clock * 0.92)
	var sway := cos(stride + 0.34) * move
	var rebound := -cos(2.0 * stride - 1.34)
	var walking := smoothstep(0.,.091,speed)
	var jog := smoothstep(.205,.61,speed)
	# At walking pace transfer weight onto the loaded leg. Let the chest
	# settle just after contact, and the wrists lag behind the elbows.
	var stroll := walking*(1.-jog)*(1.-airborne)*(1.-kick)
	var weight_shift := sin(stride-.11)*stroll
	var stride_roll := -.021-.017*cos(2.*stride)
	var stride_lift := -.036+rebound*(.029+run*.022)
	var bounce := walking*lerpf(stride_roll,stride_lift,jog)
	var landing: float = game.runner.compression
	var inertia: Vector3 = get_parent().basis.inverse() * game.runner.load
	var bout: RefCounted = game.boxing
	var fighting: float = bout.ready*(1.-airborne)*(1.-kick)
	var style:=lerpf(.33 if lead_id==2 else .46,.38 if lead_id==2 else .29,jog)
	var take:=Capture.player(stride,clock,walking,jog,style if lead_id>0 else .0)
	if planting.active:transfer.apply(take)
	var capture_weight:=(1.-kick)*(1.-airborne)*(1.-fighting)
	var travel:=take[Capture.TRAVEL]
	var hip_height := HIP + bounce - 0.072 * kick - landing - .039*fighting*still
	var shift := (0.024 + 0.015 * stance) * still - 0.022 * sway - 0.059 * kick
	shift=lerpf(shift,-.026*sin(stride-.11),stroll)
	shift=lerpf(shift,travel.x*.84,stroll*.66)
	hip_height+=travel.y*capture_weight*(.42-.25*jog)
	var track := .082-.042*walking-.014*move+.077*kick+.084*airborne
	if lead_id:track-=still*(.061 if lead_id==2 else .036)
	hip_height = _support(hip_height,shift,walking,track,airborne)
	pelvis.position = Vector3(shift, hip_height, 0.0)
	pelvis.rotation=Vector3(0.,lerpf(-.067*sway,-.094*cos(stride-.12),stroll),-.038*weight_shift)
	pelvis.rotation=pelvis.rotation.lerp(take[Capture.HIPS],.63*capture_weight)
	body.position = Vector3(shift, hip_height + breath * 0.005, 0.025 * kick)
	body.rotation = Vector3(-0.035 * still - 0.126 * move - 0.132 * run - 0.33 * kick,
		(0.21 + stance * 0.051) * still + sway * 0.25 - 0.57 * kick,
		(0.068 + stance * 0.028) * still + 0.054 * sway + 0.11 * kick)
	body.rotation.y=lerpf(body.rotation.y,.112*cos(stride-.25),stroll)
	body.rotation.z=lerpf(body.rotation.z,.042*sin(stride-.21),stroll)
	body.rotation.x+=.014*sin(2.*stride-.76)*walking*(1.-airborne)
	# Hold a glance, then turn the head a fraction before the shoulders.
	var glance := smoothstep(0.52, 0.91, sin(clock * 0.94))
	head.rotation = Vector3(0.052 + 0.019 * breath + 0.151 * run + 0.184 * kick,
		(-0.257 + glance * 0.46) * still - sway * 0.195 - 0.75 * kick,
		(-0.121 + 0.081 * glance) * still + 0.176 * kick)
	head.rotation.y=lerpf(head.rotation.y,-.076*cos(stride-.36)+glance*.13,stroll)
	head.rotation.z=lerpf(head.rotation.z,-.031*weight_shift,stroll)
	head.rotation.x-=.012*sin(2.*stride-1.02)*walking*(1.-airborne)
	# Retain the recorded phase between chest, shoulders and arms.
	# Focus, steering, and upper-body interactions have final say.
	var thorax:=take[Capture.CHEST]
	var counter:=take[Capture.HEAD]-thorax
	body.rotation+=thorax*capture_weight*Vector3(.83,.92,.73)
	body.rotation.y-=capture_weight*(.067*stroll*cos(stride-.25)+.13*sway*(1.-stroll))
	head.rotation+=counter*capture_weight*Vector3(.65,.72,.67)
	head.rotation.y+=capture_weight*(.041*stroll*cos(stride-.36)+.097*sway*(1.-stroll))
	body.rotation = body.rotation.lerp(Vector3(-0.25, -0.31, 0.17), airborne)
	head.rotation = head.rotation.lerp(Vector3(0.36, 0.29, -0.11), airborne)
	body.rotation.x += inertia.z * 0.006 - landing * 1.55
	body.rotation.z -= inertia.x * 0.0065
	head.rotation.x -= inertia.z * 0.004
	head.rotation.z += inertia.x * 0.0035
	var steer:=turn*move
	# Preserve the immediate look into the turn. Once the captured
	# weight transfer takes over, let the shoulders catch up to it.
	var bank_load:=absf(transfer.corner) if planting.active else 0.
	body.rotation.y-=steer*(1.-.48*bank_load)
	body.rotation.z+=steer*(.46-.345*bank_load)
	head.rotation.y+=steer*(.85-.54*bank_load)
	if listening>.0:
		var engagement:=listening*(1.-kick)*(1.-airborne)*(1.-fighting)
		var breathe:=sin(clock*3.71+.217)
		body.rotation.y=lerpf(body.rotation.y,focus_turn.x*.247,.548*engagement)
		head.rotation.y=lerpf(head.rotation.y,.859*focus_turn.x-body.rotation.y,engagement)
		head.rotation.x=lerpf(head.rotation.x,.025+.837*focus_turn.y+.021*breathe-body.rotation.x,engagement)
		head.rotation.z=lerpf(head.rotation.z,-.76*body.rotation.z-.061*focus_turn.x,engagement)
	var guard:float=1. if bout.block else 0.
	clench(maxf(smoothstep(.04,.8,fighting),.46*run+.12*move))
	var shift_side:float=-1. if bout.left else 1.
	var recoil:float=smoothstep(.0,.41,bout.hurt)
	var weary:float=smoothstep(.0,1.,bout.tired)
	if fighting>.0 or recoil>0. or weary>0.:
		var twist:float=lerpf(-.126,shift_side*.58,bout.glove)-.28*shift_side*bout.windup
		body.rotation=body.rotation.lerp(Vector3(-.116-.157*guard-.132*bout.glove,twist,.046*shift_side*bout.glove),fighting)
		body.rotation.x+=recoil*.37-weary*.67
		head.rotation=head.rotation.lerp(Vector3(.12-.19*guard,-twist*.93,0.),fighting)
		head.rotation.z+=recoil*.19
		body.position.z-=bout.glove*.05*fighting
		if bout.power:
			body.rotation.y-=shift_side*(bout.windup*.44-bout.glove*.28)
			body.rotation.x-=bout.glove*.122
		if bout.duck>0.:
			body.rotation.z+=.48*bout.sway
			body.rotation.x-=.285*absf(bout.sway)
			head.rotation.z-=.24*bout.sway
	_waist()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var phase := stride + i * PI
		var swing := cos(phase + 0.19)
		var rest_arm := Vector3(-0.275, -0.134, -0.286) if i == 0 else Vector3(-0.064, 0.107, 0.206)
		if lead_id!=0:
			rest_arm=Vector3(-.108,-.12,-.142) if i==0 else Vector3(-.21,.029,.212)
		var rest_elbow := Vector3(0.57, -0.16, 0.271) if i == 0 else Vector3(0.246, 0.173, -0.197)
		if lead_id!=0:
			rest_elbow=Vector3(.428,-.061,.111) if i==0 else Vector3(.324,.159,-.145)
		var arm_turn := -0.22 - swing * (0.55 + run * 0.25) - 0.12 * run
		var flex := 0.82 + run * 0.60 - 0.22 * cos(phase - 0.52)
		arms[i].rotation = rest_arm.lerp(Vector3(arm_turn, side * 0.155, side * (0.235 + 0.056 * swing)), move)
		arms[i].rotation += Vector3(0.017 * breath + kick * side * 0.48, 0.0, side * 0.43 * kick)
		# Clear the forward thigh as the torso and pelvis turn in opposite
		# directions. Let the tucked fingertips swing closer on the return.
		var room := (.023+.069*(1.-move)+.065*move*(1.-run)) if i==0 else (.018+.007*still)
		if lead_id!=0:
			var slim:=lead_id==2
			if i==0:
				room+=(.06 if slim else .032)*still+(.089 if slim else .054)*move*kick+.224*run*kick*(1.-kick)
			else:
				room+=(.083 if slim else .049)*move+(.037 if slim else .007)*still
		var bank := maxf(0.,-side*turn)*move
		arms[i].rotation.z += side*(room+.496*bank)
		if i==0:
			arms[i].rotation.y += .31*move*kick
			arms[i].rotation.x += .32*run*kick
			arms[i].rotation.z -= .06*run*kick
		# The forearm crosses inward in front of the chest. As the hand
		# passes the hip, open the elbow to clear the gathered jacket.
		var clearance := lerpf(0.28,0.36,run)*smoothstep(-0.67,0.12,swing)
		elbows[i].rotation = rest_elbow.lerp(Vector3(flex, side * (0.24-clearance), side * (-0.22+clearance*0.46)), move)
		var stroll_swing:=cos(phase-.14)
		var arc:=.31 if lead_id==2 else .344
		# Narrower shoulders need a little more abduction as the hand
		# passes the hip. Preserve clearance on the inside of a turn.
		# Tuck the upper arm back toward the ribs away from the hip.
		var spread_arm:=.233+(.198-shoulder_span())*1.91+.04*stroll_swing+.31*bank
		if lead_id!=0:spread_arm-=.047*stroll_swing*stroll_swing
		arms[i].rotation=arms[i].rotation.lerp(Vector3(-.181-arc*stroll_swing,side*.13,side*spread_arm),stroll)
		elbows[i].rotation=elbows[i].rotation.lerp(Vector3(.364-.122*cos(phase-.48),side*.091,-side*.12),stroll)
		var swing_pose:=take[Capture.ARM+i*Capture.SIDE]
		var socket:=take[Capture.SHOULDER+i*Capture.SIDE]
		var swing_capture:=swing_pose.x-thorax.x
		var load:=capture_weight*(1.-.4*absf(turn))
		var captured_swing:=-.18-.188*jog+(1.57+.93*jog)*swing_capture
		arms[i].rotation.x=lerpf(arms[i].rotation.x,captured_swing,walking*load*(.62-.31*run))
		arms[i].rotation.x+=swing_capture*load*(1.-walking)*.51
		# Transfer the shoulder roll independently of the forearm.
		# Let it settle towards the ribs on the backward half stride.
		var sprint_roll:=clampf(swing_pose.z*.26,-.027,.027)
		var shoulder_roll:=lerpf(sprint_roll,clampf(swing_pose.z*.41,-.043,.043),stroll)
		var release:=smoothstep(-.34,.08,arms[i].rotation.x)*stroll
		arms[i].rotation.z+=(shoulder_roll-side*release*.042)*load
		elbows[i].rotation.y+=load*stroll*clampf((swing_pose.y-thorax.y)*.36,-.059,.059)
		# Bend the elbow as soon as the stride becomes a run. The
		# maximum speed setting adds arm drive for the final sprint.
		var drive:=jog*(1.-run)*load
		elbows[i].rotation.x+=drive*(.527-.126*cos(phase-.46))
		elbows[i].rotation.z-=drive*side*.096*smoothstep(-.45,.14,arms[i].rotation.x)
		elbows[i].rotation.x+=swing_pose.y*load*(.47+.21*jog)
		var reach_up := Vector3(2.63, -0.1, -0.43) if i == 0 else Vector3(-1.22, -0.09, 0.94)
		arms[i].rotation = arms[i].rotation.lerp(reach_up, airborne)
		elbows[i].rotation = elbows[i].rotation.lerp(Vector3(0.43, 0, -0.14 * side), airborne)
		arms[i].position.y = SHOULDER+0.0075*move*swing+0.0025*breath
		if lead_id!=0:arms[i].position.y-=.008*(1.-maxf(run,airborne))
		arms[i].position.z = -0.016*move*swing+0.003*side*breath
		arms[i].position.y+=.0039*stroll*stroll_swing
		arms[i].position.z+=.014*stroll*stroll_swing
		arms[i].position.y+=socket.y*load*(.44+.22*stroll)
		arms[i].position.z+=socket.z*load*.39
		var follow := sin(phase-.23)*move+.39*stroll*sin(phase-.53)
		wrists[i].rotation = Vector3(0.061*breath+follow*0.19+kick*0.23,side*(0.16+0.17*follow),-side*(0.071+0.088*follow))
		if i==1 and greeting<1.667 and lead_id>0 and not game.backlot.carrying:
			var time:=greeting*.6
			var weight:=smoothstep(.0,.23,time)*(1.-smoothstep(.72,1.,time))
			weight*=capture_weight*(1.-smoothstep(.23,.58,speed))
			var clip:=Capture.passing if passing_by else Capture.greet
			var upper:=Capture.direction(clip,time,0)
			var fore:=Capture.direction(clip,time,1)
			var arm_basis:=Basis(Quaternion(Vector3.DOWN,upper))
			var fore_basis:=Basis(Quaternion(upper,fore))*arm_basis
			_gesture(arms[i],arm_basis,weight)
			_gesture(elbows[i],arm_basis.transposed()*fore_basis,weight)
			var palm:=(fore_basis.transposed()*Vector3(.24,.91,-.34)).normalized()
			var lifted:=Basis(Quaternion(Vector3.DOWN,palm))*Basis(Vector3.UP,.56)
			_gesture(wrists[i],lifted,weight*smoothstep(-.29,.32,fore.y))
		if fighting>0.:
			var active:=side==shift_side
			var reach:float=bout.glove if active else 0.
			var load_up:float=bout.windup if active else 0.
			_guard(i,side,fighting,guard,reach,load_up,bout.glove-reach)
		if i==1 and game.backlot.carrying:
			var wave:=swing*move
			arms[i].rotation=Vector3(-.152-.34*wave,.087,.327+.056*wave)
			elbows[i].rotation=Vector3(.299+.084*wave,.143,-.137)
			wrists[i].rotation=Vector3(-.035,.097,-.039)
			ObjectValues.write(palms[i], "grip",.43)
			game.backlot.in_hand(wrists[i],wave)
		_bend(sleeves[i],elbows[i])
		# Inverse kinematics keep shoes in contact while the hips rock.
		var step := shoe_targets[i]
		# Only influence the lifted shoe. The grounded part of each stride
		# is solved against the road, including steps and sloping ground.
		var contact:=Stride.contact_span(Stride.length_at(planting.speed if planting.active else speed*Stride.SPRINT))
		var flight:=inverse_lerp(contact,2.,fposmod(phase,TAU)/PI)
		var swing_foot:=smoothstep(.0,.25,minf(flight,1.-flight))*walking*capture_weight
		if planting.active and planting.stopping:swing_foot=.0
		step.y+=take[Capture.ANKLE+i*Capture.SIDE].y*.245*swing_foot
		step.z+=side*.163*fighting*still
		step.x+=side*.057*fighting*still
		step += Vector3(-kick * 0.16 * i, kick * 0.19 * i, -kick * 0.58 * i)
		step = step.lerp(Vector3(0.32 * side, 0.33 + 0.18 * i, -0.76 + 0.48 * i), airborne)
		var spread := planting.feet[i].at.x-side*.092 if planting.active else side*track
		var lateral := spread - shift
		var drop := hip_height - step.y
		var roll := atan2(lateral, drop)
		var flat := Vector2(lateral, drop).length()
		var bend := acos(clampf(Vector2(step.x, flat).length() / (2.0 * LEG_LENGTH), 0.0, 0.999))
		var pitch := atan2(step.x, flat)
		legs[i].position = Vector3(side * 0.092 + shift, hip_height, 0.0)
		legs[i].basis = Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, pitch + bend)
		knees[i].rotation.x = -2.0 * bend
		_bend(trousers[i],knees[i])
		_fit_waist(i)
		var yaw:=planting.feet[i].yaw if planting.active else -side*(.26-.18*walking-.028*move)
		var shoe_angle := Basis(Vector3.UP,yaw) * Basis(Vector3.RIGHT, step.z)
		feet[i].basis = (legs[i].basis * knees[i].basis).transposed() * shoe_angle
		_fit_boot(i)
		if not (i==1 and game.backlot.carrying):_clear_thigh(i,side,(1.-fighting)*(1.-airborne))
	_update_shadow()

# Sweep the palm and fingertips against a tapered thigh in its moving
# frame. Ease into the correction before contact and keep the wrist free.
func _clear_thigh(i:int,side:float,amount:float)->void:
	var palm:=arms[i].transform*elbows[i].transform*wrists[i].transform
	var to_leg:=legs[i].transform.affine_inverse()*body.transform*palm
	var opening:=.0
	for offset:float in [.015,.079,.148]:
		var sample_point:=Vector3(.0,-offset,-.012)
		# The fingers can clear the thigh yet catch the hem higher up
		# during a run. Expand the torso ellipse by the palm radius.
		# Use the same shoulder correction for both contact surfaces.
		var hand:=palm*sample_point
		var overlap:=smoothstep(-.12,-.062,hand.y)*(1.-smoothstep(.244,.318,hand.y))
		var front:=maxf(.0,absf(hand.z)-.052)/.16
		if front<1. and overlap>.0:
			var width:=.208*sqrt(1.-front*front)+.051
			var distance_to_axis:=maxf(.215,SHOULDER-hand.y)
			var clear:=maxf(.0,width-hand.x*side)
			opening=maxf(opening,overlap*clear*.515/distance_to_axis)
		var p:=to_leg*sample_point
		var radius:=.175-.027*smoothstep(.0,.31,-p.y)
		var depth:=maxf(.0,absf(p.z-.005)-.042)
		var height:=maxf(.0,p.y-.042)
		var gap:=radius*radius-depth*depth*.76-height*height
		if gap>.0:
			var reach:=sqrt(gap)
			var penetration:=minf(reach,reach-side*p.x)
			opening=maxf(opening,penetration)
	arms[i].rotation.z+=side*amount*minf(.23,opening*2.06)

func _fit_boot(i:int)->void:
	if lead_id!=2:return
	var q:=feet[i].quaternion
	ObjectValues.write(ankle_cuffs[i], "belt_rotation",Vector4(q.x,q.y,q.z,q.w))

func _fit_waist(i:int)->void:
	if not lead_id:return
	# Express the belt in thigh space, with the origin on this hip.
	var belt:=legs[i].transform.affine_inverse()*pelvis.transform
	var q:=belt.basis.get_rotation_quaternion()
	ObjectValues.write(trousers[i], "belt_rotation",Vector4(q.x,q.y,q.z,q.w))
	ObjectValues.write(trousers[i], "waist",belt*Vector3(Denim.OFFSET*(i*2-1),0,0))

func _waist()->void:
	# Keep the ribbed hem at the waistband as the shoulders twist.
	var waist := body.transform.affine_inverse()*pelvis.transform
	var rotation_at_waist := waist.basis.get_rotation_quaternion()
	ObjectValues.write(jacket, "rotation_at_joint",Vector4(rotation_at_waist.x,rotation_at_waist.y,rotation_at_waist.z,rotation_at_waist.w))
	ObjectValues.write(jacket, "waist",waist.origin)
	if jersey:
		ObjectValues.write(jersey, "waist",waist.origin)
		ObjectValues.write(jersey, "rotation_at_joint",Vector4(rotation_at_waist.x,rotation_at_waist.y,rotation_at_waist.z,rotation_at_waist.w))

func drape(dt:float)->void:
	if not jersey:return
	var anchor:=body.global_transform.translated_local(Vector3(.0,.32,.0))
	if not fabric.previous.is_finite() or fabric.previous.distance_squared_to(anchor.origin)>1.44:
		cotton.reset()
	var movement:=fabric.step(anchor,dt,float(game.city.wet))
	if lead_id==2:
		# Express the shoulder rest frame in animated portrait space.
		# The free ends follow the chest when the head turns or nods.
		var undo:=Transform3D(head.basis.transposed(),Vector3.ZERO)
		var sleeve:=arms[1].basis*Vector3.DOWN
		var raise:=smoothstep(-.13,.59,sleeve.y)*smoothstep(.05,.57,-sleeve.z)
		face.finish.set_shader_parameter("sleeve_lift",raise)
		face.finish.set_shader_parameter("shoulder_frame",face.transform.affine_inverse()*undo*face.transform)
	var lift:=Vector2.ZERO
	var pull:=Vector2.ZERO
	var arms_in_body:=body.basis.transposed()
	for i in 2:
		var direction:=arms_in_body*(arms[i].basis*Vector3.DOWN)
		pull[i]=clampf(direction.z*.46+(.98+direction.y)*.49,-.37,1.)
		var thigh:=pelvis.basis.transposed()*(legs[i].basis*Vector3.DOWN)
		lift[i]=smoothstep(.395,.985,-thigh.z)
	cotton.solve(dt,movement,lift,pull,game.city.wet,lead_id==2)
	if lead_id==2:
		var rib:Vector3=body.global_transform*Vector3(0,.326,-.128)
		cotton.settle_chest(dt,rib.y,speed,game.city.wet)
	cotton.publish(jersey)
	ObjectValues.write(jersey, "knee_lift",lift)
	ObjectValues.write(jersey, "shoulder_pull",pull)
	ObjectValues.write(jersey, "hem_drag",movement)
	# Follow each moving upper arm in its own frame. A short sleeve
	# follows a smaller arc and carries less loose cloth around the cuff.
	var reach:=.124 if lead_id==2 else .184
	for i in 2:
		# Watch and bracelets use the same forearm roll as the body.
		var roll:=Quaternion(Vector3.UP,wrists[i].rotation.y*.44)
		ObjectValues.write(sleeves[i],"belt_rotation",Vector4(roll.x,roll.y,roll.z,roll.w))
		var cuff:Transform3D=arms[i].global_transform.translated_local(Vector3.DOWN*reach)
		var offset:Vector4=sleeve_motion[i].step(cuff,dt,float(game.city.wet))
		ObjectValues.write(sleeves[i], "hem_drag",offset*(.74 if lead_id==2 else 1.))

# The complete street rig rides the wheel, including purchased clothing.
func ride_pose(dt:float,glance:float,pitch:float,sway:float,kick:float)->void:
	speed=.0
	turn=.0
	clench(.19)
	clock+=dt
	perform(dt,kick)
	pelvis.position=Vector3.UP*HIP
	pelvis.rotation=Vector3.ZERO
	body.position=pelvis.position+Vector3.UP*(.005*sin(clock*2.4)+.034*kick)
	body.rotation=Vector3(-.115-.17*kick,.17*glance,sway*.32-.062*kick)
	_waist()
	head.rotation=Vector3(.126+pitch*.57+.015*sin(clock*1.56),.58*glance,-.31*sway)
	for i in 2:
		var side:=float(i*2-1)
		legs[i].position=pelvis.position+Vector3.RIGHT*.092*side
		legs[i].basis=Basis(Vector3.UP,-.137*side)*Basis(Vector3.RIGHT,1.593)
		knees[i].rotation.x=-1.483
		_bend(trousers[i],knees[i])
		_fit_waist(i)
		feet[i].rotation=Vector3(-.072,-.093*side,.0)
		_fit_boot(i)
		arms[i].position=Vector3(shoulder_span()*side,SHOULDER,.0)
		arms[i].rotation=Vector3(.266+.12*kick,-.07*side,.209*side)
		elbows[i].rotation=Vector3(1.286,.39*side,-.109*side)
		wrists[i].rotation=Vector3(-.371,.14*side,-.414*side)
		_bend(sleeves[i],elbows[i])

# Aim each closed hand in its own plane. The elbow stays below the
# shoulder and rolls a little outward as the near hand comes forward.
func balance_tray(pose:Transform3D,weight:float)->void:
	var local:=body.global_transform.affine_inverse()*pose
	clench(.34*weight)
	for i in 2:
		var side:=float(2*i-1)
		var hold:=local*Vector3(side*.214,-.025,.043)
		_guard(i,side,weight,.0,.0,.0,.0,hold)
		wrists[i].rotation.y+=side*weight*1.1
		_bend(sleeves[i],elbows[i])

func carry(pose:Transform3D,weight:float,recoil:float)->void:
	var part:=transform.affine_inverse()*pose
	body.rotation=body.rotation.lerp(Vector3(-.117+.085*recoil,-.135,.032),weight)
	head.rotation=head.rotation.lerp(Vector3(.127,.117,-.064),weight)
	clench(weight)
	for i in 2:
		var side:=float(i*2-1)
		var grip:=part*Vector3(side*.079,-.088,.017 if i else -.105)
		_guard(i,side,weight,.0,.0,.0,.0,body.transform.affine_inverse()*grip)
		_bend(sleeves[i],elbows[i])

func _guard(i:int, side:float, weight:float, guard:float, reach:float, wind:float, tuck:float,grip:=Vector3.INF) -> void:
	var sway := .012*sin(clock*7.+.7*side)
	var high := Vector3(side*(.137-.04*guard+.076*wind),
		.572+.117*guard+sway-.096*wind,-.302+.059*guard+.103*wind)
	high = high.lerp(Vector3(.067*side,.633,-.222),tuck)
	var goal := high.lerp(body.basis.transposed()*Vector3(.015*side,.566,-.783),reach)
	if game.boxing.power:
		goal.x+=side*(wind*.18+reach*.045)
		goal.y+=.074*reach
	if grip.is_finite():goal=grip
	var shift := goal-arms[i].position
	var along := shift.normalized()
	var forearm := .303
	var span := clampf(shift.length(),.116,UPPER_ARM+forearm-.002)
	var d := .5*(span+(UPPER_ARM*UPPER_ARM-forearm*forearm)/span)
	var h := sqrt(maxf(.0,UPPER_ARM*UPPER_ARM-d*d))
	var pole := Vector3(side*(.18+.42*reach+.34*wind),-1.,.025)
	var joint := along*d+pole.slide(along).normalized()*h
	var arm := joint.normalized()
	var fore := (along*span-joint).normalized()
	var x := arm.cross(fore).normalized()
	var rotation := Basis(x,-arm,x.cross(-arm)).get_rotation_quaternion()
	arms[i].quaternion = arms[i].quaternion.slerp(rotation,weight)
	elbows[i].rotation = elbows[i].rotation.lerp(Vector3(arm.angle_to(fore),0.,0.),weight)
	wrists[i].rotation = wrists[i].rotation.lerp(Vector3(-.034,side*(-.41+1.21*reach),-side*.075),weight)

func _update_shadow() -> void:
	var actor := get_parent()
	if not actor.has_meta("actor_shadow"):
		return
	var shadow: MeshInstance3D = actor.get_meta("actor_shadow")
	var points := PackedVector3Array([body.position, body.transform * Vector3.UP * SHOULDER,
		body.transform * head.transform * Vector3(0.0, 0.139, 0.0)])
	for i in 2:
		var shin := legs[i].transform * knees[i].transform
		var shoe := shin * feet[i].transform
		var arm := body.transform * arms[i].transform
		var sleeve := arm * elbows[i].transform
		points.append(legs[i].position)
		points.append(shin.origin)
		points.append(shoe.origin)
		points.append(shoe * Vector3(0, -0.046, -0.15))
		points.append(arm.origin)
		points.append(sleeve.origin)
		points.append(sleeve * Vector3.DOWN * 0.315)
	shadow.material_override.set_shader_parameter("joints", points)
	shadow.material_override.set_shader_parameter("lift", game.jump_height)
