extends "res://scripts/tailored_clothes.gd"

# Dimensions in the driver's frame. Rake the top of the wheel towards the
# windshield. Both hands begin on the ellipse and rotate with the column.
const MOUNT := Vector3(-.434,1.023,-.301)
const HUB := Vector3(.0084,-.1045,-.454)
const GRIP := .392
const HEEL := .044
const TILT := -.362
const UP_RIM := Vector3(.0,.138*cos(TILT),.138*sin(TILT))
const ACROSS := Vector3(.15,0,0)
const TOWARD := Vector3(.0,-sin(TILT),cos(TILT))
const LINING := Color("241938")
const ROSE := Color("bd365d")
const TRIM := Color("f5e9ca")
const BRASS := Color("cd9c52")
const STRAP := Color("202533")

func _rim(s: float, a: float) -> Vector3:
	return HUB + s*ACROSS*cos(a) + UP_RIM*sin(a)

func _outside(s: float, a: float) -> Vector3:
	return (s*ACROSS*cos(a)+UP_RIM*sin(a)).normalized()

func wrist_point(s:float)->Vector3:
	var angle:=GRIP-HEEL/.157
	return _rim(s,angle)+_outside(s,angle)*.021+TOWARD*.077

# The elbow follows the intersection of the upper arm and forearm
# spheres. The pole is down and outboard so the arm clears the ribs.
static func joint(a:Vector3,w:Vector3,s:float)->Vector3:
	var d:=a.distance_to(w)
	var u:=(w-a)/d
	var ahead:=(.282*.282-.252*.252+d*d)/(2.*d)
	var pole:=Vector3(.454*s,-1.,.0).slide(u).normalized()
	return a+u*ahead+pole*sqrt(maxf(.0,.282*.282-ahead*ahead))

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
	var heel:=GRIP-HEEL/.157
	var tangent:=(UP_RIM*cos(heel)-s*ACROSS*sin(heel)).normalized() if driving else inside
	var across:=(forearm.cross(tangent)*s).normalized()
	var near:=across.cross(forearm)*s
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
			# A lower heel lets the radius meet the base of the palm.
			# Keep the curled fingers on the same section of the wheel.
			var a:=GRIP+(p.x-HEEL*(1.-smoothstep(-.026,.069,p.z)))/.157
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
		var blend:=smoothstep(-.027,.033,p.z)
		var joint_position:=wrist+near*p.x*.953+across*p.y*1.14+forearm*(p.z+.017)
		var joint_axis:=(near*n.x+across*n.y+forearm*n.z).normalized()
		positions.append(joint_position.lerp(at,blend))
		normals.append(joint_axis.lerp(axis,blend).normalized())
		styles.append(Vector2(PALM,tex[k].b))
		radial.append(Vector2(tex[k].r,tex[k].g))
		colors.append(Color(1.,1.,1.,tex[k].a))
	# Replace the last sweep row with the hand’s open edge. The shader
	# reads the same position on both sides of the seam while steering.
	if driving:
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
			# Ease the transition from the scanned relaxed forearm to
			# the rotated wrist. The final ring is shared exactly.
			for i in range(1,4):
				var idx:=end+j-i*rim.size()
				var target:=positions[hand_id]-forearm*(.51-styles[idx].y)
				var t:=.87*float(4-i)/3.
				positions[idx]=positions[idx].lerp(target,t)
				normals[idx]=normals[idx].lerp(normals[hand_id],t).normalized()
	for j in range(0,indices.size(),3):
		triangles.append(mapped[indices[j]])
		triangles.append(mapped[indices[j+(2 if s>0. else 1)]])
		triangles.append(mapped[indices[j+(1 if s>0. else 2)]])

const FITTED := preload("res://assets/detail/forearms.res")

