extends "res://scripts/tailored_clothes.gd"

# Each leg is a continuous panel. Closed rings below the seat open into
# half rings at the inseam. The two edges meet at the pelvis even in stride.
const COUNT:=40
const OFFSET:=.092
const JOIN:=-.119

func cut(profile:Array,side:float,woman:bool,tint:Color)->ArrayMesh:
	garment(profile,tint,THIGH,side,COUNT,.58 if woman else .86)
	var rows:=positions.size()/COUNT
	var fitted:=PackedVector3Array()
	var grain:=PackedVector2Array()
	var dye:=PackedFloat32Array()
	for r in rows:
		var y:=positions[r*COUNT].y
		var flare:=1.-smoothstep(-.702,-.19,y)
		var calf:=sin(PI*clampf((-y-.398)/.344,.0,1.))
		var knee:float=exp(-pow((y+.409)/.055,2.))
		var thigh:=smoothstep(-.388,-.283,y)*(1.-smoothstep(-.268,-.133,y))
		var width:=.911-.209*flare-.047*calf if woman else 1.-.056*flare
		width-=.057*knee
		var depth:=.941*(1.-.156*flare) if woman else 1.02
		if woman:
			# Tuck the cuff into the boot lining, away from the flexing ankle.
			var lining:=smoothstep(-.674,-.587,y)
			width*=.28+.72*lining
			depth*=.28+.72*lining
		var open:=smoothstep(JOIN,-.039,y)
		var smooth_fit:=smoothstep(-.218,JOIN,y)
		# Expand the inner edge to the centre line, then wind around
		# the waist. A shallower cut at the front under the shirt.
		var extent:=lerpf(.184,.173 if woman else .183,open)
		var centre:=lerpf(OFFSET,.003,open)
		var radius:=extent-centre
		var arc:=acos(clampf(-centre/radius,-1.,1.))
		var front:=lerpf(.107 if woman else .112,.113 if woman else .13,open)
		var back:=lerpf(.114 if woman else .122,.127 if woman else .13,open)
		for j in COUNT+1:
			var col:=(j+(COUNT*3/4 if side>0. else COUNT/4))%COUNT
			var k:=r*COUNT+col
			var p:=positions[k]*Vector3(width,1.,depth)
			var t:=side*(2.*j/COUNT-1.)
			var a:=-arc*t
			var x:=centre+radius*cos(a)
			var z:=sin(a)*(front if a<.0 else back)
			if absf(t)==1.:
				x=.0
				if y<=JOIN:z=.0
			var seat:=Vector3(side*(x-OFFSET),p.y,z)
			p=p.lerp(seat,smooth_fit)
			# Round the outside quad into the patella. The calf is fuller on
			# the inside, with a longer straight run down the front of the shin.
			var ray:=radial[k]
			p.x+=side*(.0038*thigh-.0032*calf)
			p.z-=.0045*thigh*maxf(.0,-ray.y)
			p.z+=calf*(.004*maxf(.0,ray.y)-.002*ray.x)
			# Ease the fabric out from two diagonal tucks at the pockets.
			# Vanish at both borders to leave the animated centre seam intact.
			var wave:=p.y+.132+.037*ray.x+.008*sin(3.*a+side)
			var fold:float=exp(-pow(wave/.013,2.))-.71*exp(-pow((wave+.018)/.012,2.))
			fold+=.85*exp(-pow((wave-.051+.016*ray.x)/.012,2.))
			var pull:float=.0039*fold*smooth_fit*(1.-open)*(1.-pow(absf(t),4.))
			p.z+=pull*sin(a)
			fitted.append(p)
			grain.append(ray)
			dye.append(lerpf(styles[k].y,.986,smooth_fit)+pull*23.)
	positions=fitted
	radial=grain
	colors.resize(positions.size())
	normals.resize(positions.size())
	styles.resize(positions.size())
	triangles.clear()
	var stride:=COUNT+1
	for r in rows:
		for j in stride:
			var i:=r*stride+j
			var p:=positions[i]
			var along:=positions[mini(i+stride,positions.size()-stride+j)]-positions[maxi(i-stride,j)]
			var tangent:=positions[i+1 if j<COUNT else i-COUNT+1]-positions[i-1 if j>0 else i+COUNT-1]
			if p.y>JOIN and (j==0 or j==COUNT):
				tangent=positions[i+1 if j==0 else i-1]-p
				tangent.z=.0
				if j==COUNT:tangent=-tangent
			normals[i]=tangent.cross(along).normalized()
			colors[i]=tint
			styles[i]=Vector2(THIGH,dye[i])
			if j<COUNT and r<rows-1:
				triangles.append_array(PackedInt32Array([i,i+stride,i+1,i+1,i+stride,i+stride+1]))
	return bake()
