extends MeshInstance3D

const ObjectValues := preload("res://scripts/object_values.gd")

# Shared meshes carry fitted expression deltas, occlusion and a separate
# close-range layer for the fine locks and beard. All facial surfaces
# share a single material so blinks, cheek motion and rain stay in sync.
const ART := "res://assets/portraits/"
const CAST := ["porter","singer","driver","baker","clerk","bartender",
	"driver","mayor","sailor","dancer","porter","clerk",
	"clerk","reporter","bartender","singer","driver","sailor",
	"porter","coach","clerk","dancer","bartender","driver"]
const IRIS := {
	"lead":"778575", "singer":"794627", "driver":"5b3521",
	"porter":"6e4429", "clerk":"573526", "dancer":"583525",
	"coach":"585948", "reporter":"68828a", "bartender":"76674a",
	"baker":"8799a3", "mayor":"726a56", "sailor":"683d25"
}
# Corrections measured at the open lid margins in head-local millimetres.
# The same socket needs a different centre with Heartbreaker's lid fit.
# Keep the facial landmarks used for the brow and the tear trough fixed.
const EYE_FIT := {
	"lead":Vector2(.93,-.57), "porter":Vector2(1.01,-.62),
	"driver":Vector2(.85,-1.), "clerk":Vector2(.82,.28),
	"baker":Vector2(.11,.51), "reporter":Vector2(.12,.41),
	"mayor":Vector2(.34,.07), "sailor":Vector2(.92,-1.01),
	"bartender":Vector2(.67,-1.54), "dancer":Vector2(.32,.67),
	"coach":Vector2(.33,.52), "singer":Vector2(.11,2.12)
}
const SKIN := {
	"young_caucasian_male":"d79f84", "middleage_caucasian_male":"d1977e",
	"young_asian_male":"c58c69", "young_african_male":"855440",
	"young_caucasian_female":"e5b098", "middleage_caucasian_female":"d59f88",
	"young_asian_female":"dfac8f", "young_african_female":"955c48"
}
const Features := preload("res://scripts/resident_features.gd")
var complexion := Color.WHITE
const Attention := preload("res://scripts/citizen_attention.gd")
var listener: Attention
var source: ShaderMaterial
var outfit: MeshInstance3D
var fabric:=preload("res://scripts/fabric_motion.gd").new()
const Cotton:=preload("res://scripts/shirt_dynamics.gd")
var cotton:Cotton
var near_cloth:=false
var finish := ShaderMaterial.new()
var expression := Vector3.ZERO
var pose_alarm := 0.
var glance := Vector2.ZERO
var focus := 0.0
var partner_eye:=Vector3.INF
static var breeze := Vector3(.45,0,-.15)
var flowing := false
var in_cabin := false
var last_tip := Vector3.INF
var bend := Vector3.ZERO
var tips := Vector3.ZERO
var tip_rate := Vector3.ZERO
var last_axis := Vector3.ZERO
var split := Vector3.ZERO
var split_rate := Vector3.ZERO
var rate := Vector3.ZERO

