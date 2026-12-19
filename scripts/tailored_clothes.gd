extends "res://scripts/character_mesh.gd"

# Follow the grain around the cut of the garment. Use the same ring for both
# halves of the bend so there is no join across an elbow or a knee.
func garment(rows: Array, dye: Color, kind: int, side := 1.0, count := 32, wrinkle_scale := 1.0) -> void:
	var start := positions.size()
	var rings := 0
	var shades := PackedFloat32Array()
	var section: Array[Vector3] = []
	for r in rows:
		section.append(Vector3(r[1],r[2],r[3]))
	for i in section.size()-1:
		var dy: float = rows[i+1][0]-rows[i][0]
		var steps := maxi(1,ceili(dy / 0.008))
		for k in steps+(1 if i==section.size()-2 else 0):
			var t := float(k)/steps
			var profile := section[i].cubic_interpolate(section[i+1],section[maxi(0,i-1)],section[mini(section.size()-1,i+2)],t)
			var y: float = rows[i][0]+t*dy
			for j in count:
				var theta := j*TAU/count
				var ray := Vector2(sin(theta),cos(theta))
				var wrinkle := 0.0
				var bias := ray.x*side
				var lift := 0.0
				var depth := profile.z
				var front := maxf(0.0,-ray.y)
				var back := maxf(0.0,ray.y)
				if kind == JACKET:
					# Diagonal tension from the armhole to each pocket, small
					# broken ripples gathered just above the waistband.
					var seam := absf(ray.x)
					var hem := smoothstep(0.021,0.081,y)*(1.0-smoothstep(0.17,0.321,y))
					var draw := y+0.027*cos(3.0*theta+8.0*y)-0.036*seam
					wrinkle = hem*(0.0058*sin(72.0*draw)+0.0029*sin(131.0*draw+1.4*ray.x))
					var chest := smoothstep(0.17,0.32,y)*(1.0-smoothstep(0.37,0.50,y))
					wrinkle += 0.0052*sin(48.0*(y-0.21*seam)+0.33*ray.x)*chest*(0.16+0.84*seam)
					wrinkle *= 1.0-0.81*front*front*front*front
					lift = 0.009*sin(2.0*theta+1.1)*hem
				else:
					var sleeve := kind == STRIPE
					var joint := 0.289 if sleeve else 0.396
					var length := 0.50 if sleeve else 0.765
					var bending := 1.0-smoothstep(0.014,0.147,absf(y+joint))
					var bunched := 1.0-smoothstep(0.03,0.143,absf(y+length))
					var inside := front if sleeve else back
					var fold := y-0.025*sin(2.0*theta+side*0.8+11.0*y)-0.012*bias-0.008*ray.y
					var tension := smoothstep(-0.58,0.91,sin(3.0*theta+13.0*y+side))
					wrinkle = (0.12+bending*(0.43+0.65*inside)+bunched*0.69)*(0.0038*sin(81.0*fold+side)+0.0016*sin(147.0*fold))
					wrinkle *= 0.62+tension*0.65
					wrinkle += 0.0017*cos(5.0*theta+8.0*y)*(1.0-smoothstep(-0.13,0.036,y))
					wrinkle *= smoothstep(-length-0.002,-length+0.039,y)*(1.0-smoothstep(-0.093,0.036,y))
					if not sleeve:
						# Knee and quadriceps to the front, calf to the rear.
						depth -= 0.008*front*bending
						wrinkle += 0.003*bias*sin((y+0.06)*13.0)
					lift = 0.0045*bending*ray.x
				var shoulder := 0.0
				if kind == STRIPE:
					shoulder = smoothstep(-0.034,0.075,y)
					lift -= bias*.012*shoulder*minf(1.,profile.x/.064)
					wrinkle += 0.0023*sin(theta*4.0+24.0*y)*smoothstep(-0.18,-0.058,y)*(1.0-shoulder)
				wrinkle *= wrinkle_scale
				positions.append(Vector3((profile.x+wrinkle)*ray.x-side*0.012*shoulder,y+lift,(profile.y+wrinkle)*ray.y+depth))
				radial.append(Vector2(ray.x*side,ray.y))
				shades.append(clampf(1.0+wrinkle*15.4,0.82,1.12))
			rings += 1
	_connect(start,rings,count,dye,Vector2(kind,1))
	for i in shades.size():
		styles[start+i].y = shades[i]

