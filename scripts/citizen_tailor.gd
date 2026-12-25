extends RefCounted

# The imported animation uses a T pose with +X forward and +Z to the
# wearer's right. Cut and skin one continuous draw in that space, in metres.
const Layer := preload("res://scripts/citizen_layer.gd")
const Parts := preload("res://scripts/character_mesh.gd")
enum { CLOTH, LACE, COLLAR, CUFF, NECK, WELT, SLEEVE, PALM, DIGIT, NAIL, BARE, TURNUP, FACING, CORD, STUD, FOLD, LINING, HOOD, TOP, CALF, SHORTS, HAND_SKIN }
enum Cut { VARSITY, SPORT, FLANNEL, BLAZER, SWEATSHIRT, TEE, SHELL, BEACH, DUTY, FREIGHT }
enum { UPPER = 22, OUTSOLE, PADDED_TOP, EYELET, CARGO, FLAP, COLLAR_TIP,
	SHIELD, WEBBING, POUCH, BUCKLE, RADIO, EPAULET }
enum Joint { BODY, ARM, LEG, FOOT }
const SHOE_TOP:=[.142,.122,.165,.103,.118,.112,.171,.102,.174,.179]

# Re-index each closed section while the seams are known. The coarser
# levels use the very same vertices and skin weights, including the ends
# of the sleeves, the collar and both sides of the ankle.
class Garment extends Parts:
	var street := PackedInt32Array()
	var distant := PackedInt32Array()

	func _connect(start:int, rows:int, columns:int, tint:Color, treatment:Vector2) -> void:
		super._connect(start,rows,columns,tint,treatment)
		var detail := int(treatment.x)
		if detail in [NAIL,EYELET,LACE]:return
		var around := maxi(4,columns/2)
		var shoe:=detail in [UPPER,OUTSOLE]
		join_lod(street,start,columns,rows,around,2 if shoe else 1)
		if detail in [PADDED_TOP,STUD,CORD,RADIO,EPAULET]:return
		var stride := 2 if rows>5 else 1
		if shoe:stride=3
		around = maxi(4,roundi(float(columns)*.33))
		if detail==DIGIT:around=3
		if detail in [FACING,FOLD,LINING,COLLAR_TIP]:around=6
		join_lod(distant,start,columns,rows,around,stride)

	static func join_lod(dest:PackedInt32Array,first:int,n:int,rows:int,steps:int,stride:int) -> void:
		var write := dest.size()
		var levels := (rows-2)/stride+1
		dest.resize(write+levels*steps*6)
		for k in steps:
			var left := roundi(float(k*n)/steps)
			var right := roundi(float((k+1)*n)/steps)%n
			for row in range(0,rows-1,stride):
				var a := first+row*n
				var b := first+mini(row+stride,rows-1)*n
				dest[write] = a+left
				dest[write+1] = b+left
				dest[write+2] = a+right
				dest[write+3] = a+right
				dest[write+4] = b+left
				dest[write+5] = b+right
				write += 6

var cloth := Garment.new()
var bindings := {}
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var rest := PackedVector2Array()
var cuts := PackedVector2Array()
var base := 0
var side := 0.0
var cuff_start:=-1
var mitten:=false
# The offsets were sampled on these exact 24 rings. Apply before
# binding so lapels, pocket edges and buttons follow the new front.
const FORMS:=preload("res://assets/detail/resident_cut.res")
var drape_offset:=PackedVector3Array()
var size := 0.0
var taper := 0.
var style := Cut.SPORT
var fitted := 0.0
var prefix := ""
var underfoot := Basis(Vector3.UP, PI * 0.5)

func _neck_drop()->float:
	match style:
		Cut.TEE:return .05
		Cut.BEACH:return .041
		Cut.SHELL,Cut.SPORT,Cut.FREIGHT:return .018
		Cut.FLANNEL:return .04
		Cut.SWEATSHIRT:return .036
		_:return .029

static func pattern(kind:int, rain:bool) -> Cut:
	if rain:return Cut.SHELL
	return [Cut.VARSITY, Cut.SPORT, Cut.FLANNEL, Cut.BLAZER, Cut.SWEATSHIRT, Cut.TEE,
		Cut.FREIGHT, Cut.BLAZER][kind]

func make(source: Mesh, skin: Skin, build: int, fitted_coat: bool, cut := Cut.SPORT, gloves:=false) -> ArrayMesh:
	mitten=gloves
	style = cut
	var unit := 1.76 / source.get_aabb().size.y
	# Two additional torso shapes. Keep the arm and neck openings on the
	# common skeleton while changing rib depth, waist and hip silhouette.
	size = clampf(float(build),-1.23,1.32)
	taper = 1. if build==1 else (-1. if build==2 else (-.55 if build==-1 else .0))
	fitted = 1.0 if fitted_coat else 0.0
	# Keep the equipment belt and its radio fitted to the duty cut.
	drape_offset=PackedVector3Array()
	if style!=Cut.DUTY:
		drape_offset=FORMS.get_meta("Form%d"%(int(fitted_coat)*5+clampi(build,-2,2)+2))
	for i in skin.get_bind_count():
		bindings[skin.get_bind_name(i)] = i
	_foundation(fitted_coat)
	_body()
	_bind(Joint.BODY)
	for s: float in [-1.0, 1.0]:
		side = s
		prefix = "Left" if side < 0.0 else "Right"
		_sleeve()
		_bind(Joint.ARM)
		if not gloves:
			_hand()
		_trousers()
		_bind(Joint.LEG)
		_shoe()
		_bind(Joint.FOOT)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	for i in cloth.positions.size():
		cloth.positions[i] /= unit
	arrays[Mesh.ARRAY_VERTEX] = cloth.positions
	arrays[Mesh.ARRAY_NORMAL] = cloth.normals
	arrays[Mesh.ARRAY_INDEX] = cloth.triangles
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_TEX_UV] = rest
	arrays[Mesh.ARRAY_TEX_UV2] = cuts
	if not gloves:arrays[Mesh.ARRAY_COLOR]=cloth.colors
	var result := ArrayMesh.new()
	var levels := {.006/unit:cloth.street,.018/unit:cloth.distant}
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
	return result

