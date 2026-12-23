extends "res://scripts/tailored_clothes.gd"

# Dimensions in the driver's frame. Rake the top of the wheel towards the
# windshield. Both hands begin on the ellipse and rotate with the column.
const HUB := Vector3(.0084,-.1045,-.229)
const TILT := -.362
const UP_RIM := Vector3(.0,.138*cos(TILT),.138*sin(TILT))
const ACROSS := Vector3(.15,0,0)
const TOWARD := Vector3(.0,-sin(TILT),cos(TILT))
const LINING := Color("241938")
const SUEDE := Color("463050")
const TRIM := Color("f5e9ca")
const ROSE := Color("bd365d")
const BRASS := Color("cd9c52")
const STRAP := Color("202533")
const HAND := Color.WHITE

func _rim(s: float, a: float) -> Vector3:
	return HUB + s*ACROSS*cos(a) + UP_RIM*sin(a)

func _outside(s: float, a: float) -> Vector3:
	return (s*ACROSS*cos(a)+UP_RIM*sin(a)).normalized()

# The street and cabin meshes share the same palm UVs and knuckle creases.
# In hand space X points to the thumb, Y to the back of the hand and Z to
# the fingertips. The wheel grip curls around a cylinder swept on the rim.
const WHEEL_HAND:=preload("res://assets/portraits/driving_hand.res")
const OPEN_HAND:=preload("res://assets/portraits/resident_hand.res")
const PALM:=15

func _hand(s:float,wrist:Vector3,elbow:Vector3,driving:bool,detailed:=false)->void:
	var forearm_end:=positions.size()
	var shape:=WHEEL_HAND if driving else OPEN_HAND
	var indices:PackedInt32Array=shape.get_meta("close" if detailed else "street")
	var points:PackedVector3Array=shape.get_meta("points")
	var directions:PackedVector3Array=shape.get_meta("normals")
	var tex:PackedColorArray=shape.get_meta("grain")
	var mapped:={}
	var forearm:=(wrist-elbow).normalized()
	var forward:=Vector3(-.526*s,-.093,-.85).normalized()
	var inside:=Vector3(-.85*s,0.,.526).normalized()
	var dorsal:=inside.cross(forward)*(-s)
	for k in indices:
		if mapped.has(k):continue
		mapped[k]=positions.size()
		var p:=points[k]
		var n:=directions[k]
		var at:Vector3
		var axis:Vector3
		var along:Vector3
		var out:Vector3
		if driving:
			var a:=.44+p.x/.157
			along=(UP_RIM*cos(a)-s*ACROSS*sin(a)).normalized()
			out=along.cross(TOWARD)*s
			var contact:=Vector2(p.y+.0287,.0645-p.z)
			var distance:=contact.length()
			var radius:=maxf(.0158,distance+.0082*exp(-pow(distance/.022,2.)))
			contact=contact.normalized()*radius
			contact=contact.rotated(.219)
			at=_rim(s,a)+out*contact.x+TOWARD*contact.y
			var radial_normal:=Vector2(n.y,-n.z).rotated(.219)
			axis=(along*n.x+out*radial_normal.x+TOWARD*radial_normal.y).normalized()
		else:
			along=inside
			out=dorsal
			at=wrist+inside*p.x+dorsal*p.y+forward*p.z
			axis=(inside*n.x+dorsal*n.y+forward*n.z).normalized()
		var joint:=smoothstep(-.024,.029,p.z)
		var across:=forearm.cross(along).normalized()*s
		var near:=across.cross(forearm)*s
		var joint_position:=wrist+near*p.x*.953+across*p.y*1.14+forearm*(p.z+.017)
		var joint_axis:=(near*n.x+across*n.y+forearm*n.z).normalized()
		positions.append(joint_position.lerp(at,joint))
		normals.append(joint_axis.lerp(axis,joint).normalized())
		styles.append(Vector2(PALM,tex[k].b))
		radial.append(Vector2(tex[k].r,tex[k].g))
		colors.append(Color(1.,1.,1.,tex[k].a))
	# Replace the last sweep row with the hand’s open edge. The shader
	# reads the same position on both sides of the seam while steering.
	if detailed:
		var rim:PackedInt32Array=shape.get_meta("rim")
		var end:=forearm_end-rim.size()
		var start:=0
		var dist:=INF
		for j in rim.size():
			var d:=positions[end].distance_squared_to(positions[mapped[rim[j]]])
			if d<dist:
				dist=d
				start=j
		for j in rim.size():
			var hand_id:int=mapped[rim[posmod(start+int(s)*j,rim.size())]]
			positions[end+j]=positions[hand_id]
			styles[end+j]=Vector2(SKIN,1.)
			normals[end+j]=normals[hand_id]
	for j in range(0,indices.size(),3):
		triangles.append(mapped[indices[j]])
		triangles.append(mapped[indices[j+(2 if s>0. else 1)]])
		triangles.append(mapped[indices[j+(1 if s>0. else 2)]])