func attach(anchor: Node3D, clothing: ShaderMaterial, variant: int, kind: int) -> void:
	var lead := variant < 0
	var label: String = "lead" if lead else CAST[posmod(variant, CAST.size())]
	if kind == 7:
		label = "bartender"
	name = "Portrait"
	source = clothing
	mesh = load(ART+label+".res")
	var atlas: String = mesh.get_meta("skin")
	var hair: String = mesh.get_meta("hair")
	finish.shader = preload("res://scripts/portrait.gdshader")
	finish.set_shader_parameter("cast_relief",preload("res://assets/detail/relief.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		finish.set_shader_parameter("strand_map",load("res://assets/detail/cuticle.res"))
		finish.set_shader_parameter("dental_layer",load("res://assets/detail/incisor.res"))
		finish.set_shader_parameter("lip_map",load("res://assets/detail/vermilion.res"))
		finish.set_shader_parameter("iris_structure",load("res://assets/detail/stroma.res"))
	var face_map := "mature" if label == "sailor" else atlas
	var relief := "mature" if atlas.contains("african") else "sunwarm"
	finish.set_shader_parameter("skin_map", load(ART+face_map+".res"))
	finish.set_shader_parameter("skin_normal", load(ART+relief+"_NRM.res"))
	finish.set_shader_parameter("skin_specular", load(ART+relief+"_SPEC.res"))
	finish.set_shader_parameter("complexion_detail", load(ART+relief+".res"))
	finish.set_shader_parameter("skin_depth", 1.0 if atlas.contains("african") else 0.0)
	finish.set_shader_parameter("relief_gain", 0.82 if lead or face_map!=atlas else (0.73 if atlas.contains("middleage") else 0.52))
	finish.set_shader_parameter("crop",hair=="short01")
	finish.set_shader_parameter("fade_cut",hair=="short04")
	finish.set_shader_parameter("bangs",hair in ["short02","short03"])
	finish.set_shader_parameter("pixie",hair=="short03")
	if lead:finish.set_shader_parameter("dye",Color("261811"))
	finish.set_shader_parameter("fibers",preload("res://assets/portraits/fibers.res"))
	finish.set_shader_parameter("irises", preload("res://assets/portraits/irises.res"))
	preload("res://scripts/surface_library.gd").skin(finish)
	finish.set_shader_parameter("epidermis", preload("res://assets/portraits/epidermis.res"))
	finish.set_shader_parameter("whiskers",preload("res://assets/portraits/beard.res"))
	finish.set_shader_parameter("enamel", preload("res://assets/portraits/enamel.res"))
	var specks := 0.47 if label in ["singer","porter","mayor"] else 0.18
	finish.set_shader_parameter("curly",hair=="afro01")
	var curls:=label in ["driver","dancer"] or (label=="sailor" and variant%2==0)
	finish.set_shader_parameter("coiled",curls)
	if curls:finish.set_shader_parameter("ringlets",preload("res://assets/portraits/ringlets.res"))
	flowing=hair in ["long01","ponytail01"]
	finish.set_shader_parameter("long_style",flowing)
	finish.set_shader_parameter("tied",hair=="ponytail01")
	finish.set_shader_parameter("iris_center",0.0297 if atlas.ends_with("_female") else 0.0312)
	finish.set_shader_parameter("socket_offset",EYE_FIT[label]*.001)
	finish.set_shader_parameter("smile",.76 if lead else .05+.34*fposmod(variant*.313,1.))
	finish.set_shader_parameter("phase", fposmod(0.57+variant*0.618034, 1.0))
	finish.set_shader_parameter("cap", kind in [0,4,6])
	complexion=Color(SKIN[atlas])
	if lead:
		finish.set_shader_parameter("age",.36)
		finish.set_shader_parameter("stubble",.326)
		finish.set_shader_parameter("freckles",specks)
		finish.set_shader_parameter("iris_tone",Color(IRIS[label]))
	else:
		var beard := .74 if label=="bartender" else (.41 if label in ["sailor","porter","driver"] else 0.)
		complexion=Features.fit(finish,variant,label,atlas,complexion,Color(IRIS[label]),beard,specks)
		if kind==6 and hair=="short01":
			# The short cut raises the scalp as well as the strands. Keep
			# both under the hard hat, even on the fullest forelocks.
			finish.set_shader_parameter("cut_lift",minf(.18,finish.get_shader_parameter("cut_lift")))
	if clothing!=null:clothing.set_shader_parameter("complexion",complexion)
	material_override = finish
	# Preserve the eyelids and lip loops at normal conversation distance.
	lod_bias = 2.4 if RenderingServer.get_current_rendering_method()=="forward_plus" else 1.45
	attach_groom(self)
	if not lead and RenderingServer.get_current_rendering_method()=="forward_plus":
		# The shadow pass can use the distant facial topology, with the
		# same head transform and expression shader as the visible face.
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade:=MeshInstance3D.new()
		shade.name="PortraitShadow"
		shade.mesh=mesh
		shade.material_override=finish
		shade.lod_bias=.065
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(shade)
	if not lead and kind!=7:preload("res://scripts/optician.gd").dress_face(self,label,variant)
	anchor.add_child(self)
	set_process(source != null or flowing)

# Keep the same mesh node and material so accessories, photo mode,
# speech, wind and the cabin camera retain their live references.
func cast_lead(woman:bool)->void:
	var label:="singer" if woman else "finger"
	# One live player. Keep the close-up curves for the portrait camera
	# without changing the LOD threshold for any of the street crowds.
	lod_bias=7.
	mesh=load(ART+label+".res")
	get_node("Groom").mesh=load(ART+label+"_groom.res")
	var atlas:String=mesh.get_meta("skin")
	# Calibrated to the two player portraits in daylight. Reuse this
	# swatch in the hand, arm, seated and booking-camera materials.
	complexion=Color("c88a6a") if woman else Color("c88b6e")
	finish.set_shader_parameter("performer_skin",complexion)
	source.set_shader_parameter("complexion",complexion)
	flowing=woman
	var complexion_map:=atlas if woman else "middleage_caucasian_male"
	finish.set_shader_parameter("skin_map",load(ART+complexion_map+".res"))
	finish.set_shader_parameter("duo",preload("res://assets/portraits/duo.png") if woman else preload("res://assets/portraits/finger_tone.res"))
	# Share the pigment sampler with the street material. The Finger
	# keeps his separate freckle atlas in the duo slot.
	finish.set_shader_parameter("complexion_detail", preload("res://assets/portraits/sunwarm.res") if woman else preload("res://assets/portraits/duo.png"))
	finish.set_shader_parameter("player_skin",preload("res://assets/portraits/players_front.res"))
	finish.set_shader_parameter("follicles",preload("res://assets/detail/follicle.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		finish.set_shader_parameter("head_light",load("res://assets/detail/"+label+"_light.res"))
		finish.set_shader_parameter("frame_light",load("res://assets/detail/singer_frame.res") if woman else null)
		finish.set_shader_parameter("smile_light",load("res://assets/detail/"+label+"_smiling.res"))
		finish.set_shader_parameter("voice_light",load("res://assets/detail/"+label+"_talking.res"))
	finish.set_shader_parameter("lead_id",2 if woman else 1)
	finish.set_shader_parameter("long_style",woman)
	finish.set_shader_parameter("crop",not woman)
	finish.set_shader_parameter("structure",Vector4(-.14,-.22,-.16,-.12) if woman else Vector4(.0,.0,.26,.14))
	finish.set_shader_parameter("dye",Color("21191a") if woman else Color("432d22"))
	finish.set_shader_parameter("silver",.0 if woman else .245)
	finish.set_shader_parameter("iris_tone",Color("543927") if woman else Color("203d5d"))
	finish.set_shader_parameter("iris_center",.03065 if woman else .0317)
	finish.set_shader_parameter("socket_offset",Vector2(-.00049,.00106) if woman else Vector2(.00123,.00023))
	finish.set_shader_parameter("stubble",.0 if woman else .226)
	finish.set_shader_parameter("age",.185 if woman else .60)
	finish.set_shader_parameter("relief_gain",.245 if woman else .422)
	finish.set_shader_parameter("smile",.446 if woman else .154)
	finish.set_shader_parameter("mouth_height",.0468 if woman else .0395)
	finish.set_shader_parameter("beard_shape",0 if woman else 1)
	finish.set_shader_parameter("beard_length",.0 if woman else .00148)
	finish.set_shader_parameter("brow_density",.961 if woman else .96)
	finish.set_shader_parameter("nuance",Vector4(-.19,.21,.18,.05) if woman else Vector4(.1,.26,.31,-.13))
	last_tip=Vector3.INF

static func attach_groom(face: MeshInstance3D) -> void:
	var fine := MeshInstance3D.new()
	fine.name = "Groom"
	fine.mesh = load(face.mesh.resource_path.get_basename()+"_groom.res")
	fine.material_override = face.material_override
	fine.visibility_range_end = 6.2
	fine.visibility_range_end_margin = 0.4
	fine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(fine)

# Follow the air relative to a point behind the neck. Using a point
# displaced from the head pivot also catches turns, nods and footfalls.
# Integrate a damped spring in head space, with a hard limit on excursion.
func comb_motion(pose:Transform3D,dt:float) -> void:
	var sample := pose*Vector3(0.0,-.052,-.128)
	var travel:=Vector3.ZERO
	if last_tip.is_finite() and dt>.00001 and dt<.16 and sample.distance_squared_to(last_tip)<.65:
		travel=(sample-last_tip)/dt
	else:
		bend=Vector3.ZERO
		tips=Vector3.ZERO
		tip_rate=Vector3.ZERO
		rate=Vector3.ZERO
		split=Vector3.ZERO
		split_rate=Vector3.ZERO
		last_axis=pose.basis.x.normalized()
	last_tip=sample
	# The two sections acquire opposite velocities when she turns.
	var axis:=pose.basis.x.normalized()
	var spin:=pose.basis.orthonormalized().transposed()*(last_axis-axis)/maxf(dt,.0001)
	var differential:=(spin*.0054).limit_length(.021)
	last_axis=axis
	var force := pose.basis.orthonormalized().transposed()*(breeze*1.45-travel)
	force*=Vector3(.012,.0045,.0075)
	force.z=minf(.005,force.z)
	force=force.limit_length(.026)
	var count:=maxi(1,ceili(minf(dt,.08)*120.0))
	var h:=minf(dt,.08)/count
	for i in count:
		rate+=((force-bend)*135.0-rate*13.1)*h
		bend=(bend+rate*h).limit_length(.030)
		tip_rate+=((bend-tips)*182.-tip_rate*12.)*h
		tips=(tips+tip_rate*h).limit_length(.036)
		split_rate+=((differential-split)*124.-split_rate*13.4)*h
		split=(split+split_rate*h).limit_length(.024)
	finish.set_shader_parameter("parting_drag",split)
	finish.set_shader_parameter("loose_ends",tips)
	finish.set_shader_parameter("trailing",bend)

func road_gaze(aim:Vector2,dt:float,keep_reaction:=false)->void:
	_look(aim,.0,dt)
	if not keep_reaction and expression != Vector3.ZERO:
		expression = Vector3.ZERO
		finish.set_shader_parameter("reaction",expression)

# The bind mesh has +X forward and -Z across the chest. Follow the
# animated upper body, using the unscaled root for travel and yaw.
func drape(dt:float,nearby:=false)->void:
	if not outfit:return
	var frame:=outfit.global_basis.orthonormalized()
	var anchor:=Transform3D(Basis(-frame.z,frame.y,frame.x),global_position)
	var wet:=float(source.get_shader_parameter("wetness"))
	var reset_motion:=not fabric.previous.is_finite() or fabric.previous.distance_squared_to(anchor.origin)>1.44
	var drag:=fabric.step(anchor,dt,wet)
	if nearby:
		if not cotton: cotton=Cotton.new()
		if reset_motion: cotton.reset()
		cotton.solve(dt,drag,Vector2.ZERO,Vector2.ZERO,wet>.5,mesh.get_meta("skin").ends_with("_female"))
		cotton.publish(outfit)
		near_cloth=true
	else:
		release_cloth()
	ObjectValues.write(outfit, "hem_drag",drag)

func release_cloth()->void:
	if near_cloth:
		cotton.reset()
		cotton.publish(outfit)
		near_cloth=false

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		last_tip=Vector3.INF
		fabric.reset()
		release_cloth()
		return
	var camera := get_viewport().get_camera_3d()
	if not camera or camera.global_position.distance_squared_to(global_position) > 28.0*28.0:
		last_tip=Vector3.INF
		fabric.reset()
		release_cloth()
		return
	if outfit:
		if camera.global_position.distance_squared_to(global_position)<14.*14.:
			drape(delta,camera.global_position.distance_squared_to(global_position)<6.*6.)
		elif fabric.previous.is_finite():
			fabric.reset()
			release_cloth()
			ObjectValues.write(outfit, "hem_drag",Vector4.ZERO)
	var interest:=.0
	if listener:interest=listener.watch(self,delta,expression.x)
	if flowing and not in_cabin:
		comb_motion(global_transform,delta)
	if not source:return
	# A slight, damped shift towards a viewer nearby. Limit peripheral
	# gaze to the visible socket and look ahead if the camera moves behind.
	var target := Vector2.ZERO
	var inward := 0.
	if interest>0. && listener.target().is_finite():
		var aim:=to_local(listener.target())-Vector3(0,.1127,.103)
		var look:=aim.normalized()
		var effort:=interest*smoothstep(.05,.55,look.z)
		target=Vector2(look.x*.007,look.y*.005)*effort
		inward=minf(.00056,.00036/maxf(aim.length(),.25))*effort
	elif not listener && partner_eye.is_finite():
		var offset:=to_local(partner_eye)-Vector3(0,.1127,.103)
		var look:=offset.normalized()
		target=Vector2(look.x*.0072,look.y*.0055)*smoothstep(.18,.82,look.z)
		inward=minf(.00049,.00032/maxf(offset.length(),.25))
	elif not listener && camera.global_position.distance_squared_to(global_position)<10.0:
		var eye := to_local(camera.global_position)-Vector3(0,0.1127,.105)
		var look := eye.normalized()
		var influence := smoothstep(.46,.86,look.z)*(1.0-smoothstep(1.8,3.1,eye.length()))
		target=Vector2(look.x*.0072,look.y*.0055)*influence
		inward = minf(.00052,.00035/maxf(eye.length(),.24))*influence
	_look(target,inward,delta)
	update_expression()

func update_expression() -> void:
	# Follow the same reactions and weather as the animated body.
	var next := Vector3(maxf(pose_alarm,_weight("shock")),_weight("grimace"),_weight("wetness"))
	if next != expression:
		expression = next
		finish.set_shader_parameter("reaction",next)

func _look(target: Vector2, inward: float, delta: float) -> void:
	if absf(inward-focus)>.000005:
		focus = lerpf(focus,inward,1.-exp(-delta*12.))
		finish.set_shader_parameter("convergence",focus)
	if target.distance_squared_to(glance)>1e-10:
		glance=glance.lerp(target,1.0-exp(-delta*12.0))
		finish.set_shader_parameter("attention",glance)

func _weight(parameter: StringName) -> float:
	var value = source.get_shader_parameter(parameter)
	return 0.0 if value == null else value