# Start with the continuous Blender skin. The layers below add the outer
# coat, seams, wrist join, fingers, pockets and footwear to the same draw.
# The tailor runs only on a cache miss, never as part of an animation.
func _foundation(female:bool)->void:
	var mesh:ArrayMesh=preload("res://scripts/performer.gd").RESIDENTS[int(female)]
	var data:=mesh.surface_get_arrays(0)
	cloth.positions=data[Mesh.ARRAY_VERTEX]
	cloth.normals=data[Mesh.ARRAY_NORMAL]
	cloth.triangles=data[Mesh.ARRAY_INDEX]
	cloth.street=mesh.get_meta("street").duplicate()
	cloth.distant=mesh.get_meta("distant").duplicate()
	bones=data[Mesh.ARRAY_BONES]
	weights=data[Mesh.ARRAY_WEIGHTS]
	base=cloth.positions.size()
	cloth.styles.resize(base)
	cloth.radial.resize(base)
	cloth.colors.resize(base)
	cloth.colors.fill(Color.WHITE)
	rest.resize(base)
	cuts.resize(base)
	var reveal:=.38 if style in [Cut.TEE,Cut.BEACH] else .554 if style in [Cut.FLANNEL,Cut.DUTY] else .91
	var crown:float=SHOE_TOP[style]
	var ease:float=[.04,.0,.077,.13,.072,.0,.09,-.105,.078,.11][style]
	for i in base:
		var p:=cloth.positions[i]
		var span:=absf(p.z)
		var detail:=CLOTH
		if p.y<.917:
			var leg:=1.-smoothstep(.62,.79,p.y)
			var axis:=Vector3(lerpf(-.024,.006,smoothstep(.24,.46,p.y)),p.y,signf(p.z)*lerpf(.112,.092,smoothstep(.07,.72,p.y)))
			var breadth:=1.+leg*ease+.067*size
			if style==Cut.BEACH:
				detail=CALF if p.y<.59 else SHORTS
				breadth*=1.-.26*smoothstep(.515,.608,p.y)
				p.x*=1.-.36*smoothstep(.62,.745,p.y)
				p.z*=1.-.19*smoothstep(.62,.745,p.y)
			else:
				# Lose the body inside the turned cuff, then ease the
				# trouser back out to a straight fall from the calf.
				breadth*=lerpf(.52,1.,smoothstep(crown+.013,crown+.076,p.y))
				var ankle:=1.-smoothstep(crown+.027,crown+.177,p.y)
				var straight:=.18 if style==Cut.BLAZER else .096
				if style in [Cut.SPORT,Cut.SWEATSHIRT]:straight=.028
				breadth*=1.+straight*ankle
				var back:=1.-smoothstep(-.051,.047,p.x)
				var bend:=exp(-pow((p.y-.461+.29*p.x+.31*(span-.105))/.057,2.))
				breadth+=bend*back*.053*sin(p.y*106.+3.*signf(p.z)+p.x*26.)
			p=axis+(p-axis)*breadth
			p.z*=1.+size*.05*(1.-leg)
			# Tuck the waist and let the jacket hem ride over it.
			var tuck:=smoothstep(.794,.917,p.y)
			p.x*=1.-.48*tuck
			p.z*=1.-.29*tuck
		elif span>.19 && p.y>1.1:
			detail=BARE
			var along:=clampf((span-.194)/.274,0.,1.)
			var fore:=clampf((span-.468)/.284,0.,1.)
			var axis:=Vector3(-.016-.021*along-.003*fore,1.348-.048*along-.029*fore,p.z)
			var fit:=lerpf(.42,.93+size*.066,smoothstep(reveal-.073,reveal+.005,span))
			fit*=1.-.54*smoothstep(.628,.703,span)
			p=axis+(p-axis)*fit
			p.y=minf(p.y,1.38)
		else:
			# Keep an underlayer between the coat openings.
			detail=TOP
			p.x*=.52
			p.z*=.71
			p.y=minf(p.y,1.366)
		cloth.positions[i]=p
		rest[i]=Vector2(-p.z,p.x)
		cuts[i]=Vector2(p.y,3.+detail)

# Put the axis through the centres of each section. The width of the
# transition around each hinge falls off toward its inside crease.
func _bind(region: Joint) -> void:
	var hip: int = bindings["Hips"]
	var spine: int = bindings["Spine"]
	var mid: int = bindings["Spine1"]
	var chest: int = bindings["Spine2"]
	var root: int = bindings.get(prefix + "Shoulder", 0)
	var arm: int = bindings.get(prefix + "Arm", 0)
	var fore: int = bindings.get(prefix + "ForeArm", 0)
	var palm: int = bindings.get(prefix + "Hand", 0)
	var thigh: int = bindings.get(prefix + "UpLeg", 0)
	var calf: int = bindings.get(prefix + "Leg", 0)
	var foot: int = bindings.get(prefix + "Foot", 0)
	for i in range(base, cloth.positions.size()):
		var p := cloth.positions[i]
		var detail := int(cloth.styles[i].x)
		var span := absf(p.z)
		rest.append(Vector2(-p.z, p.x))
		cuts.append(Vector2(p.y, 3.0 + detail))
		match region:
			Joint.BODY:
				if p.y<.963 and p.x>.0 and detail!=CLOTH and style!=Cut.DUTY:
					# A raised thigh lifts its half of the hem. Share that
					# motion across the placket and pocket at centre front.
					# An officer's belt stays fixed to the waist.
					var right:=smoothstep(-.077,.077,p.z)
					var front:=smoothstep(.0,.085,p.x)
					var bend:=smoothstep(.88,1.,p.y)
					var flex:=.67*front*(1.-smoothstep(.764,.963,p.y))*(1.-bend)
					bones.append_array(PackedInt32Array([hip,spine,bindings["LeftUpLeg"],bindings["RightUpLeg"]]))
					weights.append_array(PackedFloat32Array([1.-flex-bend,bend,flex*(1.-right),flex*right]))
				elif p.y < 1.0:
					_blend(hip, spine, smoothstep(0.88, 1.0, p.y))
				elif p.y < 1.134:
					_blend(spine, mid, smoothstep(1.0, 1.134, p.y))
				elif detail == NECK:
					_blend(chest, bindings["Neck"], smoothstep(1.36, 1.46, p.y))
				elif p.y < 1.27:
					_blend(mid, chest, smoothstep(1.134, 1.27, p.y))
				else:
					var shoulder: int = bindings["LeftShoulder" if p.z < 0.0 else "RightShoulder"]
					_blend(chest, shoulder, smoothstep(0.072, 0.19, span) * smoothstep(1.27, 1.38, p.y))
			Joint.ARM:
				if span < 0.32:
					# Blend across the deltoid instead of pivoting its entire cap
					# around the end of the shoulder bone.
					var offset := smoothstep(1.301,1.409,p.y)
					_blend(root, arm, smoothstep(0.126, 0.212 + 0.067 * offset, span))
				elif span < 0.63:
					# A wider transition along the inside elbow keeps the two
					# rings from crossing during the hand-on-hip pose.
					var roll:=smoothstep(-.056,.007,p.x)*smoothstep(.402,.465,span)*(1.-smoothstep(.477,.542,span))
					_blend(arm, fore, smoothstep(.392-.021*roll, .549+.021*roll, span))
				else:
					_blend(fore, palm, smoothstep(0.711, 0.788, span))
			Joint.LEG:
				if p.y > 0.63:
					_blend(thigh, hip, smoothstep(0.716, 0.894, p.y))
				elif p.y > 0.24:
					_blend(calf, thigh, smoothstep(0.37, 0.533, p.y))
				else:
					_blend(foot, calf, smoothstep(0.041, 0.132, p.y))
			Joint.FOOT:
				if p.y>.086 and p.x<.096:
					# The tall collars flex with the shin as the heel lifts.
					_blend(foot,calf,smoothstep(.086,.142,p.y))
				else:
					_blend(foot, bindings[prefix + "ToeBase"], smoothstep(0.096, 0.171, p.x))
	base = cloth.positions.size()

func _blend(a: int, b: int, bend: float) -> void:
	bones.append_array(PackedInt32Array([a,b,0,0]))
	weights.append_array(PackedFloat32Array([1.0-bend,bend,0,0]))

