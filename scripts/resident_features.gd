extends RefCounted

# Geometry stays shared. Generate a reproducible set of measurements once
# per adult so returning a walker to the crowd pool never rerolls a face.
const HAIR := [
	"3d2723","271e18","1c1718","805038","482e25","1d1714","523930","2d2220",
	"42261e","612e1e","a97e4c","44342c","281c18","30272a","242022","87412c"
]
const EYES := ["684633","604329","75604c","514130","78543b","60463a","69634a","556a66","76613e","5b361f"]
const TINT := [
	Color(1.,1.,1.), Color(.92,.875,.86), Color(.85,.794,.745),
	Color(.95,.94,.924), Color(1.034,1.041,1.049), Color(1.01,.936,.886),
	Color(.969,.925,.94), Color(.914,.914,.883)
]

# Adult morph weights already in the shared meshes from cast.cjs.
const BASE := {
	"porter":.04,"driver":.13,"clerk":.07,"bartender":.74,"sailor":.36,
	"mayor":.64,"dancer":.04,"baker":.11,"singer":.12,"reporter":.33,"coach":.29
}

static func fit(mat: ShaderMaterial, id: int, label: String, atlas: String, base: Color, eyes: Color, beard: float, specks: float) -> Color:
	var dice := RandomNumberGenerator.new()
	dice.seed = 9601297 + id * 14407
	var dark := atlas.contains("african")
	var mature := atlas.contains("middleage")
	var shape := Vector4(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.),
		dice.randf_range(-1.,1.),dice.randf_range(-1.,1.))
	mat.set_shader_parameter("structure",shape)
	var age := dice.randf_range(.67,.98) if mature else dice.randf_range(.04,.57)
	# Spread generations across successive outfit and head cycles. Keep
	# the introductory cast and the common palette RNG sequence intact.
	var cohort:=float(posmod(id*9907+1195,22453))/22453.
	if id>=8 and cohort<.174:
		age=maxf(age,.96-1.79*cohort)
	var years:=smoothstep(.45,.94,age)
	mat.set_shader_parameter("age",age)
	mat.set_shader_parameter("years_fit",maxf(.0,age-float(BASE[label]))*years)
	mat.set_shader_parameter("freckles",specks*dice.randf_range(.35,1.54))
	mat.set_shader_parameter("stubble",beard*dice.randf_range(.35,1.27))
	var grey := smoothstep(.43,.92,age)*dice.randf_range(.12,.62)
	if id>=8:
		grey=lerpf(grey,.61+.24*shape.w,years)
	mat.set_shader_parameter("silver",grey)
	var hair := Color(HAIR[dice.randi_range(0,HAIR.size()-1)])
	# Tints affect shafts as well as roots. Most dyes keep a darker base.
	if dark and hair.r>.38:hair = hair.darkened(.37)
	mat.set_shader_parameter("dye",hair)
	var iris := Color(EYES[dice.randi_range(0,EYES.size()-1)])
	mat.set_shader_parameter("iris_tone",eyes.lerp(iris,dice.randf_range(.19,.69)))
	var tint: Color = TINT[dice.randi_range(0,TINT.size()-1)]
	if dark:
		tint=tint.lerp(Color(1.105,1.086,1.062),dice.randf_range(.27,.96))
	# Convert only the multiplicative gain. Source textures are decoded
	# by the renderer and the body material expects its own sRGB swatch.
	var gain := tint if RenderingServer.get_current_rendering_method()=="gl_compatibility" else tint.srgb_to_linear()
	mat.set_shader_parameter("skin_gain",Vector3(gain.r,gain.g,gain.b))
	# Keep these after the common palette draws so a saved resident keeps
	# their eye and hair colour when the measurement set expands.
	var features:=Vector4(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.),
		dice.randf_range(-1.,1.),dice.randf_range(-1.,1.))
	mat.set_shader_parameter("features",features)
	var feminine:=atlas.ends_with("_female")
	mat.set_shader_parameter("soft_brow",.56 if feminine else .24+.24*age)
	# The two head families share a UV layout but have different mouth
	# heights. Keep speech, relief, skin tone and the body in agreement.
	var swatch:=base*tint
	mat.set_shader_parameter("resident_tone",swatch)
	mat.set_shader_parameter("mouth_height",.0502 if feminine else .0385)
	mat.set_shader_parameter("nuance",Vector4(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.),
		dice.randf_range(-1.,1.),dice.randf_range(-1.,1.)))
	mat.set_shader_parameter("brow_density",dice.randf_range(.51,.84) if feminine else dice.randf_range(.57,.96))
	# Vary the cuts without allocating another head or material. Keep the
	# draw order after the outfit palette to preserve saved identities.
	var natural:=dice.randf()
	mat.set_shader_parameter("recession",dice.randf_range(.0,.89)*smoothstep(.23,.66,age))
	mat.set_shader_parameter("cut_lift",dice.randf_range(-1.,1.))
	if not feminine:
		var style:=0
		# Space similar trims apart in small groups of pedestrians.
		var choice:=fposmod(.833+.618033989*id+.107*(dice.randf()-.5),1.)
		if choice>.933:style=4
		elif choice>.89:style=3
		elif choice>.802:style=2
		elif choice>.656:style=1
		var lengths:=[.0004,.0051,.0063,.0036,.0092]
		mat.set_shader_parameter("beard_shape",style)
		mat.set_shader_parameter("beard_length",float(lengths[style])*(.78+.416*natural))
		if style>0:mat.set_shader_parameter("stubble",.42+.22*natural)
	return swatch