func _fit(s:float,cut:String)->void:
	var layers:Array=FITTED.get_meta(cut+("_left" if s<.0 else "_right"))
	var offset:=positions.size()
	positions.append_array(layers[0])
	normals.append_array(layers[1])
	styles.append_array(layers[2])
	radial.append_array(layers[3])
	colors.append_array(layers[4])
	for k:int in layers[5]:triangles.append(offset+k)

func _arms(s:float,driving:bool)->void:
	var shoulder:=Vector3(s*.169,-.097,.008)
	if driving:
		var grip:=wrist_point(s)
		_fit(s,"jacket")
		_hand(s,grip,joint(shoulder,grip,s),true)
		return
	# The front passenger rests both hands on their thighs.
	var wrist:=Vector3(s*.129,-.308,-.218)
	var elbow:=Vector3(s*.207,-.33,-.018)
	var dart:=wrist-elbow
	var out:=Vector3(s*.012,0.,0.)
	var cuff:=wrist-dart*.105
	curve([shoulder+Vector3(-s*.066,-.021,0),shoulder,shoulder.lerp(elbow,.34)+out,shoulder.lerp(elbow,.7),
		shoulder.lerp(elbow,.9),elbow,elbow+dart*.17,elbow+dart*.36,elbow+dart*.61,elbow+dart*.73,cuff],
		[.075,.079,.072,.066,.057,.062,.057,.059,.05,.052,.042],Color.WHITE,.95,STRIPE,16)
	curve([cuff-dart*.059,cuff,wrist,wrist+dart*.015],[.041,.042,.035,.023],LINING,.54,KNIT,16)
	_hand(s,wrist,elbow,false)

# The playable T-shirts use their walking torso and artwork in the
# cabin. The bent arm now uses the same underlying Blender sculpt.
func short_sleeves(woman:bool)->ArrayMesh:
	for s:float in [-1.,1.]:
		var wrist:=wrist_point(s)
		var shoulder:=Vector3(s*(.148 if woman else .169),-.097,.008)
		var elbow:=joint(shoulder,wrist,s)
		var dart:=wrist-elbow
		_fit(s,"singer" if woman else "finger")
		_hand(s,wrist,elbow,true,true)
		_jewelry(s,woman,wrist,dart.normalized())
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

# The bracelets and watch follow the rigid end of the hand, keeping
# the dial in the same orientation relative to the strap in a turn.
func _jewelry(s:float,woman:bool,wrist:Vector3,along:Vector3)->void:
	if woman or s>0.:
		var count:=1 if woman and s<0. else 3
		for i in count:
			var r:=(.031 if woman else .033)+i*.0011
			var mid:=wrist-along*(.032+.012*i)
			var width:=.0033 if woman else .0042
			var gold:=i==1 or woman and s<0.
			sweep([mid-along*(width+.001),mid-along*width,mid-along*(width-.001),
				mid+along*(width-.001),mid+along*width,mid+along*(width+.001)],
				[r-.006,r-.001,r,r,r-.001,r-.006],
				Color("ebbd7a") if gold else (BRASS if woman else STRAP),1.,METAL if woman or gold else LEATHER,32)
		return
	var band:=wrist-along*.042
	var outside:=(Vector3.LEFT+Vector3.UP*.43).slide(along).normalized()
	sweep([band-along*.016,band-along*.014,band+along*.014,band+along*.016],
		[.030,.035,.035,.03],STRAP,1.,LEATHER,36)
	var dial:=band+outside*.042
	sweep([band+outside*.028,dial-outside*.009,dial-outside*.002,dial,dial-outside*.001],
		[.017,.022,.022,.021,.018],Color("aeb9bf"),1.,METAL,40)
	var start:=positions.size()
	sweep([dial-outside*.003,dial-outside*.0007,dial],[.019,.019,.00001],STRAP,1.,LENS,40)
	for k in range(start,positions.size()):
		var v:=(positions[k]-dial)/.019
		radial[k]=Vector2(v.dot(along),v.dot(outside.cross(along)))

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
		_arms(s,driving)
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