# Profile rows are distance, radius across, radius fore/aft, fore/aft bias
# and lateral bias. Radial offsets form folds without splitting the normals.
func _loft(rows: Array, n: int, detail: int, arm := false) -> void:
	var start := cloth.positions.size()
	var drop:=_neck_drop()
	for row in rows:
		var y: float = row[0]
		for k in n:
			var angle := TAU * k / n
			var radial := Vector2(sin(angle),cos(angle))
			var delta := 0.0
			var drift := 0.0
			var x: float = radial.x * row[1]
			var z: float = radial.y * row[2]
			if arm:
				var gather := (1.0-smoothstep(0.0,0.146,absf(y-0.468)))+0.74*smoothstep(0.53,0.67,y)
				if detail == BARE:
					gather = 0.0
					# Asymmetric ulna and radius. One tendon crosses the
					# wrist while the upper forearm rolls towards the thumb.
					var ridge := smoothstep(-0.52,0.95,radial.x*side)
					var flexor := 1.-smoothstep(.681,.774,y)
					var joint:=1.-smoothstep(.006,.051,absf(y-.469))
					x*=1.+.116*joint
					z*=1.+.124*joint
					x += side*(.004*ridge*sin(y*21.)+.002*cos(angle*3.))*flexor
					z -= ridge*.007*smoothstep(.646,.729,y)*flexor
				drift = (0.008*sin(angle*2.0+0.83*side+y*21.0)+0.004*cos(angle*3.0-y*3.1))*gather
				delta = gather*(0.0028*cos(angle*4.0+y*14.1)+0.0018*sin(angle*3.0-y*26.0))
				if detail == SLEEVE:
					# Bunching runs across the inside elbow, pulling diagonally
					# to the outside seam. Never move the binding at either end.
					var flex:=exp(-pow((y-.479)/.081,2.))
					delta+=flex*(.0043*sin(y*112.+2.37*radial.y*side)+.0021*cos(y*166.-angle*2.))
					delta+=.005*exp(-pow((y-.317)/.078,2.))*absf(radial.y)
					var bias:=y-.324+.052*radial.x*side-.024*radial.y
					var armpit:=smoothstep(-.33,.75,-radial.x*side)
					delta+=armpit*(.005*exp(-pow(bias/.024,2.))-.003*exp(-pow((bias+.044)/.02,2.)))
			elif y > 0.898:
				var slack := (1.0-smoothstep(0.92,1.24,y))*smoothstep(0.88,0.945,y)
				drift = slack*(0.009*cos(angle*3.0+2.5*y)+x*0.062)
				delta = slack*(0.004*cos(angle*6.0+y*8.2)+0.003*sin(angle*4.0-y*19.0))
				# Tailor a fuller front over the upper chest and shape the waist.
				z += fitted*0.019*smoothstep(0.031,0.098,z)*(1.0-smoothstep(0.0,0.138,absf(y-1.216)))
			elif detail == CALF:
				# Shape the inside and outside heads of the calf, with a
				# narrower transition beside the shin below the kneecap.
				var bulge:=1.-smoothstep(.013,.116,absf(y-.31+.028*side*radial.x))
				x+=.0048*radial.x*bulge
				z-=.0031*bulge*(1.-radial.y)
				var ridge:=smoothstep(.68,1.,radial.y)
				z+=ridge*(.0038*bulge+.0053*(1.-smoothstep(.002,.043,absf(y-.448))))
			elif y < 0.74:
				var folds := (1.0-smoothstep(0.0,0.164,absf(y-0.45))) + 1.0-smoothstep(0.12,0.27,y)
				folds*=.19+.81*smoothstep(.0,.053,y-SHOE_TOP[style])
				if style==Cut.BLAZER:folds*=.41
				delta = folds*(0.003*cos(angle*3.0+19.0*y)+0.002*sin(angle*5.0-y*8.0))
				drift = folds*(0.013*sin(angle*2.0+side*21.0*y)+0.006*cos(angle*3.0-y*7.0))
			x += delta*radial.x
			z += delta*radial.y
			var p := Vector3(z+row[3],y+drift,-x-row[4]*side)
			if detail == TOP:
				var collar:=smoothstep(1.339,1.415,y)
				var upper:=smoothstep(1.218,1.336,y)
				var fall:=collar*maxf(.0,radial.y)**2
				# Drop the collar over the sternum. Hollow the armhole
				# under the deltoid and slope the seam down to the sleeve.
				p.y-=drop*fall-.003*upper*smoothstep(.102,.193,absf(x))
				p.x-=.005*fall
				var seam:=smoothstep(.108,.18,absf(x))*upper
				p.z*=1.-.012*seam
				p.x+=.008*seam*radial.y
				var blade:=exp(-pow((absf(x)-.087)/.069,2.)-pow((y-1.289)/.089,2.))
				p.x-=.011*blade*maxf(0.,-radial.y)
				var side_seam:=smoothstep(.056,.147,absf(x))
				var drape:=smoothstep(.908,1.054,y)*(1.-smoothstep(1.226,1.337,y))
				var pull:=y-.079*side_seam+.029*radial.x
				var fold:=drape*side_seam*(.005*sin(pull*62.)+.0026*sin(pull*87.+angle))
				p+=Vector3(radial.y,0.,-radial.x)*fold
				# The back skirt needs more ease than the front, particularly
				# over the outside of each thigh as the wearer takes a step.
				var hem:=1.-smoothstep(.804,.918,y)
				if style==Cut.DUTY:hem*=.28
				var outer:=smoothstep(.022,.13,absf(x))
				p.z*=1.+.048*outer*hem
				p.x-=hem*(.01+.023*outer)*smoothstep(-.015,.49,-radial.y)
				# Allow the front panel to drape over the abdomen.
				var waist:=1.-smoothstep(.015,.202,absf(y-1.027))
				p.x+=.017*maxf(size,.0)*waist*smoothstep(.0,.076,z)
				if style!=Cut.DUTY:
					var tailored:=style==Cut.BLAZER
					# Carry the jacket away from the body between buttons,
					# with tension fanning out from each closed fastening.
					var band:=smoothstep(.878,1.003,y)*(1.-smoothstep(1.109,1.236,y))
					var diagonal:=y+.035*radial.x-.042*side_seam
					var pinch:=.005*exp(-pow((diagonal-1.021)/.026,2.))
					pinch-=.003*exp(-pow((diagonal-1.07)/.019,2.))
					var room:=.004 if tailored else .009
					p.x+=radial.y*band*(room+pinch*side_seam)
					p.z-=radial.x*band*(room*.64+pinch)
					var lower:=1.-smoothstep(.853,.958,y)
					p.y+=lower*(.014*side_seam+.003*sin(angle*3.))
					p.z*=1.-lower*(.039 if tailored else .025)
			if detail==TOP and not drape_offset.is_empty():
				var offset:=drape_offset[cloth.positions.size()-start]
				# Leave room under the existing vendor bibs. All six
				# apron patterns share these T-shirt measurements.
				if style==Cut.TEE and size<1.31:
					offset*=1.-.82*smoothstep(-.018,.096,p.x)
				p+=offset
			if arm:
				p = Vector3(z+row[3],x*side+row[4],(y+drift)*side)
			cloth.positions.append(p)
			cloth.radial.append(radial)
	cloth._connect(start, rows.size(), n, Color.WHITE, Vector2(detail,0.0))
	if detail==CLOTH || detail==SHORTS:
		# The small gusset between trousers and waistband should read
		# as one surface with the upper thighs. Match their normals
		# over the rise and release the crease below the inseam.
		var waist:bool=rows[0][0]>.7
		for i in range(start,cloth.normals.size()):
			var p:=cloth.positions[i]
			if p.y<.705:continue
			var seam:=(1.-smoothstep(.019,.082,absf(p.z)))*smoothstep(.705,.788,p.y)
			var outward:=Vector3(p.x+.006,-.014,p.z*.42).normalized()
			var blend:=.94 if waist else seam*smoothstep(.011,.043,absf(p.x))
			cloth.normals[i]=cloth.normals[i].lerp(outward,blend).normalized()

