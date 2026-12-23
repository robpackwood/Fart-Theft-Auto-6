extends RefCounted
# Embellishments on the torso share its seam positions and its bone
# weights. Sample the actual sections including the folds at the waist.
const Parts := preload("res://scripts/character_mesh.gd")
var cloth: Parts
var start: int
var rows: int
var count: int

func _init(surface: Parts, first: int, n: int, steps: int) -> void:
	cloth = surface
	start = first
	rows = n
	count = steps

func _section(row:int, lateral:float) -> Vector3:
	var origin := start+row*count
	var sign_z := -1 if lateral > 0.0 else 1
	var p := cloth.positions[origin]
	for j in range(1, count/4+1):
		var q := cloth.positions[origin+posmod(j*sign_z,count)]
		if absf(lateral) <= absf(q.z):
			return p.lerp(q,(lateral-p.z)/(q.z-p.z))
		p = q
	return p

func front(y:float, z:float, lift:=0.0) -> Vector3:
	var p := _section(2,z)
	for j in range(3,rows):
		var q := _section(j,z)
		if q.y>=y:
			var u := clampf((y-p.y)/maxf(.0001,q.y-p.y),0.,1.)
			return Vector3(lerpf(p.x,q.x,u)+lift,y,z)
		p = q
	return Vector3(p.x+lift,y,z)

# A closed, thin section with rolled edges. Each row gives height,
# inner and outer edge, then how far to lift it away from the body.
func panel(profile:Array, side:float, treatment:int, offset:=.0) -> void:
	var mark := cloth.positions.size()
	const n := 12
	for row in profile:
		var mid:float = (row[1]+row[2])*.5
		var width:float = (row[2]-row[1])*.5
		for i in n:
			var a := TAU*i/n
			var s := sin(a)
			var c := cos(a)
			var d := mid*side-width*s
			var depth := float(row[3])*(1.-s*s*.245) if c>0.01 else -.006
			if absf(c)<.01:depth = .0015
			cloth.positions.append(front(row[0],d,depth+offset))
			cloth.radial.append(Vector2(s,c))
	cloth._connect(mark,profile.size(),n,Color.WHITE,Vector2(treatment,0.0))

func fastener(y:float, z:float, depth:float, radius:float, id:int) -> void:
	cloth.oval(front(y,z,depth),Vector3(radius*.46,radius,radius),Color.WHITE,0.,0.,id,10)

# Press a cargo pocket into the outside of a thigh, including the wider
# section under the seat. Arc lengths follow the original trouser rows.
func _outside(row:int, column:float) -> Vector3:
	var i:=floori(column)
	var origin:=start+row*count
	var p:=cloth.positions[origin+posmod(i,count)]
	var q:=cloth.positions[origin+posmod(i+1,count)]
	return p.lerp(q,column-i)

# Follow the jacket all the way round the waist. The relative offset
# keeps the belt clear of the hem on both slim and heavy builds.
func band(profile:Array, treatment:int) -> void:
	var mark:=cloth.positions.size()
	for row in profile:
		var y:float=row[0]
		for k in count:
			var i:=start+2*count+k
			var p:=cloth.positions[i]
			for j in range(i+count,start+count*rows,count):
				var q:=cloth.positions[j]
				if q.y>=y:
					p=p.lerp(q,clampf((y-p.y)/maxf(.0001,q.y-p.y),.0,1.))
					break
				p=q
			var axis:=cloth.radial[i]
			cloth.positions.append(p+Vector3(axis.y,.0,-axis.x)*row[1])
			cloth.radial.append(axis)
	cloth._connect(mark,profile.size(),count,Color.WHITE,Vector2(treatment,.0))

func side_panel(profile:Array, side:float, treatment:int) -> void:
	var mark:=cloth.positions.size()
	const N:=16
	for section in profile:
		var y:float=section[0]
		for k in N:
			var a:=TAU*k/N
			var radial:=Vector2(sin(a),cos(a))
			var column:float=(.5+.25*side+radial.x*section[1]/TAU)*count
			var p:=_outside(rows-8,column)
			for j in range(rows-7,rows):
				var q:=_outside(j,column)
				if q.y>=y:
					p=p.lerp(q,clampf((y-p.y)/maxf(.0001,q.y-p.y),.0,1.))
					break
				p=q
			var depth:float=section[2]*(.68+.32*radial.y) if radial.y>.01 else -.005
			if absf(radial.y)<.01:depth=.001
			p.z+=side*depth
			cloth.positions.append(p)
			cloth.radial.append(radial)
	cloth._connect(mark,profile.size(),N,Color.WHITE,Vector2(treatment,.0))
