extends "res://scripts/character_mesh.gd"

# Vehicle-space geometry. One draw includes mounts, diffusers, wraparound
# end caps, light cells and grille repeaters. UV2 maps each optical element.
const INK:=Color("181e27")
const STEEL:=Color("585f6a")
const RUBBER:=Color("14161a")
const ALLOY:=Color("a9b5bc")
const RED:=Color("e72935")
const BLUE:=Color("2166ec")
const BASE:=Vector3(0,1.524,.066)
const GRILLE:=[Vector3(.304,.539,-2.326),Vector3(.304,.536,-2.55),Vector3(.304,.395,-1.985)]

func _tile(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,style:=0.,side:=0.)->void:
	var n:=(b-a).cross(d-a).normalized()
	var start:=positions.size()
	for at:Vector3 in [a,b,c,d]:
		positions.append(at)
		normals.append(n)
		styles.append(Vector2(style,side))
		colors.append(tint)
	radial.append_array(PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))
	triangles.append_array(PackedInt32Array([start,start+2,start+1,start,start+3,start+2]))

func _box(at:Vector3,w:float,h:float,d:float,tint:Color,style:=0.) -> void:
	var x:=Vector3.RIGHT*w*.5
	var y:=Vector3.UP*h*.5
	var z:=Vector3.BACK*d*.5
	for i in 3:
		_tile(at-x-y+z,at+x-y+z,at+x+y+z,at-x+y+z,tint,style)
		_tile(at+x-y-z,at-x-y-z,at-x+y-z,at+x+y-z,tint,style)
		var temp:=x
		x=y
		y=z
		z=temp

func _cover(y:float,d:float,top:bool)->void:
	var left:=BASE+Vector3(-.478,y,0)
	var right:=BASE+Vector3(.478,y,0)
	var center:=Vector3.UP*y
	var z:=Vector3.BACK*d
	if top:_tile(left+z,right+z,right-z,left-z,STEEL,1.)
	else:_tile(right+z,left+z,left-z,right-z,RUBBER)
	for side:float in [-1.,1.]:
		var anchor:=BASE+center+Vector3.RIGHT*side*.478
		for i in 12:
			var a:=Vector3.BACK.rotated(Vector3.UP,PI*i/12.)*d
			var b:=Vector3.BACK.rotated(Vector3.UP,PI*(i+1)/12.)*d
			a.x*=side
			b.x*=side
			var first:=anchor+a
			var second:=anchor+b
			if (side>0.)==top:_tile(anchor,first,second,anchor+b*.001,STEEL,1.)
			else:_tile(anchor,second,first,anchor+a*.001,STEEL,1.)

func _capsule(y0:float,y1:float,d0:float,d1:float,tint:Color,style:float)->void:
	for side:float in [-1.,1.]:
		var x:=Vector3.RIGHT*side*.478
		var a:=BASE+Vector3(0,y0,side*d0)
		var b:=BASE+Vector3(0,y1,side*d1)
		_tile(a-x,a+x,b+x,b-x,tint,style)
		for i in 12:
			var u:=Vector3.BACK.rotated(Vector3.UP,PI*i/12.)*side
			var v:=Vector3.BACK.rotated(Vector3.UP,PI*(i+1)/12.)*side
			var lower:=BASE+Vector3.UP*y0+x
			var upper:=BASE+Vector3.UP*y1+x
			_tile(lower+u*d0,lower+v*d0,upper+v*d1,upper+u*d1,tint,style)

func _pod(at:Vector3,angle:float,side:float,size:Vector2,wide:=false)->void:
	var a:=Vector3.RIGHT.rotated(Vector3.UP,angle)*size.x*.5
	var b:=Vector3.UP*size.y*.5
	var z:=Vector3.BACK.rotated(Vector3.UP,angle)
	var face:=at+z*.004
	var x:=a*.93
	var y:=b*.85
	var tint:=RED if side<0 else BLUE
	_tile(at-a-b,at+a-b,at+a+b,at-a+b,INK,1.)
	_tile(at-a-b,at+a-b,face+x-y,face-x-y,ALLOY,1.)
	_tile(face-x+y,face+x+y,at+a+b,at-a+b,STEEL,1.)
	_tile(face-x-y,face+x-y,face+x+y,face-x+y,tint,3. if wide else 2.,side)

func build(id:int,offset:float)->ArrayMesh:
	_capsule(-.066,-.048,.079,.124,RUBBER,.0)
	_capsule(-.048,-.037,.124,.126,STEEL,1.)
	_capsule(-.037,.038,.116,.116,INK,1.)
	_capsule(.038,.048,.125,.125,INK,1.)
	_capsule(.048,.061,.125,.108,STEEL,1.)
	_cover(.061,.108,true)
	_cover(-.066,.079,false)
	for side:float in [-1.,1.]:
		# Two rubber feet follow each vehicle's roof crown.
		var foot:=BASE+Vector3(.452*side,-.088,.0)
		_box(foot,.109,.083,.133,RUBBER)
		_box(foot+Vector3.UP*.014,.163,.012,.149,STEEL,1.)
		for direction:float in [-1.,1.]:
			for j in 4:
				var point:=BASE+Vector3((.097+j*.108)*side,.0,.12*direction)
				_pod(point,0. if direction>0. else PI,side,Vector2(.106,.073),true)
			for j in 2:
				var angle:=side*((j+.5)*PI*.25)
				if direction<0.:angle=PI-angle
				var walk:=BASE+Vector3(.478*side,0,0)
				var cell:=walk+Vector3.BACK.rotated(Vector3.UP,angle)*.119
				_pod(cell,angle,side,Vector2(.095,.069))
			for x:float in [.126,.427]:
				oval(BASE+Vector3(x*side,.061,direction*.068),Vector3(.014,.004,.014),ALLOY,.0,.0,1,8)
		var nose:Vector3=GRILLE[id]
		nose.x*=side
		nose.y-=offset
		_box(nose,.155,.049,.042,INK)
		_pod(nose+Vector3.FORWARD*.022,PI,side,Vector2(.151,.043),true)
	return bake()