func _body() -> void:
	var hips := 0.166+0.011*size+0.005*fitted
	var chest := .181+size*.012-fitted*.01+.009*taper
	var waist := .153+size*.017-fitted*.013-.011*taper
	var bulk := .014*size
	var ease := 0.0
	match style:
		Cut.TEE,Cut.BEACH:
			ease = -0.008
		Cut.FLANNEL,Cut.DUTY:
			ease = -0.003
		Cut.BLAZER:
			waist -= 0.008
			ease = 0.004
		Cut.VARSITY,Cut.SWEATSHIRT,Cut.SHELL,Cut.FREIGHT:
			ease = 0.009
	chest += ease
	waist += ease
	bulk += ease*0.54
	var rows := [
		[0.852,hips-0.01,0.115+bulk,0.008,0],[0.841,hips+0.011,0.131+bulk,0.008,0],
		[0.847,hips+0.017,0.135+bulk,0.008,0],[0.878,hips+0.015,0.135+bulk,0.008,0],
		[0.888,hips+0.011,0.134+bulk,0.008,0],[0.895,hips+0.018,0.139+bulk,0.008,0],
		[0.916,hips+0.017,0.142+bulk,0.008,0],[0.936,hips+0.004,0.132+bulk,0.014,0],
		[0.956,waist+0.019,0.135+bulk,0.011,0],[0.983,waist+0.012,0.134+bulk,0.009,0],
		[1.026,waist+0.004,0.122+bulk,0.007,0],[1.077,waist+0.005,0.117+bulk,0.003,0],
		[1.124,lerpf(waist,chest,0.49),0.124+bulk,0,0],[1.184,chest-0.007,0.135+bulk,-0.002,0],
		[1.239,chest,0.14+bulk,-0.003,0],[1.294,chest+0.006,0.129+bulk,-0.007,0],
		[1.333,chest+.018,.117+bulk*.79,-.011,0],[1.36,chest+.02,.104+bulk*.65,-.014,0],
		[1.384,.185+ease,.093+bulk*.52,-.014,0],[1.396,.159+ease,.09+bulk*.38,-.013,0],
		[1.406,.129,.082,-.012,0],[1.414,.092,.072,-.011,0],
		[1.417,.071,.066,-.011,0],[1.412,.051,.043,-.01,0]
	]
	for row:Array in rows:
		var height:float=row[0]
		row[2]+=taper*(.006*exp(-pow((height-1.25)/.082,2.))-.009*exp(-pow((height-1.02)/.111,2.)))
	if style in [Cut.FLANNEL,Cut.TEE,Cut.BLAZER,Cut.BEACH,Cut.DUTY,Cut.FREIGHT]:
		for i in 9:
			var row: Array = rows[i]
			var settle := smoothstep(0.838,0.977,row[0])
			var turned:float=[-.012,.0,.003,.001][mini(3,i)]
			row[1]=lerpf(hips+.019,waist+.014,settle)+turned
			row[2]=lerpf(.139+bulk,.129+bulk,settle)+turned*.75
			if style==Cut.BLAZER:row[0]-=0.044*(1.-settle)
			elif style==Cut.FREIGHT:
				row[0]-=.017*(1.-settle)
				row[1]+=.006*(1.-settle)
			elif style==Cut.DUTY:
				# A tucked shirt keeps the equipment belt almost vertical.
				settle=smoothstep(.904,.982,row[0])
				row[1]=lerpf(hips+.006,waist+.014,settle)+turned
				row[2]=lerpf(.134+bulk,.13+bulk,settle)+turned*.75
	var front := Layer.new(cloth,cloth.positions.size(),rows.size(),36)
	_loft(rows,36,TOP)
	_neckline()
	_finish(front)
	# Keep the chest-bound core inside the moving throat. It seals the
	# opening from below without crossing the skin during a head turn.
	cloth.shape([[1.356,0.044,0.039,-0.016],[1.396,0.032,0.028,-0.016],
		[1.438,0.026,0.024,-0.016]],Color.WHITE,NECK,0.0,18,Transform3D(underfoot,Vector3.ZERO))

func _neckline() -> void:
	# Roll the binding over the opening. Its first and last sections sit
	# under the garment and the neck even when a pedestrian turns to look.
	var ring:=[
		[-.027,.099,.095],[-.016,.094,.092],[-.004,.084,.085],
		[.0,.081,.079],[.001,.071,.073],[-.003,.065,.067],[-.021,.047,.049]]
	var rise:=1.429
	match style:
		Cut.SPORT,Cut.SHELL,Cut.FREIGHT:
			rise=1.451 if style==Cut.SHELL else 1.438
			ring=[[-.068,.103,.108],[-.047,.097,.1],[-.029,.088,.093],
				[-.016,.088,.091],[-.004,.085,.087],[.0,.084,.084],
				[.0,.079,.082],[-.005,.074,.076],[-.03,.064,.066],[-.058,.046,.05]]
		Cut.TEE,Cut.FLANNEL:
			rise=1.422
			ring=[[-.012,.098,.09],[-.007,.095,.089],[-.005,.094,.088],
				[.0,.08,.077],[.0,.076,.073],[-.004,.068,.067],[-.015,.041,.04]]
		Cut.BLAZER,Cut.DUTY,Cut.BEACH:
			rise=1.431
			ring=[[-.042,.092,.09],[-.027,.08,.084],
				[-.01,.069,.074],[.0,.067,.069],[.0,.063,.065],
				[-.016,.059,.058],[-.025,.048,.047]]
	var start:=cloth.positions.size()
	var drop:=_neck_drop()
	const N:=36
	for row:Array in ring:
		for k in N:
			var angle:=TAU*k/N
			var radial:=Vector2(sin(angle),cos(angle))
			var front:=maxf(.0,radial.y)
			var y:float=rise+row[0]-drop*front*front
			var x:float=row[2]*radial.y-.009
			if style in [Cut.SHELL,Cut.SPORT,Cut.FREIGHT]:
				# Stand collar opens slightly at the zipper.
				y-=.029*smoothstep(.82,1.,front)
				x+=.013*front
			elif style==Cut.BLAZER or style==Cut.DUTY:
				y-=.019*smoothstep(.68,1.,front)
				x+=.009*front
			cloth.positions.append(Vector3(x,y,-row[1]*radial.x))
			cloth.radial.append(radial)
	cloth._connect(start,ring.size(),N,Color.WHITE,Vector2(COLLAR,.0))

func _finish(front:Layer) -> void:
	match style:
		Cut.BLAZER:
			for s:float in [-1.,1.]:
				front.panel([[1.303,.061,.063,.005],[1.322,.048,.068,.013],
					[1.351,.025,.073,.016],[1.373,.011,.072,.016],
					[1.381,.006,.066,.012],[1.391,.037,.065,.007],
					[1.406,.057,.063,.002]],s,COLLAR_TIP)
				front.panel([[1.001,.012,.017,.002],[1.043,.022,.036,.008],
					[1.106,.034,.062,.012],[1.163,.046,.086,.013],[1.212,.055,.104,.014],
					[1.262,.063,.123,.016],[1.295,.069,.138,.016],
					[1.3,.070,.137,.012],[1.317,.077,.099,.013],
					[1.337,.082,.102,.013],[1.362,.09,.11,.008],[1.375,.092,.104,.001]],s,FACING)
				front.panel([[1.304,.106,.109,.01],[1.325,.079,.124,.017],
					[1.347,.066,.12,.019],[1.367,.056,.116,.017],
					[1.383,.053,.108,.012],[1.399,.061,.099,.005],[1.404,.073,.085,.0]],s,FOLD)
				front.panel([[.891,.064,.126,.002],[.9,.056,.137,.009],
					[.922,.053,.14,.01],[.929,.054,.135,.003]],s,FACING)
			for y:float in [.922,1.019]:
				front.fastener(y,-.007,.004,.0096,STUD)
		Cut.FLANNEL:
			for s:float in [-1.,1.]:
				front.panel([[.844,.033,.047,.001],[.874,.035,.055,.011],
					[.927,.034,.054,.011],[.988,.031,.051,.009],[1.035,.029,.049,.008],
					[1.087,.029,.05,.01],[1.135,.033,.054,.012],[1.186,.039,.061,.013],
					[1.233,.047,.069,.014],[1.29,.052,.076,.015],
					[1.326,.056,.079,.014],[1.371,.051,.084,.006]],s,FACING)
				front.panel([[1.273,.102,.104,.004],[1.285,.093,.111,.01],
					[1.315,.068,.118,.017],[1.34,.05,.114,.021],
					[1.365,.047,.107,.016],[1.382,.052,.105,.011],
					[1.398,.068,.096,.005],[1.403,.078,.084,.001]],s,FOLD)
				front.panel([[1.138,.085,.113,.001],[1.148,.061,.137,.007],
					[1.198,.061,.136,.008],[1.233,.062,.135,.005],
					[1.238,.063,.133,.001]],s,LINING)
				front.fastener(1.214,s*.101,.009,.0055,STUD)
			for at:Vector2 in [Vector2(.88,.045),Vector2(.974,.041),Vector2(1.068,.04),
					Vector2(1.162,.046),Vector2(1.256,.061)]:
				front.fastener(at.x,at.y,.013,.0068,STUD)
		Cut.VARSITY:
			for i in 6:
				front.fastener(.904+i*.083,0.,.003,.008,STUD)
		Cut.SWEATSHIRT:
			_hood(front)
		Cut.DUTY:
			_uniform(front)
		Cut.FREIGHT:
			_vest(front)
		Cut.BEACH:
			for s:float in [-1.,1.]:
				front.panel([[1.297,.086,.089,.002],[1.317,.069,.098,.011],
					[1.347,.038,.102,.017],[1.373,.028,.098,.015],
					[1.392,.058,.094,.009],[1.403,.073,.084,.001]],s,FOLD)
			for i in 6:
				front.fastener(.887+.082*i,.0,.003,.0057,STUD)