func _arms(s: float, driving: bool, lead: bool) -> void:
	var wrist := _rim(s,0.44)+_outside(s,0.44)*0.013+TOWARD*0.066 if driving else Vector3(s*0.129,-0.308,-0.218)
	var shoulder := Vector3(s*0.169,-0.116,0.026)
	var elbow := Vector3(s*0.224,-0.276,-0.086) if driving else Vector3(s*0.207,-0.33,-0.018)
	var dart := wrist-elbow
	var out := Vector3(s*0.012,0.0,0.0)
	var cuff := wrist-dart*0.105
	curve([shoulder+Vector3(-s*0.066,-0.021,0),shoulder,shoulder.lerp(elbow,0.34)+out,shoulder.lerp(elbow,0.7),
		shoulder.lerp(elbow,0.9),elbow,elbow+dart*0.17,elbow+dart*0.36,
		elbow+dart*0.61,elbow+dart*0.73,cuff],[0.075,0.079,0.072,0.066,0.057,0.062,0.057,0.059,0.05,0.052,0.042],Color.WHITE,0.95,STRIPE,16)
	curve([cuff-dart*0.059,cuff,wrist,wrist+dart*0.015],
		[0.041,0.042,0.035,0.023],LINING,0.54,KNIT,16)
	if lead:
		sweep([cuff+dart*0.034,cuff+dart*0.046],[0.041,0.040],ROSE,0.44,KNIT,14)
		sweep([cuff+dart*0.052,cuff+dart*0.064],[0.041,0.040],TRIM,0.44,KNIT,14)
		if s < 0.0:
			var watch := wrist-dart*0.029
			sweep([watch-dart*0.04,watch+dart*0.04],[0.040,0.038],BRASS,0.61,METAL,16)
			oval(watch+Vector3.LEFT*0.037,Vector3(0.008,0.018,0.017),BRASS,0.74,0,METAL)
			oval(watch+Vector3.LEFT*0.043,Vector3(0.003,0.014,0.013),STRAP)
	_hand(s,wrist,elbow,driving)