# A continuous rolled edge from one side of the zip to the other.
# The inner face and the welt share their vertices at the fold. Distance
# along the edge keeps the stitches equally spaced around the back.
func track_collar(tint: Color) -> void:
	var base := [
		Vector3(.012,.383,-.143), Vector3(.041,.410,-.134),
		Vector3(.088,.445,-.109), Vector3(.111,.468,-.077),
		Vector3(.123,.491,-.047), Vector3(.129,.494,-.029),
		Vector3(.132,.495,-.008), Vector3(.129,.492,.03),
		Vector3(.115,.49,.071), Vector3(.07,.481,.094),
		Vector3(.0,.478,.10)]
	var edge := [
		Vector3(.001,.393,-.159), Vector3(.021,.422,-.157),
		Vector3(.054,.469,-.134), Vector3(.074,.508,-.114),
		Vector3(.084,.536,-.091), Vector3(.093,.554,-.066),
		Vector3(.105,.566,-.039), Vector3(.113,.575,.012),
		Vector3(.101,.584,.068), Vector3(.057,.591,.102),
		Vector3(0,.594,.112)]
	var rim := PackedVector3Array()
	var seam := PackedVector3Array()
	for i in edge.size()-1:
		for j in 5:
			var t := j/5.
			var before := maxi(0,i-1)
			var after := mini(edge.size()-1,i+2)
			rim.append(edge[i].cubic_interpolate(edge[i+1],edge[before],edge[after],t))
			seam.append(base[i].cubic_interpolate(base[i+1],base[before],base[after],t))
	rim.append(edge.back())
	seam.append(base.back())
	for i in range(rim.size()-2,-1,-1):
		rim.append(rim[i]*Vector3(-1,1,1))
		seam.append(seam[i]*Vector3(-1,1,1))
	var start := positions.size()
	var profile := [Vector2(.02,.0),Vector2(.10,.004),Vector2(.39,.009),
		Vector2(.68,.011),Vector2(.83,.008),Vector2(.93,.0048),
		Vector2(.985,.003),Vector2(1.,0.),Vector2(.986,-.003),
		Vector2(.94,-.005),Vector2(.80,-.005),Vector2(.42,-.004),
		Vector2(.10,-.003)]
	var travel := 0.
	for i in rim.size():
		var top := rim[i]
		if i>0: travel += top.distance_to(rim[i-1])
		var dir := rim[mini(i+1,rim.size()-1)]-rim[maxi(i-1,0)]
		var out := (top-seam[i]).cross(dir).normalized()
		var width := top.distance_to(seam[i])
		var strength := smoothstep(0.,.06,width)
		for p:Vector2 in profile:
			var arc := sin(PI*p.x)
			var ease := sin(54.*travel+2.*p.x)*.0017+.0008*sin(124.*travel)
			var depth := p.y+arc*ease+.0013*sin(travel*72.)*p.x
			positions.append(seam[i].lerp(top,p.x)+out*depth*(.35+.65*strength))
			radial.append(Vector2(travel,(1.-p.x)*width))
	_connect(start,rim.size(),profile.size(),tint,Vector2(16,0))
	for i in range(start,positions.size()):
		styles[i].y = 1. if (i-start)%profile.size()>7 else 0.

# Build the shoe lengthwise. Separate sections shape the heel, low arch,
# broad forefoot and upturned toe. Negative Z points forward.
# Rounded interlocking links and a recessed dial share the cuff mesh.
func timepiece() -> void:
	var brass := Color("f7c36f")
	var steel := Color("c3c9d4")
	var dark := Color("544136")
	var center := -.224
	shape([[-.234,.042,.044,.0],[-.234,.045,.048,.0],
		[-.214,.047,.05,.0],[-.214,.042,.044,.0]],dark,SOLID,.0,48)
	var count := 32
	for i in count:
		for row in range(-1,2):
			var theta := TAU*(i+(.5 if row==0 else 0.))/count
			var dy := row*.0079
			var radius := .046+dy*.104
			var span := .00496 if row==0 else .00312
			var start := positions.size()
			for k in 6:
				var lift := float([-.98,-.96,-.82,.82,.96,.98][k])*span
				var bevel := float([.001,.84,1.,1.,.84,.001][k])
				for j in 10:
					var u := TAU*j/10.
					var out := Vector2(sin(u),cos(u))
					var a := theta+.095*bevel*signf(out.x)*pow(absf(out.x),.53)
					var r := radius+.00224*bevel*signf(out.y)*pow(absf(out.y),.45)+lift*.1
					positions.append(Vector3(r*sin(a),center+dy+lift,(r+.003)*cos(a)))
					radial.append(out)
			_connect(start,6,10,brass if row==0 else steel,Vector2(18,1.))
	var mount := Transform3D(Basis(Vector3.BACK,PI*.5),Vector3(0,center,0))
	shape([[.043,.008,.008,.0],[.044,.017,.017,.0],
		[.046,.020,.020,.0],[.05,.021,.021,.0],[.054,.021,.021,.0],
		[.056,.020,.020,.0],[.056,.017,.017,.0]],steel,18,.0,48,mount)
	shape([[.054,.019,.019,.0],[.055,.021,.021,.0],
		[.0565,.0207,.0207,.0],[.058,.0191,.0191,.0],
		[.058,.0173,.0173,.0],[.0575,.0167,.0167,.0],
		[.055,.0161,.0161,.0]],brass,18,.0,56,mount)
	shape([[.055,.017,.017,.0],[.0568,.0169,.0169,.0],[.057,.00001,.00001,.0]],Color.WHITE,17,.0,48,mount)
	var stem := Transform3D(Basis(Vector3.RIGHT,PI),Vector3(-.05,center,0))
	shape([[.019,.0023,.0023,.0],[.021,.0031,.0031,.0],[.023,.0031,.0031,.0],
		[.0237,.0025,.0025,.0],[.0238,.0001,.0001,.0]],brass,18,.0,14,stem)