func _vest(front:Layer) -> void:
	# Rolled binding up each side of the zip. The pouch flaps
	# sit just below the reflective tape across the waist.
	for s:float in [-1.,1.]:
		front.panel([[.831,.004,.016,.003],[.864,.004,.017,.007],
			[.937,.004,.017,.008],[.982,.004,.017,.009],
			[1.023,.004,.017,.009],[1.083,.004,.017,.009],
			[1.123,.004,.017,.009],[1.182,.004,.017,.012],
			[1.229,.004,.017,.013],[1.286,.03,.046,.012],
			[1.342,.056,.071,.013],[1.377,.069,.089,.008],
			[1.399,.078,.092,.002]],s,FACING)
		front.panel([[.849,.036,.127,.003],[.859,.028,.135,.015],
			[.907,.027,.137,.018],[.939,.028,.139,.011],[.945,.033,.137,.003]],s,LINING)
		front.panel([[.912,.042,.128,.009],[.917,.028,.137,.015],
			[.943,.027,.14,.012],[.948,.029,.136,.002]],s,FOLD,.009)
		front.fastener(.924,s*.081,.025,.0064,STUD)
	front.panel([[1.103,.039,.091,.005],[1.108,.034,.096,.01],
		[1.174,.034,.096,.01],[1.179,.038,.092,.003]],1.,LINING)

func _uniform(front:Layer) -> void:
	for s:float in [-1.,1.]:
		var tab:=Transform3D(Basis(Vector3.RIGHT,s*PI*.5),Vector3(-.008,1.41,.0))
		cloth.shape([[.077,.006,.002,-.002*s],[.093,.029,.007,-.002*s],
			[.119,.033,.007,.001*s],[.144,.033,.007,.008*s],
			[.167,.032,.007,.017*s],[.177,.031,.005,.023*s],
			[.181,.027,.001,.035*s]],Color.WHITE,EPAULET,.0,10,tab)
		cloth.oval(Vector3(-.008,1.418,.102*s),Vector3(.007,.003,.007),Color.WHITE,.0,.0,STUD,8)
		# Collar points, two pleated pockets and scalloped flaps.
		front.panel([[1.306,.085,.088,.003],[1.326,.065,.092,.014],
			[1.357,.032,.095,.017],[1.379,.018,.093,.015],
			[1.389,.033,.085,.012],[1.4,.057,.078,.008],
			[1.406,.064,.073,.001]],s,FOLD)
		front.panel([[1.086,.071,.108,.002],[1.097,.044,.134,.009],
			[1.123,.043,.135,.014],[1.162,.043,.135,.012],
			[1.19,.044,.134,.008],[1.194,.045,.133,.002]],s,LINING)
		front.panel([[1.157,.08,.098,.012],[1.167,.043,.135,.015],
			[1.188,.042,.135,.015],[1.194,.044,.133,.006],
			[1.196,.048,.13,.001]],s,FACING,.005)
		front.fastener(1.174,s*.089,.022,.0057,STUD)
	for i in 6:
		front.fastener(.935+i*.077,.0,.003,.0067,STUD)
	# The badge stands above the shirt so the edge catches side light.
	front.panel([[1.207,.087,.093,.002],[1.215,.071,.109,.009],
		[1.233,.058,.122,.012],[1.261,.056,.124,.013],
		[1.277,.054,.126,.012],[1.282,.064,.116,.01],
		[1.287,.082,.098,.003]],1.,SHIELD)
	front.band([[.848,-.004],[.851,.006],[.854,.009],[.899,.009],
		[.903,.006],[.905,-.004]],WEBBING)
	front.panel([[.853,-.031,.031,.003],[.858,-.036,.036,.013],
		[.894,-.036,.036,.014],[.899,-.031,.031,.003]],1.,BUCKLE,.009)
	front.panel([[.823,.071,.12,.004],[.829,.065,.127,.027],
		[.858,.065,.127,.029],[.869,.064,.128,.034],
		[.896,.064,.128,.033],[.904,.069,.124,.007]],1.,POUCH,.009)
	front.panel([[.818,.072,.12,.003],[.825,.065,.127,.029],
		[.882,.066,.126,.031],[.887,.067,.125,.025],
		[.938,.067,.125,.022],[.944,.07,.119,.003]],-1.,RADIO,.008)
	var base_point:=front.front(.925,-.105,.024)
	cloth.sweep([base_point,base_point+Vector3(.0,.027,.0),base_point+Vector3(-.007,.082,.0)],
		[.008,.006,.003],Color.WHITE,.0,RADIO,8)

func _hood(front:Layer) -> void:
	# A hood collapsed on the upper back. Its outer lip and front cords
	# have real thickness so they catch the side light as the wearer turns.
	cloth.shape([[1.186,.024,.009,-.14],[1.226,.082,.029,-.141],
		[1.269,.131,.052,-.132],[1.299,.146,.059,-.125],
		[1.325,.153,.071,-.118],[1.342,.138,.058,-.116],
		[1.361,.147,.069,-.108],[1.393,.129,.069,-.082],
		[1.425,.096,.051,-.068],[1.439,.065,.03,-.062],
		[1.433,.043,.024,-.06]],Color.WHITE,HOOD,0.,26,Transform3D(underfoot,Vector3.ZERO))
	for s:float in [-1.,1.]:
		cloth.curve([Vector3(-.137,1.363,.081*s),Vector3(-.09,1.414,.089*s),
			Vector3(-.032,1.418,.102*s),Vector3(.025,1.407,.093*s),
			Vector3(.066,1.385,.064*s),Vector3(.091,1.357,.037*s),
			Vector3(.092,1.335,.001*s)],[.02,.032,.029,.029,.026,.022,.006],
			Color.WHITE,0.,HOOD,10)
		var low := 1.189+.024*s
		var points := [Vector3(.097,1.36,.045*s)]
		var widths := [.004]
		for i in 10:
			var t := i/9.
			var swing:=s*(.047+.03*smoothstep(.0,.82,t))+.004*sin(5.*t)
			points.append(front.front(lerpf(1.349,low,t),swing,.019-.011*t))
			widths.append(.0039)
		cloth.sweep(points,widths,Color.WHITE,0.,CORD,6)
		var end:Vector3 = points.back()
		cloth.sweep([end,end-Vector3.UP*.019],[.0043,.0043],Color.WHITE,0.,STUD,8)
	front.panel([[.888,-.116,.116,.005],[.903,-.14,.14,.015],
		[.936,-.14,.14,.017],[.974,-.117,.117,.022],
		[1.023,-.091,.091,.015],[1.054,-.082,.082,.008],[1.062,-.08,.08,.001]],1.,LINING)