# The playable T-shirts use their actual walking torso and artwork in
# the cabin. Only the limbs and belt need a separate seated pose.
func short_sleeves(woman:bool)->ArrayMesh:
	for s:float in [-1.,1.]:
		var wrist:=_rim(s,.44)+_outside(s,.44)*.013+TOWARD*.066
		var shoulder:=Vector3(s*(.145 if woman else .164),-.116,.008)
		var elbow:=Vector3(s*(.203 if woman else .222),-.287,-.09)
		var u:=shoulder.lerp(elbow,.35)
		var dart:=wrist-elbow
		# Taper from the new sleeve cut to the existing wrist and wheel grip.
		var upper:=.81 if woman else .858
		var fore:=.81 if woman else .937
		var sleeve_end:=positions.size()
		curve([u,shoulder.lerp(elbow,.56),shoulder.lerp(elbow,.86),elbow,
			elbow+dart*.22,elbow+dart*.4,elbow+dart*.68,elbow+dart*.78,wrist-dart.normalized()*.024],
			[.061*upper,.054*upper,.047*lerpf(upper,fore,.5),.046*fore,.05*fore,.047*fore,
			.037*fore,.033*(.81 if woman else .986),.027],HAND,.56,SKIN,40)
		# Store the bend on the arm itself. Wrist and hand share a rigid
		# ring and the elbow stays planted when the tilted wheel turns.
		for j in range(sleeve_end,positions.size()):
			var t:=clampf((positions[j]-elbow).dot(dart)/dart.length_squared(),0.,1.)
			styles[j]=Vector2(SKIN,smoothstep(.02,.81,t))
		_hand(s,wrist,elbow,true,true)
		var hem:=.42 if woman else .704
		curve([shoulder-Vector3(s*.059,.004,0),shoulder,shoulder.lerp(elbow,.26),
			shoulder.lerp(elbow,hem-.043),shoulder.lerp(elbow,hem)],
			[.060*upper,.073*upper,.074*upper,.068*upper,.067*upper],Color.WHITE,.8,STRIPE,28)
		if s<0. or woman:
			var along:=dart.normalized()
			var width:=.0054 if woman else .008
			var band:=wrist-along*.031
			var outer:=.033 if woman else .035
			sweep([band-along*(width+.001),band-along*width,band+along*width,band+along*(width+.001)],
				[.019,outer,outer-.001,.019],BRASS if woman else STRAP,1.,METAL if woman else LEATHER,32)
		curve([Vector3(s*.1,-.463,.025),Vector3(s*.096,-.465,-.118),
			Vector3(s*.129,-.426,-.321),Vector3(s*.138,-.434,-.362)],
			[.097,.093,.079,.052],Color("252c39"),.52,THIGH,14)
	# The belt follows each fitted shirt over the chest and spans the hollow
	# below it under tension. These knots are in the seated driver's frame.
	_strap([Vector3(-.145,-.066,.073),Vector3(-.14,-.033,.013),Vector3(-.139,-.043,-.036),
		Vector3(-.112,-.128,-.117 if woman else -.099),Vector3(-.069,-.184,-.162 if woman else -.123),
		Vector3(-.052,-.201,-.165 if woman else -.127),Vector3(-.029,-.228,-.162 if woman else -.129),
		Vector3(.027,-.292,-.148 if woman else -.131),Vector3(.081,-.356,-.108 if woman else -.129),
		Vector3(.121,-.416,-.078 if woman else -.12),Vector3(.166,-.471,-.051 if woman else -.089)],true)
	return bake()

func _belt(side:float)->void:
	# The seat belt is a flat strip laid over the coat from shoulder to hip.
	var knots := [Vector3(side*0.145,-0.066,0.073),Vector3(side*0.14,-0.051,0.009),
		Vector3(side*0.132,-0.079,-0.063),Vector3(side*0.112,-0.128,-0.105),
		Vector3(side*0.052,-0.201,-0.134),Vector3(-side*0.027,-0.292,-0.116),
		Vector3(-side*0.121,-0.416,-0.096),Vector3(-side*0.166,-0.471,-0.022)]
	_strap(knots)

func _strap(knots:Array,fixed:=false)->void:
	var start := positions.size()
	for i in knots.size():
		var point: Vector3 = knots[i]
		var axis: Vector3 = (knots[mini(knots.size()-1,i+1)]-knots[maxi(0,i-1)]).normalized()
		var right := Vector3.RIGHT.slide(axis).normalized()
		var normal := right.cross(axis)
		for j in 8:
			var theta := TAU*j/8.0
			var r := Vector2(sin(theta),cos(theta))
			positions.append(point+right*r.x*0.023+normal*r.y*0.0029)
			radial.append(r)
	_connect(start,knots.size(),8,STRAP,Vector2(LEATHER,0. if fixed else .3))