func sneaker(side: float, upper: Color, suede: Color, sole: Color, accent: Color) -> void:
	var rubber := Color("31263c")
	var eye := Color("ceb071")
	var cut := [
		[-0.207,0.00008,-0.074,-0.038],[-0.205,0.019,-0.074,-0.037],
		[-0.197,0.037,-0.076,-0.032],
		[-0.174,0.055,-0.084,-0.025],[-0.133,0.062,-0.09,-0.013],
		[-0.099,0.060,-0.09,-0.001],[-0.071,0.055,-0.087,0.018],
		[-0.036,0.051,-0.084,0.036],[-0.007,0.053,-0.088,0.039],
		[0.03,0.054,-0.09,0.026],[0.055,0.053,-0.09,0.02],
		[0.074,0.038,-0.087,0.006],[0.082,0.00008,-0.078,-0.031]]
	var n := 22
	for layer in 3:
		var start := positions.size()
		for row in cut:
			var z: float = row[0]
			var x: float = row[1]
			var bottom: float = row[2]
			var low := bottom+float([0.0,0.004,0.018][layer])
			var high: float = [bottom+0.009,bottom+0.028,row[3]][layer]
			for j in n:
				var a := TAU*j/n
				var dx := -sin(a)
				var dy := cos(a)
				var round_x := signf(dx)*pow(absf(dx),0.76)
				var round_y := signf(dy)*pow(absf(dy),0.67)
				var width := x*(0.992-0.081*(1.0+round_y) if layer==2 else 1.02)
				var instep := smoothstep(-0.196,-0.10,z)*(1.0-smoothstep(-0.10,0.0,z))
				positions.append(Vector3(width*round_x-0.004*side*instep,lerpf(low,high,0.5+0.5*round_y),z))
				radial.append(Vector2(dx,dy))
		var shade: Color = [rubber,sole,upper][layer]
		_connect(start,cut.size(),n,shade,Vector2(SOLE if layer<2 else 15,1.0))
	# Exposed suede panel, contrast binding and small heel loop.
	for edge: float in [-1,1]:
		var welt := []
		var widths := []
		for row in cut:
			var s: float = row[0]
			var instep := smoothstep(-0.196,-0.10,s)*(1.0-smoothstep(-0.10,0.0,s))
			welt.append(Vector3(edge*float(row[1])-0.004*side*instep,float(row[2])+0.017,s))
			widths.append(0.0021)
		sweep(welt,widths,suede,0.0,LEATHER,6)
		curve([Vector3(0.049*edge,-0.052,0.050),Vector3(0.055*edge,-0.036,0.028),
			Vector3(0.052*edge,-0.023,-0.015),Vector3(0.053*edge,-0.03,-0.064),
			Vector3(0.056*edge,-0.042,-0.094)],[0.006,0.005,0.006,0.004,0.001],accent,0.25,LEATHER)
		curve([Vector3(0.044*edge,-0.058,0.063),Vector3(0.053*edge,-0.029,0.044),
			Vector3(0.042*edge,0.014,0.019)],[0.005,0.009,0.006],suede,0.4,LEATHER)
	oval(Vector3(0,-0.018,0.073),Vector3(0.029,0.025,0.007),accent,0.33,0.0,LEATHER)
	curve([Vector3(0.0,0.0,0.069),Vector3(0,0.018,0.076),Vector3(0,0.032,0.064),Vector3(0,0.016,0.052)],
		[0.005,0.004,0.005,0.006],suede,0.0,KNIT)
	for i in 5:
		var z := -0.062-0.017*i
		var y := 0.025-0.0099*i
		for d: float in [-1,1]:
			var eyelet := Vector3(0.033*d,y-0.012,z)
			oval(eyelet,Vector3(0.005,0.003,0.005),eye,0,0,METAL,8)
			curve([eyelet,Vector3(0.019*d,y+0.0001,z-0.003),Vector3(-0.016*d,y-0.002,z-0.012),
				Vector3(-0.033*d,y-0.021,z-0.017)],[0.002,0.0028,0.0028,0.0015],sole,0.0,KNIT,7)