func _sleeve() -> void:
	# Rounded deltoid cap, compression at the elbow and a loose fold
	# rolling over the cuff. The cuff has an actual folded inside edge.
	var rows := [
		[.106,.025,.045,-.014,1.337],[.134,.043,.065,-.015,1.341],
		[.154,.052,.075,-.014,1.341],
		[.174,.058,.081,-.014,1.338],[.193,.061,.083,-.016,1.335],
		[.209,.064,.083,-.017,1.333],[.236,.065,.079,-.018,1.331],
		[.272,.064,.074,-.021,1.327],
		[0.326,0.062,0.069,-0.023,1.324],[0.369,0.056,0.063,-0.023,1.317],
		[0.397,0.058,0.063,-0.025,1.312],[0.421,0.051,0.056,-0.03,1.307],
		[0.445,0.053,0.057,-0.033,1.303],[0.468,0.052,0.056,-0.037,1.3],
		[0.489,0.051,0.059,-0.032,1.298],[0.511,0.055,0.061,-0.029,1.296],
		[0.549,0.052,0.058,-0.033,1.292],[0.595,0.045,0.053,-0.036,1.287],
		[0.628,0.041,0.049,-0.038,1.284],[0.647,0.044,0.05,-0.038,1.281],
		[0.662,0.04,0.045,-0.038,1.279],[0.679,0.044,0.049,-0.038,1.278],
		[0.69,0.038,0.042,-0.038,1.277],[0.697,0.034,0.035,-0.038,1.277]
	]
	for row in rows:
		var upper:=1.-smoothstep(.19,.36,row[0])
		var ease:=.069*size-.059*fitted
		if style in [Cut.SHELL,Cut.SWEATSHIRT,Cut.FREIGHT]:ease+=.066
		if style in [Cut.TEE,Cut.BEACH]:ease-=.047
		row[1]*=1.+ease*(1.-.38*upper)
		row[2]*=1.+ease
		row[4]-=.002*upper
	if style in [Cut.TEE,Cut.FLANNEL,Cut.BEACH,Cut.DUTY]:
		_rolled_sleeve(rows)
		return
	if style == Cut.BLAZER:
		rows.resize(19)
		rows.append_array([[.665,.045,.050,-.038,1.28],[.719,.043,.047,-.039,1.274],
			[.738,.042,.046,-.039,1.272],[.738,.033,.030,-.039,1.272]])
	_loft(rows,20,SLEEVE,true)
	if style == Cut.BLAZER:
		var lining := Transform3D(Basis(Vector3.RIGHT,side*PI*.5),Vector3(-.04,1.271,0.743*side))
		cloth.shape([[-.025,.039,.029,.0],[-.004,.040,.030,.0],[.009,.039,.029,.0],
			[.010,.031,.021,.0]],Color.WHITE,CUFF,0.,16,lining)
		return
	var cuff := Transform3D(Basis(Vector3.RIGHT,side*PI*0.5),Vector3(-0.039,1.274,0.717*side))
	cloth.shape([[-0.034,0.037,0.035,0.0],[-0.031,0.047,0.044,0.0],
		[-0.024,0.046,0.042,0.0],[0.023,0.041,0.032,0.0],
		[0.029,0.038,0.031,0.0],[0.028,0.027,0.019,0.0]],Color.WHITE,CUFF,0.0,16,cuff)

func _rolled_sleeve(rows:Array) -> void:
	var tee := style not in [Cut.FLANNEL,Cut.DUTY]
	var weight := 1.+.072*size-.105*fitted
	# A short taper inside the forearm meets the sculpted hand's rim.
	var bare := [[.616,.012,.016,-.037,1.284],[.647,.025,.031,-.038,1.281],
		[.667,.026,.034,-.039,1.279],[.696,.023,.032,-.04,1.277],
		[.722,.022,.032,-.04,1.274],[.739,.022,.030,-.041,1.271],
		[.751,.020,.027,-.042,1.271],[.763,.014,.020,-.043,1.27]]
	for row in bare:
		var taper := lerpf(weight,1.,smoothstep(.62,.73,row[0]))
		row[1] *= taper
		row[2] *= taper
	if not mitten:
		bare.resize(bare.size()-4)
	_loft(bare,24,BARE,true)
	if not mitten:cuff_start=cloth.positions.size()-24
	if tee:
		rows.resize(9)
		rows.append_array([[.359,.064*weight,.073*weight,-.022,1.319],
			[.372,.066*weight,.074*weight,-.022,1.318],[.377,.064*weight,.071*weight,-.022,1.317],
			[.378,.056*weight,.065*weight,-.022,1.317],[.355,.048*weight,.061*weight,-.022,1.318]])
	else:
		rows.resize(16)
		rows.append_array([[.527,.053*weight,.060*weight,-.032,1.294],[.542,.047*weight,.052*weight,-.033,1.292]])
	_loft(rows,20,SLEEVE,true)
	if tee:return
	var roll := [
		[.512,.046,.051,-.031,1.297],[.507,.057,.064,-.031,1.297],
		[.513,.061,.068,-.031,1.296],[.526,.058,.065,-.032,1.295],
		[.531,.054,.061,-.032,1.294],[.535,.060,.066,-.032,1.294],
		[.546,.06,.066,-.032,1.293],[.571,.055,.062,-.034,1.29],
		[.577,.053,.060,-.034,1.29],[.576,.044,.049,-.034,1.29],[.569,.034,.04,-.034,1.29]]
	for row in roll:
		row[1] *= weight
		row[2] *= weight
	_loft(roll,16,TURNUP,true)