func seated(driving: bool, lead: bool, uniformed:=false) -> ArrayMesh:
	# A compressed jacket follows the seat back. The shoulders round into
	# a soft stand collar with a contrasting rib and an open center seam.
	shape([[-0.535,0.172,0.111,0.054],[-0.447,0.187,0.134,0.055],
		[-0.409,0.176,0.127,0.05],[-0.37,0.166,0.12,0.059],
		[-0.342,0.18,0.133,0.048],[-0.287,0.175,0.128,0.035],[-0.22,0.191,0.137,0.021],
		[-0.158,0.2,0.139,0.02],[-0.116,0.209,0.128,0.021],
		[-0.083,0.202,0.113,0.018],[-0.065,0.175,0.096,0.016],
		[-0.048,0.13,0.09,0.014],[-0.033,0.078,0.067,0.011]],Color.WHITE,JACKET,1.0,32)
	shape([[-0.108,0.114,0.091,0.002],[-0.055,0.124,0.096,0.006],
		[-0.023,0.108,0.09,0.008],[-0.018,0.101,0.084,0.006],[-0.037,0.074,0.061,0.01]],
		LINING if lead else Color("233544"),COLLAR,0.51)
	shape([[-0.04,0.119,0.098,0.006],[-0.036,0.118,0.097,0.006]],ROSE if lead else TRIM,KNIT,0.5)
	for s: float in [-1,1]:
		curve([Vector3(s*0.091,-0.03,-0.043),Vector3(s*0.065,-0.062,-0.08),
			Vector3(s*0.032,-0.108,-0.12),Vector3(0,-0.164,-0.127)],
			[0.008,0.014,0.009,0.002],LINING if lead else TRIM,0.35,KNIT)
		_arms(s,driving,lead)
		curve([Vector3(s*0.1,-0.463,0.025),Vector3(s*0.096,-0.465,-0.118),
			Vector3(s*0.129,-0.426,-0.321),Vector3(s*0.138,-0.434,-0.362)],
			[0.105,0.099,0.084,0.048],Color("323247"),0.52,THIGH,14)
	oval(Vector3(0,-0.162,-0.128),Vector3(0.006,0.013,0.005),BRASS,0.77,0,METAL)
	var side := -1.0 if driving else 1.0
	_belt(side)
	if uniformed:
		# Shoulder boards, service pins, gilt shield, pencil and radio mic.
		for s:float in [-1.,1.]:
			curve([Vector3(.094*s,-.033,.002),Vector3(.149*s,-.044,-.006),Vector3(.196*s,-.062,-.021)],[.013,.015,.011],Color("172032"),.3,KNIT)
			oval(Vector3(.144*s,-.031,-.013),Vector3(.005,.004,.005),BRASS,.74,0.,METAL,8)
			curve([Vector3(.086*s,-.157,-.114),Vector3(.128*s,-.158,-.096)],[.004,.004],Color("141d2c"),.34,KNIT)
		var badge:=Vector3(.093,-.124,-.106)
		oval(badge,Vector3(.024,.029,.009),Color("edd084"),.78,0.,METAL,11)
		oval(badge+Vector3.FORWARD*.007,Vector3(.015,.017,.005),Color("193652"),.4,0.,METAL,11)
		oval(badge+Vector3.FORWARD*.012,Vector3(.009,.011,.003),Color("f9e6b4"),.78,0.,METAL,8)
		oval(Vector3(-.124,-.109,-.097),Vector3(.029,.032,.019),Color("141922"),.22,0.,LEATHER,10)
		for k in 4:
			curve([Vector3(-.139,-.119+k*.006,-.11),Vector3(-.111,-.119+k*.006,-.116)],[.002,.002],Color("666e78"),.36,METAL,5)
		curve([Vector3(-.13,-.118,-.085),Vector3(-.163,-.112,-.083),Vector3(-.165,-.066,-.043),Vector3(-.14,-.047,.04)],[.0035,.003,.003,.0035],STRAP,.26,LEATHER,6)
	return bake()