# Reuse the principal hand topology and UVs, simplified for street,
# middle and distant views. The hand and coat remain one skinned draw.
const HAND:=preload("res://assets/portraits/resident_hand.res")
func _hand()->void:
	var points:PackedVector3Array=HAND.get_meta("points")
	var normals:PackedVector3Array=HAND.get_meta("normals")
	var start:=cloth.positions.size()
	var wrist:Vector3=Vector3(-.042,1.275,.763*side)
	var scale:=1.047+.041*size-.085*fitted
	var fore:int=bindings[prefix+"ForeArm"]
	var palm:int=bindings[prefix+"Hand"]
	var fingers:int=bindings[prefix+"HandIndex1"]
	var axis:=Vector3(1.,1.,side)
	for i in points.size():
		var point:=points[i]*axis
		var fit:=lerpf(1.015,scale,smoothstep(-.025,.046,points[i].z))
		var p:=wrist+point*fit
		cloth.positions.append(p)
		cloth.normals.append(normals[i]*axis)
		rest.append(Vector2(-p.z,p.x))
		cuts.append(Vector2(p.y,3.+HAND_SKIN))
		if points[i].z>.06:
			var thumb:=smoothstep(.018,.038,point.x)*(1.-smoothstep(.078,.108,points[i].z))
			_blend(palm,fingers,.72*(1.-thumb)*smoothstep(.06,.09,points[i].z))
		else:
			_blend(fore,palm,smoothstep(.711,.788,absf(p.z)))
	cloth.styles.resize(cloth.positions.size())
	cloth.radial.resize(cloth.positions.size())
	cloth.colors.resize(start)
	cloth.colors.append_array(HAND.get_meta("grain"))
	_hand_indices(cloth.triangles,start,HAND.get_meta("close"))
	_hand_indices(cloth.street,start,HAND.get_meta("street"))
	_hand_indices(cloth.distant,start,HAND.get_meta("distant"))
	# Match the last exposed arm loop to the same hand at all resolutions.
	# Duplicate the rim for the forearm's bind-space UVs, sharing positions,
	# normals and skin weights exactly across the UV seam.
	if cuff_start>=0:
		var edge:=cloth.positions.size()
		var rim:PackedInt32Array=HAND.get_meta("rim")
		for i in rim.size():
			var idx:=start+rim[i if side>.0 else posmod(-i,rim.size())]
			var p:=cloth.positions[idx]
			cloth.positions.append(p)
			cloth.normals.append(cloth.normals[idx])
			cloth.styles.append(Vector2(BARE,0.))
			rest.append(Vector2(-p.z,p.x))
			cuts.append(Vector2(p.y,3.+BARE))
			_blend(fore,palm,smoothstep(.711,.788,absf(p.z)))
		cloth.radial.resize(cloth.positions.size())
		cloth.colors.resize(cloth.positions.size())
		_cuff_indices(cloth.triangles,edge,24,rim.size())
		_cuff_indices(cloth.street,edge,12,rim.size())
		_cuff_indices(cloth.distant,edge,8,rim.size())
		cuff_start=-1
	base=cloth.positions.size()

func _cuff_indices(dest:PackedInt32Array,edge:int,a:int,b:int)->void:
	var i:=0
	var j:=0
	while i<a or j<b:
		dest.append(cuff_start+(i%a)*(24/a))
		dest.append(edge+j%b)
		if (i+1)*b<=(j+1)*a:
			i+=1
			dest.append(cuff_start+(i%a)*(24/a))
		else:
			j+=1
			dest.append(edge+j%b)

func _hand_indices(dest:PackedInt32Array,start:int,indices:PackedInt32Array)->void:
	var offset:=dest.size()
	dest.resize(offset+indices.size())
	# X forward, Z out along the sleeve. One palm is mirrored.
	var left:=1 if side<.0 else 2
	for i in range(0,indices.size(),3):
		dest[offset+i]=start+indices[i]
		dest[offset+i+1]=start+indices[i+left]
		dest[offset+i+2]=start+indices[i+3-left]

func _trousers() -> void:
	var rows := [
		[0.262,0.052,0.064,-0.022,-0.107],
		[0.312,0.056,0.071,-0.022,-0.106],[0.353,0.056,0.066,-0.016,-0.104],
		[0.393,0.054,0.062,-0.008,-0.102],[0.419,0.059,0.068,0.002,-0.101],
		[0.449,0.058,0.071,0.006,-0.1],[0.479,0.059,0.066,0.004,-0.1],
		[0.508,0.06,0.07,0.005,-0.099],[0.554,0.066,0.076,0.008,-0.099],
		[0.616,0.074,0.086,0.008,-0.096],[0.69,0.08,0.095,0.005,-0.09],
		[0.745,0.088,0.106,-0.003,-0.087],[0.803,0.091,0.112,-0.005,-0.082],
		[0.85,0.082,0.108,0.0,-0.082],[0.883,0.066,0.095,0.003,-0.081]
	]
	# Change the silhouette as well as the dye. Dress trousers break over
	# the shoes. Runners taper to ribbed cuffs and work pants tuck into boots.
	var ease:float=[.003,-.002,.006,.012,.007,-.001,.01,.0,.009,.011][style]
	for row in rows:
		var upper := smoothstep(0.57,0.84,row[0])
		row[1] *= 1.0+0.09*size+0.068*fitted*upper
		row[2] *= 1.0+0.073*size+0.055*fitted*upper
		row[1]+=ease*(1.-upper)
		row[2]+=ease*.61*(1.-upper)
		if style==Cut.BLAZER:
			row[1]=lerpf(row[1],.065+.004*size,1.-smoothstep(.305,.59,row[0]))
	if style==Cut.BEACH:
		rows=rows.slice(8)
		rows.push_front([.548,.076+.005*size,.088+.005*size,.006,-.099])
		rows.push_front([.534,.078+.005*size,.09+.005*size,.006,-.099])
		rows.push_front([.532,.068+.005*size,.082+.005*size,.006,-.099])
		rows.push_front([.554,.051,.067,.006,-.099])
		_loft(rows,16,SHORTS)
	else:
		var crown:float=SHOE_TOP[style]
		var ankle:=[ [crown-.046,.029,.034,-.02,-.11],
			[crown-.013,.036,.043,-.02,-.11],[crown+.002,.038,.045,-.02,-.11] ]
		match style:
			Cut.FLANNEL,Cut.SHELL,Cut.DUTY,Cut.FREIGHT:
				ankle.append_array([[crown+.014,.044,.052,-.022,-.11],
					[crown+.018,.055,.061,-.024,-.109],[crown+.026,.061,.067,-.024,-.109],
					[crown+.047,.058,.063,-.021,-.108],[crown+.063,.063,.071,-.021,-.107]])
			Cut.SPORT,Cut.SWEATSHIRT:
				ankle.append_array([[crown+.007,.045,.052,-.021,-.11],
					[crown+.036,.047,.055,-.021,-.109],[crown+.041,.052,.058,-.021,-.109],
					[crown+.057,.062,.066,-.023,-.108],[crown+.084,.054,.061,-.02,-.108]])
			_:
				# The narrow fold of the hem doubles back into the cuff.
				var w:=.055+ease
				ankle.append_array([[crown+.004,w-.003,w,-.017,-.11],
					[crown-.01,w,w+.005,-.017,-.11],[crown-.008,w+.004,w+.009,-.017,-.11],
					[crown+.011,w+.003,w+.008,-.018,-.109],[crown+.018,w-.002,w+.004,-.016,-.109],
					[crown+.033,w+.004,w+.011,-.018,-.109],[crown+.066,w-.001,w+.003,-.02,-.108]])
		# Ease the cuff into the shin over several rings. Dress cloth
		# falls straight and has one break over the instep. The gathered
		# sports cuff is narrower than the trouser above it.
		var rib:=style in [Cut.SPORT,Cut.SWEATSHIRT]
		var formal:=style==Cut.BLAZER
		for row in ankle:
			var h:float=row[0]-crown
			var top:=smoothstep(.018,.085,h)
			var target:=.051 if formal else .047
			var taper:=.81 if rib else .89
			row[1]=lerpf(row[1]*taper,target,top)
			row[2]=lerpf(row[2]*taper,target+.009,top)
		var width:=.052 if formal else .048
		ankle.append_array([[crown+.098,width,width+.009,-.022,-.108],
			[crown+.122,width-.005,width+.004,-.022,-.108],
			[crown+.134,.031,.034,-.022,-.108]])
		_loft(ankle,20,CLOTH)
		if style in [Cut.FLANNEL,Cut.SHELL,Cut.DUTY,Cut.FREIGHT]:
			# Fit pockets against the pattern without drawing a second leg.
			var leg:=Layer.new(cloth,cloth.positions.size(),rows.size(),20)
			var start:=cloth.triangles.size()
			var near:=cloth.street.size()
			var far:=cloth.distant.size()
			_loft(rows,20,CLOTH)
			cloth.triangles.resize(start)
			cloth.street.resize(near)
			cloth.distant.resize(far)
			leg.side_panel([[.541,.51,.0],[.547,.67,.012],[.558,.73,.016],
				[.611,.75,.021],[.657,.69,.016],[.668,.67,.0]],side,CARGO)
			leg.side_panel([[.641,.67,.014],[.649,.74,.026],
				[.675,.735,.022],[.684,.724,.008],[.686,.706,.0]],side,FLAP)

# Each section gives the height, toe, heel and half width, in metres.
# The inside of the waist curves in under the arch and the toe box
# bends toward the big toe. Keep the contact patch common to every gait.
func _last(row:Array, angle:float) -> Vector3:
	var s:=sin(angle)
	var c:=cos(angle)
	var x:=lerpf(row[2],row[1],.5+.5*signf(c)*pow(absf(c),.82))
	var rise:=(.008*smoothstep(.158,.191,x)+.004*smoothstep(.087,.097,-x))*(1.-smoothstep(.012,.061,row[0]))
	if style==Cut.BLAZER:
		# The stacked heel of a dress shoe stands off the forefoot.
		var shank:=smoothstep(-.041,-.022,x)*(1.-smoothstep(.015,.077,x))
		rise+=.009*shank*(1.-smoothstep(.004,.021,row[0]))
	var forefoot:=smoothstep(.023,.158,x)
	var inside:=smoothstep(-.16,.78,s*side)
	var arch:=1.-smoothstep(.004,.069,absf(x-.02))
	var ankle:=smoothstep(.04,.099,row[0])
	var width:float=row[3]*(1.-(.174-.151*ankle)*smoothstep(-.065,.049,-x))
	width*=1.-arch*(.071+.172*inside)*(1.-ankle)
	var z:=side*(.11-.008*forefoot)-width*signf(s)*pow(absf(s),.788)
	# Round off the outside toes, then bow the tongue under the laces.
	x-=forefoot*.011*smoothstep(.0,.68,-s*side)
	rise-=forefoot*s*s*.007*smoothstep(.031,.063,row[0])
	rise+=.005*ankle*smoothstep(.71,.98,c)
	return Vector3(x,row[0]+rise,z)

func _shoe_section(rows:Array,detail:int) -> void:
	var start:=cloth.positions.size()
	const N:=24
	for row:Array in rows:
		for k in N:
			var a:=TAU*k/N
			cloth.positions.append(_last(row,a))
			cloth.radial.append(Vector2(sin(a),cos(a)))
	cloth._connect(start,rows.size(),N,Color.WHITE,Vector2(detail,0.))
	if detail==UPPER && not mitten:
		# Reuse the palm-paint channels on the tongue. The coarser
		# meshes retain this layout even as the raised cords drop out.
		for j in rows.size():
			for k in N:
				var a:=wrapf(TAU*k/N,-PI,PI)
				var v:=start+j*N+k
				cloth.colors[v]=Color(j/16.,clampf(.5+a*.5,.0,1.),.0,1.)

func _shoe() -> void:
	# Court shoes, trail runners and deck shoes all share a skeleton.
	# Taller work boots turn up around the ankle and under the trouser cuff.
	var boot:=style in [Cut.FLANNEL,Cut.DUTY,Cut.SHELL,Cut.FREIGHT]
	var formal:=style==Cut.BLAZER
	var slip:=style==Cut.BEACH
	var stack:float=[.028,.037,.034,.021,.031,.024,.04,.019,.035,.043][style]
	var crown:float=SHOE_TOP[style]
	var w:float=[.061,.064,.065,.057,.063,.059,.065,.058,.065,.067][style]+.0015*size-.003*fitted
	_shoe_section([
		[.001,.053,.043,.002],[.001,.185,-.091,w-.005],
		[.003,.189,-.095,w-.001],[.008,.191,-.097,w],
		[.011,.189,-.095,w-.002],[stack-.008,.19,-.096,w],
		[stack-.002,.19,-.096,w],[stack,.187,-.093,w-.002],
		[stack,.175,-.08,w-.013]],OUTSOLE)
	var margin:=.003 if formal or boot else .0015
	var toe:=.186-margin
	var v:=w-margin
	var rear:=-.093+margin
	var y:=stack+(.032 if boot else .027)
	var rows:=[
		[stack-.007,toe-.008,rear+.005,v-.007],[stack+.001,toe,rear,v],
		[stack+.007,toe+.001,rear-.001,v],[y-.015,toe-.005,rear,v-.001],
		[y-.005,toe-.018,rear,v-.001],[y,.134,rear+.001,v-.002],
		[y+.005,.115,rear+.002,v-.003],[y+.012,.096,rear+.004,v-.005],
		[y+.022,.079,rear+.007,v-.007],[y+.034,.064,rear+.011,v-.009],
		[y+.046,.052,rear+.014,v-.01]]
	var tabs:=4
	if boot or style==Cut.VARSITY:
		rows.append([y+.062,.044,rear+.015,v-.008])
		tabs+=1
		if boot:
			rows.append([y+.079,.04,rear+.015,v-.006])
			tabs+=1
	if slip:
		rows.append([.099,.049,rear+.015,.048])
	rows.append([crown,.042,-.077,.048])
	rows.append([crown-.002,.029,-.063,.035])
	_shoe_section(rows,UPPER)
	if boot or style in [Cut.SWEATSHIRT,Cut.SPORT,Cut.BEACH]:
		var collar:=.018 if boot else .011
		_shoe_section([[crown-collar,.043,-.078,.047],[crown-collar*.8,.047,-.083,.052],
			[crown-.004,.046,-.083,.053],[crown+.002,.04,-.077,.048],
			[crown-.003,.03,-.067,.037]],PADDED_TOP)
	if slip:return
	# Sample the tongue itself so the crossings track each different instep.
	var lace:=.0015 if formal else (.0021 if boot else .00245)
	for j in range(6,6+tabs):
		var a:Array=rows[j]
		var b:Array=rows[j+1]
		for direction:float in [-1.,1.]:
			var span:=direction*(.36 if formal else .434)
			var u:=_last(a,span)
			var end:=_last(b,-span)
			var lift:=Vector3(.41,.86,0.)
			var toward:=end-u
			var peak:=(_last(a,.0)+_last(b,.0))*.5+lift*(.0036+direction*.0017)
			cloth.sweep([u-lift*.003,u+lift*.002,
				peak-toward*.19,peak+toward*.19,end+lift*.002,end-lift*.003],
				[lace,lace,lace,lace,lace,lace],Color.WHITE,.0,LACE,6)
			var r:=lace*1.68
			cloth.sweep([u-lift*.003,u+lift*.0025,u+lift*.0028],
				[r,r,lace],Color.WHITE,.0,EYELET,6)
	# Two tilted loops, returning to the knot before the loose ends
	# fall to either side. The bow is part of the closest level only.
	var knot:=_last(rows[6+tabs],.0)+Vector3(.004,.005,.0)
	for direction:float in [-1.,1.]:
		var axis:=Vector3(.0,.0,direction)
		var top:=_last(rows[6+tabs],-.42*direction)
		var span:=.029+.004*direction*side-(.005 if formal else .0)
		var points:=[top,knot+axis*.006]
		var radii:=[lace,lace]
		for i in 9:
			var t:=TAU*i/8.
			var across:=.5-.5*cos(t)
			var sag:=.003*direction*side+.006*sin(t)
			points.append(knot+axis*span*across+Vector3(.004+.004*across-.002*sin(t),.004+sag,.0))
			radii.append(lace*1.21 if i==0 or i==8 else lace)
		points.append_array([knot+axis*.017+Vector3(.008,-.001,.0),
			knot+axis*.031+Vector3(.009,-.01,.0),knot+axis*.033+Vector3(.009,-.021,.0)])
		radii.append_array([lace,lace,lace*.81])
		cloth.sweep(points,radii,Color.WHITE,.0,LACE,5)
