extends RefCounted
# A coach line is sampled in metres from nose to tail. Glass, reveals,
# fenders, shut lines and trim follow the same curve at both detail levels.
enum { PAINT, GLASS, INLAY, LAMP, TAIL }
const BLACK:=Color("101523")
const GRILLE:=Color("080b11")
const CARBON:=Color("242833")
const POLISHED:=Color("b6c2ca")
const PLASTIC:=Color("363d48")
const SMOKE:=Color("1b2233")
const CHROME:=Color("687184")
const RED:=Color("ae1d2a")
const LED:=Color(1.,0.,0.)
const BULB:=Color(0.,1.,0.)
const REVERSE:=Color(0.,0.,1.)
const Sports:=[1,2]
const Tall:=[5,6,7,9]
const Square:=[6,7,9]

var id:int
var ratio:float
var detailed:bool
var sport:bool
var tall:bool
var square:bool
var length_front:float
var length_back:float
var axle:float
var radius:float
var width:float
var base_y:float
var roof_y:float
var lip:float
var space:float
var start:float
var end:float
var header:float
var tail:float
var sill:float
var surfaces:Array[SurfaceTool]=[]
var region:=0

func make(variant:int,size:float,near:bool)->ArrayMesh:
	form(variant,size,near)
	var result:=ArrayMesh.new()
	for draw:SurfaceTool in surfaces:
		draw.index()
		draw.generate_normals()
		draw.commit(result)
	result.set_meta("roll_envelope",Vector4(width,roof_y,radius,maxf(absf(header),absf(tail))*ratio))
	return result

# The Blender toolchain takes the same profiles used for street traffic.
func form(variant:int,size:float,near:bool)->void:
	surfaces.clear()
	id=variant
	ratio=size
	detailed=near
	sport=id in Sports
	tall=id in Tall
	square=id in Square
	length_front=2.274*ratio
	length_back=2.28*ratio-(.21 if id==6 else 0.)
	axle=1.318*ratio
	radius=.399 if id in [6,9] else (.376 if tall else .332)
	width=[.958,.983,.993,0.,0.,.992,1.,1.02,.938,1.037][id]
	base_y=[.898,.773,.794,0.,0.,1.035,1.187,1.142,.991,1.219][id]
	roof_y=[1.437,1.243,1.219,0.,0.,1.638,1.901,1.786,1.53,1.87][id]
	lip=[.708,.581,.55,0.,0.,.842,1.148,1.008,.811,1.114][id]
	space=[.79,.761,.747,0.,0.,.841,.892,.88,.812,.897][id]
	start=[-1.16,-.985,-1.132,0.,0.,-1.19,-.984,-1.23,-1.155,-1.151][id]
	end=[1.68,1.481,1.316,0.,0.,2.13,2.157,2.398,2.048,.904][id]
	header=[-.48,-.32,-.447,0.,0.,-.47,-.642,-.651,-.519,-.604][id]
	tail=[.59,.483,.52,0.,0.,.925,1.934,1.913,1.417,.724][id]
	sill=.238 if square else (.202 if tall else (.111 if sport else .152))
	for i in 5:
		var draw:=SurfaceTool.new()
		draw.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces.append(draw)
	_skin()
	_canopy()
	_ends()
	_features()

# Retain the chassis coordinate system used by damage and paint shaders.
static func _local(p:Vector3)->Vector3:return Vector3(p.z/.94,p.y/.94,-p.x/1.065)

func _quad(mat:int,a:Vector3,b:Vector3,c:Vector3,d:Vector3,face:Vector3,tint:=Color.WHITE)->void:
	var tool:=surfaces[mat]
	tool.set_color(tint)
	tool.set_smooth_group(region)
	var A:=_local(a)
	var B:=_local(b)
	var C:=_local(c)
	var D:=_local(d)
	if (c-a).cross(d-b).dot(face)>0.:
		var swap:=B
		B=D
		D=swap
	if (B-A).cross(C-A).length_squared()>1e-16:
		tool.add_vertex(A)
		tool.add_vertex(B)
		tool.add_vertex(C)
	if (C-A).cross(D-A).length_squared()>1e-16:
		tool.add_vertex(A)
		tool.add_vertex(C)
		tool.add_vertex(D)

func _box(center:Vector3,size:Vector3,tint:Color,mat:=INLAY,basis:=Basis.IDENTITY)->void:
	var half:=size*.5
	for i in 3:
		var normal:=basis[i]
		var x:=basis[(i+1)%3]*half[(i+1)%3]
		var y:=basis[(i+2)%3]*half[(i+2)%3]
		region+=1
		for sign_dir:float in [-1.,1.]:
			var p:=center+normal*(half[i]*sign_dir)
			_quad(mat,p-x-y,p+x-y,p+x+y,p-x+y,normal*sign_dir,tint)

func _strut(a:Vector3,b:Vector3,w:float,h:float,tint:Color,mat:=INLAY)->void:
	var x:=(b-a).normalized()
	if x.length_squared()<.5:return
	var z:=x.cross(Vector3.UP if absf(x.y)<.987 else Vector3.BACK).normalized()
	_box((a+b)*.5,Vector3(a.distance_to(b)+.004,h,w),tint,mat,Basis(x,z.cross(x),z))

func _bulge(z:float)->float:
	var t:=(absf(z)-axle)/(.535 if sport else .61)
	return exp(-t*t)

func _width(z:float)->float:
	var nose:=1.-smoothstep(-length_front,-length_front+.43,z)
	var boot:=smoothstep(length_back-.48,length_back,z)
	return width+(.049 if sport else .026)*_bulge(z)-(.112 if sport else .08)*nose-.05*boot

func _belt(z:float)->float:
	var hood:=1.-smoothstep(-length_front,start+.22,z)
	var back:=smoothstep(.0,length_back-.16,z)
	return base_y+(lip-base_y)*hood+(.084 if sport else .066)*back

func _arch(z:float)->float:
	var r:=radius+(.068 if tall else .049)
	var d:=absf(absf(z)-axle)
	if d<=r:return radius+sqrt(maxf(0.,r*r-d*d))
	return lerpf(radius,sill,smoothstep(r,r+.066,d))

func _shoulder(z:float)->float:
	return maxf(_arch(z)+.038,_belt(z)-.048+(.099 if sport else .053)*_bulge(z)+(.034 if id==2 and z>.0 else 0.)*smoothstep(0.,.6,z))

func _span(z:float)->float:
	return minf(space,_width(z)-.071)

func _round(x:float,z:float)->float:
	var dir:=signf(z)
	var edge:=length_back if z>0. else length_front
	var u:=absf(x)/_width(z)
	var arc:=(.089 if square else .161)*pow(u,3.)+.035*pow(u,8.)
	return z-dir*arc*smoothstep(edge-.54,edge,absf(z))

# Pull the chin and tail up under the car. The corners ease from this
# profile back to the unmodified arch over the length of the bumper.
func _bumper(dir:float,y:float)->float:
	var top:=lip if dir<0. else _belt(length_back)
	var h:=clampf((y-sill)/(top-sill),0.,1.)
	var lift:=.174 if id in [6,9] else (.059 if sport else .116)
	var ledge:=.066 if square else .037
	return -lift*pow(1.-h,4.)+ledge*exp(-pow((h-.394)*6.,2.))-.025*smoothstep(.82,.994,h)

func _edge(x:float,y:float,z:float)->float:
	var edge:=length_back if z>0. else length_front
	return _round(x,z)+signf(z)*_bumper(signf(z),y)*smoothstep(edge-.338,edge,absf(z))

func _side(s:float,z:float,u:float)->Vector3:
	var low:=_arch(z)
	var high:=_shoulder(z)
	var y:=lerpf(low,high,u)
	var flare:=.013+.025*sin(PI*u)
	var under:=.074*(1.-smoothstep(.0,.37,u))*(1.-smoothstep(.19,.49,low))
	var fold:=.016*exp(-pow(absf(u-.53)*6.,2.))
	var pocket:=0.
	if id==2:pocket=.115*smoothstep(-.78,.6,z)*(1.-smoothstep(.61,.81,z))*sin(PI*u)
	var x:=s*(_width(z)-under+flare-fold-pocket)
	return Vector3(x,y,_edge(x,y,z))

func _lid(s:float,z:float,u:float)->Vector3:
	var x:=s*_span(z)*u
	var y:=_belt(z)+.033*(1.-u*u)
	var ridge:=exp(-pow(absf(u-.72)*8.,2.))
	y+=.023*ridge*(1.-smoothstep(start-.22,start,z))
	return Vector3(x,y,_edge(x,y,z))

func _rim(s:float,z:float,u:float)->Vector3:
	var edge:=_side(s,z,1.)
	var inner:=_lid(s,z,1.)
	var p:=inner.lerp(edge,sin(u*PI*.5))
	p.y=lerpf(inner.y,edge.y,1.-cos(u*PI*.5))+sin(u*PI)*(.026+.02*_bulge(z))
	return p

func _intervals()->PackedFloat32Array:
	var line:=[-length_front,start,0.,end,length_back]
	for dir:float in [-1.,1.]:
		var r:=radius+(.068 if tall else .049)
		var n:=24 if detailed else 8
		for i in n+1:line.append(dir*axle+r*cos(float(i)*PI/n))
		for v:float in [-1.,1.]:
			line.append(dir*axle+v*(r+.035))
			line.append(dir*axle+v*(r+.067))
		var limit:=length_back if dir>0 else length_front
		var steps:=22 if detailed else 6
		for j in range(1,steps):
			var z:=dir*limit*j/steps
			if absf(absf(z)-axle)>r+.081:line.append(z)
	line.sort()
	var result:=PackedFloat32Array()
	for v:float in line:
		if v>=-length_front and v<=length_back and (result.is_empty() or v>result[-1]+.0005):result.append(v)
	return result

func _skin()->void:
	var stations:=_intervals()
	for s:float in [-1.,1.]:
		var normal:=Vector3.RIGHT*s
		var ns:=10 if detailed else 3
		var nr:=6 if detailed else 2
		var nt:=10 if detailed else 3
		region+=1
		var main:=region
		for i in stations.size()-1:
			var a:=stations[i]
			var b:=stations[i+1]
			region=main
			for j in ns:
				var u:=float(j)/ns
				var v:=float(j+1)/ns
				_quad(PAINT,_side(s,a,u),_side(s,b,u),_side(s,b,v),_side(s,a,v),normal)
			for j in nr:
				var u:=float(j)/nr
				var v:=float(j+1)/nr
				_quad(PAINT,_rim(s,a,u),_rim(s,b,u),_rim(s,b,v),_rim(s,a,v),normal+Vector3.UP)
			var outside:=b<start+.0005 or a>end-.0005
			for j in nt if outside else 1:
				var u:=float(j)/nt if outside else 0.
				var v:=float(j+1)/nt if outside else 1.
				var drop:=Vector3.DOWN*(.0 if outside else base_y-.39)
				_quad(PAINT if outside else INLAY,_lid(s,a,u)+drop,_lid(s,b,u)+drop,_lid(s,b,v)+drop,_lid(s,a,v)+drop,Vector3.UP,Color.WHITE if outside else BLACK)
			region=main+1
			var la:=_side(s,a,0.)
			var lb:=_side(s,b,0.)
			var backing:=normal*.307
			_quad(INLAY,la,lb,lb-backing,la-backing,Vector3.DOWN+normal*.1,GRILLE)
			if maxf(la.y,lb.y)>sill+.01:
				_quad(INLAY,la-backing,lb-backing,Vector3(lb.x,sill,lb.z)-backing,Vector3(la.x,sill,la.z)-backing,normal,GRILLE)
				var lift:=.048 if tall else .018
				_quad(INLAY,la+normal*.003,lb+normal*.003,_side(s,b,lift)+normal*.004,_side(s,a,lift)+normal*.004,normal,CARBON if tall else BLACK)
		region+=3
	_box(Vector3(0,sill+.014,.015),Vector3(1.5,.06,(length_front+length_back)-.42),GRILLE)

# A curved greenhouse. Both lateral window edges share endpoints on the
# windshield and the rear hatch. Their rake and belt height vary by family.
func _cap(z:float)->float:
	if z<header:
		var u:=clampf((z-start)/(header-start),0.,1.)
		return u*(1.+.28*(1.-u))
	if z>tail:
		var u:=clampf((end-z)/(end-tail),0.,1.)
		return u*(1.+(.3 if square else .11)*(1.-u))
	return 1.

func _crown(s:float,z:float,u:float)->Vector3:
	var base:=_lid(s,z,u)
	var h:=_cap(z)
	var tuck:=.102 if square else (.193 if sport else .161)
	var v:=(z-header)/(tail-header)
	var camber:=maxf(.0,1.-pow(absf(2.*v-1.),2.))
	var roof:=roof_y-.049+.049*camber-.042*u*u
	base.x-=u*s*tuck*h
	base.y=lerpf(base.y,roof,h)
	base.z+=(1.-u*u)*h*.046*clampf(2.*v-1.,-1.,1.)
	return base

func _pane(s:float,z:float,t:float)->Vector3:
	var point:=_lid(s,z,1.).lerp(_crown(s,z,1.),t)
	point.x+=s*.017*_cap(z)*sin(t*PI)
	return point

func _canopy()->void:
	var bounds:=[start,header,tail,end]
	var frame:=.105 if square else .092
	var post:=.42 if sport else .126
	var quarter:=lerpf(tail,end,.59 if sport else .72)
	var points:=[start,start+.045,header-.055,header,post-.039,post+.034,tail,tail+.046,quarter,end-.062,end]
	if tall and id!=9:points.append_array([1.132,1.199])
	for i in 3:
		var steps:=11 if detailed else 3
		for j in range(1,steps):
			points.append(lerpf(bounds[i],bounds[i+1],float(j)/steps))
	points.sort()
	for s:float in [-1.,1.]:
		var side:=Vector3.RIGHT*s
		var slices:=10 if detailed else 3
		region+=1
		var primary:=region
		for i in points.size()-1:
			var a:float=points[i]
			var b:float=points[i+1]
			if absf(a-b)<.00001:continue
			var mid:=(a+b)*.5
			var windshield:=mid<header-.055
			var rear:=mid>tail+.046
			var pillar:=mid<start+.045 or mid>end-.062 or (mid>=tail and not rear)
			var glass_roof:bool=id in [5,7,8]
			var surface:=GLASS if (windshield or rear) and not pillar else PAINT
			region=primary+(1 if windshield else (2 if rear else 3))
			for j in slices:
				var u:=float(j)/slices
				var v:=float(j+1)/slices
				var axis:=Vector3.UP
				if windshield:axis+=Vector3.FORWARD
				if rear:axis+=Vector3.BACK
				var mat:=INLAY if glass_roof and surface==PAINT and mid>=header and mid<tail and v<.999 else surface
				_quad(mat,_crown(s,a,u),_crown(s,a,v),_crown(s,b,v),_crown(s,b,u),axis,SMOKE if mat==INLAY else Color.WHITE)
			region=primary+4
			var pillar_width:=.069 if square else frame
			var rear_pillar:bool=mid>=quarter and not square
			var deck:bool=mid>end-.116 and square
			var b_post:bool=(mid>=post-.039 and mid<=post+.034) or (tall and mid>1.13 and mid<1.2)
			var span:=[.0,.051,.48,1.-pillar_width,1.] if detailed else [.0,.094,1.-pillar_width,1.]
			for j in span.size()-1:
				var low:float=span[j]
				var high:float=span[j+1]
				var kind:=GLASS
				if b_post or low<.01:kind=INLAY
				if mid<start+.045 or rear_pillar or deck or high>.99:kind=PAINT
				if high>.99 and id in [6,7,8]:kind=INLAY
				_quad(kind,_pane(s,a,low),_pane(s,b,low),_pane(s,b,high),_pane(s,a,high),side,BLACK if kind==INLAY else Color.WHITE)
			if detailed:
				_strut(_pane(s,a,.048)+side*.008,_pane(s,b,.048)+side*.008,.014,.014,CHROME if id in [0,5,7] else BLACK)
				_strut(_crown(s,a,1.)+side*.001,_crown(s,b,1.)+side*.001,.022,.022,BLACK if id in [5,7,8] else CARBON)
		region+=6
		_mirror(s)
		_doors(s,post)

# Put the entire housing aft of the sloping edge of the opening.
# A mirror crossing that edge gets sliced when the front door moves.
func mirror_center(s:float)->Vector3:
	var hinge:=-(axle-radius-.11)
	var rake:=lerpf(hinge,header+.049,.163/(roof_y-.108-base_y))
	return Vector3(s*(width+.055),base_y+.088,maxf(start+.366,rake+.105))

func _mirror(s:float)->void:
	var at:=mirror_center(s)
	var root:=_pane(s,at.z-.041,.116)
	_strut(root,at-Vector3.UP*.045,.055,.037,BLACK)
	var n:=14 if detailed else 6
	for i in n:
		var a:=TAU*i/n
		var b:=TAU*(i+1)/n
		var r:=Vector3(.136*cos(a),.062*sin(a),.0)
		var v:=Vector3(.136*cos(b),.062*sin(b),.0)
		var bulb:=at+Vector3.FORWARD*.055
		var back:=at+Vector3.BACK*.052
		var mat:=PAINT if r.y>=0. else INLAY
		_quad(mat,bulb+r*.78,bulb+v*.78,back+v,back+r,r+v,BLACK if mat==INLAY else Color.WHITE)
		_quad(mat,bulb+r*.78,bulb+v*.78,bulb+Vector3.FORWARD*.02,bulb+Vector3.FORWARD*.02,Vector3.FORWARD,BLACK if mat==INLAY else Color.WHITE)
		_quad(INLAY,back+r,back+v,back+v*.82,back+r*.82,Vector3.BACK,GRILLE)
		_quad(INLAY,back+r*.83,back+v*.83,back,back,Vector3.BACK,POLISHED)
	if detailed:_strut(at+Vector3(s*.025,.002,-.08),at+Vector3(s*.113,.002,-.035),.016,.01,CHROME)

func _doors(s:float,post:float)->void:
	var dark:=CARBON if tall else BLACK
	var last:=axle-radius-.11
	var first:=-last
	var normal:=Vector3.RIGHT*s
	if detailed:
		var zlist:=[first,post,last+.08] if not sport else [first,post]
		for cut:float in zlist:
			var prev:=Vector3.ZERO
			for i in 13:
				var u:=float(i)/12.
				var z:=cut+.065*(u-.5)-.105*signf(cut)*pow(1.-u,5.)
				if cut>post:z+=.226*smoothstep(.0,1.,u)
				var p:=_side(s,z,lerpf(.15,.987,u))+normal*.004
				if i>0:_strut(prev,p,.009,.009,GRILLE)
				prev=p
		for cut:float in [post-.146] if sport else [post-.151,last+.038]:
			var handle:=_side(s,cut,.761)+normal*.008
			_box(handle,Vector3(.016,.04,.184),GRILLE)
			_box(handle+normal*.01,Vector3(.013,.021,.153),CHROME if not sport else BLACK)
		for i in 21:
			var a:=lerpf(first,last,i/21.)
			var b:=lerpf(first,last,(i+1)/21.)
			_strut(_side(s,a,.16),_side(s,b,.16),.012,.011,BLACK)
	var height:=.109 if tall else .068
	_box(Vector3(s*(width-.049),sill+.022,0),Vector3(.196,height,last*2.+.06),dark)
	_box(Vector3(s*(width+.047),sill+.046,0),Vector3(.016,.009,last*1.94),CHROME if tall else BLACK)

func _face(dir:float,x:float,y:float,push:=0.)->Vector3:
	var z:=length_back if dir>0. else -length_front
	return Vector3(x,y,_edge(x,y,z)+dir*push)

# Ribbons follow the corner radius, including the turn signals on the
# returns. Width at the tip and the root are independent.
func _band(dir:float,x:float,x2:float,y:float,y2:float,h:float,h2:float,tint:Color,push:=.008,mat:=INLAY)->void:
	var segments:=maxi(1,ceili(absf(x-x2)*(17. if detailed else 8.)))
	var rows:=maxi(1,ceili(maxf(h,h2)*(18. if detailed else 9.)))
	region+=1
	for i in segments:
		var u:=float(i)/segments
		var v:=float(i+1)/segments
		var a:=lerpf(x,x2,u)
		var b:=lerpf(x,x2,v)
		for j in rows:
			var low:=float(j)/rows-.5
			var high:=float(j+1)/rows-.5
			var ha:=lerpf(h,h2,u)
			var hb:=lerpf(h,h2,v)
			var ya:=lerpf(y,y2,u)
			var yb:=lerpf(y,y2,v)
			_quad(mat,_face(dir,a,ya+low*ha,push),_face(dir,b,yb+low*hb,push),_face(dir,b,yb+high*hb,push),_face(dir,a,ya+high*ha,push),Vector3.BACK*dir,tint)

func _disc(dir:float,x:float,y:float,outer:float,inner:float,tint:Color,push:float,mat:=INLAY)->void:
	region+=1
	var count:=30 if detailed else 12
	for j in count:
		var a:=Vector2.from_angle(TAU*j/count)
		var b:=Vector2.from_angle(TAU*(j+1)/count)
		_quad(mat,_face(dir,x+a.x*outer,y+a.y*outer,push),_face(dir,x+b.x*outer,y+b.y*outer,push),_face(dir,x+b.x*inner,y+b.y*inner,push),_face(dir,x+a.x*inner,y+a.y*inner,push),Vector3.BACK*dir,tint)

func _ends()->void:
	# Fill to the exact hood and shoulder vertices, avoiding seams between
	# the rounded front and the side skins on very low cars.
	for dir:float in [-1.,1.]:
		var z:=length_back if dir>0. else -length_front
		var ns:=10 if detailed else 3
		var nr:=6 if detailed else 2
		var nt:=10 if detailed else 3
		var outward:=Vector3.BACK*dir
		region+=1
		for s:float in [-1.,1.]:
			for i in nt+nr:
				var j:=i-nt
				var a:=_lid(s,z,float(i)/nt) if j<0 else _rim(s,z,float(j)/nr)
				var b:=_lid(s,z,float(i+1)/nt) if j<0 else _rim(s,z,float(j+1)/nr)
				var t:=_side(s,z,0.)
				var va:=float(i)/(nt+nr)
				var vb:=float(i+1)/(nt+nr)
				var lo:=_face(dir,t.x*va,sill)
				var hi:=_face(dir,t.x*vb,sill)
				# Preserve the curve across the fascia. The last vertical
				# column shares the tessellation of the fender.
				for k in ns:
					var u:=float(k)/ns
					var v:=float(k+1)/ns
					var c:=lo.lerp(a,u)
					var d:=lo.lerp(a,v)
					var e:=hi.lerp(b,u)
					var f:=hi.lerp(b,v)
					_quad(PAINT,_face(dir,c.x,c.y),_side(s,z,u) if j==nr-1 else _face(dir,e.x,e.y),
						_side(s,z,v) if j==nr-1 else (_face(dir,f.x,f.y) if k<ns-1 else b),
						_face(dir,d.x,d.y) if k<ns-1 else a,outward)
		_band(dir,-.856,.856,sill+.036,sill+.036,.077,.077,BLACK,.012)
		if dir<0.:_nose()
		else:_rear()
		# Inlaid windmill badge with a polished edge.
		if detailed and id not in [6,8]:
			var h:=lip-.117 if dir<0. else _belt(z)-.073
			_disc(dir,0.,h,.043,.0,SMOKE,.029)
			_disc(dir,0.,h,.043,.037,POLISHED,.031)
			_band(dir,-.033,.033,h-.018,h+.018,.01,.01,POLISHED,.033)

func _nose()->void:
	var x:=width-(.143 if sport else .113)
	var lamp:=lip-(.136 if square else .084)
	var cold:bool=id in [5,7,8]
	var base:=sill+.094
	var crown:=lip-(.35 if square else .158)
	var grille_width:=.53 if square else .49
	if cold:crown=lerpf(base,crown,.49)
	if id==2:grille_width=.326
	var gap:=crown-base
	var y:=(base+crown)*.5
	for s:float in [-1.,1.]:
		var w:=grille_width*s
		var outside:=x*s
		_band(-1.,0.,w,y,y+.018,gap,gap*(.94 if square else .64),GRILLE)
		_band(-1.,0.,w,base-.01,base+.028,.024,.025,CHROME if tall else CARBON,.016)
		if detailed:
			# Recess the grille behind a narrow brushed surround. Follow the
			# shaped nose so the trim deforms with the hood and bumper.
			var shoulder := gap*(.94 if square else .64)
			_band(-1.,0.,w,crown,y+.018+shoulder*.5,.012,.012,CHROME,.024)
			_band(-1.,w,w+.015*s,y+.018,y+.018,shoulder+.013,shoulder,POLISHED,.021)
			_band(-1.,0.,w,y-gap*.5,y+.018-shoulder*.5,.015,.015,PLASTIC,.024)
			var fins:=7 if tall else 4
			for j in fins:
				var t:=(j+1.)/(fins+1.)
				var p:=gap*(t-.5)
				_band(-1.,0.,w*.958,y+p,y+p*(.94 if square else .64)+.019,.012,.011,PLASTIC,.017)
			for j in 4:
				var a:=w*(j+.5)*.22
				_band(-1.,a,a+s*.016,y,y+.001,gap*.86,gap*.86,BLACK,.018)
		if square and id!=7:
			_band(-1.,0.,s*.52,lamp-.071,lamp-.071,.332,.332,BLACK)
			for j in (13 if detailed else 4):
				var a:=s*(j+.31)*(.51/(13 if detailed else 4))
				_band(-1.,a,a+s*.013,lamp-.075,lamp-.075,.306,.306,PLASTIC,.015)
			_band(-1.,0.,s*.523,lamp+.093,lamp+.093,.024,.024,POLISHED,.016)
			_band(-1.,0.,s*.523,lamp-.238,lamp-.238,.025,.025,CHROME,.016)
		elif not cold and id!=2:
			_band(-1.,0.,s*.419,lamp-.029,lamp,.089,.053,BLACK,.009)
			_band(-1.,0.,s*.419,lamp-.058,lamp-.015,.013,.01,POLISHED,.018)
		var duct:=lamp-.234
		if square:duct=sill+.226
		_band(-1.,s*(.553 if id!=2 else .439),outside,duct-.031,duct,.115,.20 if not sport else .137,CARBON,.009)
		_band(-1.,s*(.565 if id!=2 else .465),outside*.986,duct-.037,duct-.001,.082,.154 if not sport else .11,GRILLE,.015)
		if detailed:
			for j in 3:
				var h:=float(j-1)*.025
				_band(-1.,s*(.58 if id!=2 else .49),outside*.96,duct-.035+h,duct+h*1.45,.009,.011,CHROME if id==0 else PLASTIC,.022)
		_signature(s,x,lamp)

func _signature(s:float,x:float,y:float)->void:
	var outside:=x*s
	if id==6:
		var cx:=.694*s
		y-=.058
		_band(-1.,.54*s,outside,y,y,.332,.332,BLACK)
		_disc(-1.,cx,y,.147,0.,CHROME,.019)
		_disc(-1.,cx,y,.132,0.,GRILLE,.026)
		_disc(-1.,cx,y,.117,.092,LED,.031,LAMP)
		_disc(-1.,cx,y,.064,.0,BULB,.032,LAMP)
		_band(-1.,.795*s,outside,y,y,.026,.026,LED,.037,LAMP)
		return
	if id in [7,9]:
		_band(-1.,s*.556,outside,y-.061,y-.061,.329,.329,SMOKE,.01)
		_band(-1.,s*.568,outside*.99,y-.061,y-.061,.313,.313,GRILLE,.018)
		for j in 2:
			var h:=y-.011-j*.124
			_band(-1.,s*.608,s*.747,h,h,.072,.072,CHROME,.023)
			_band(-1.,s*.625,s*.735,h,h,.05,.05,BULB,.028,LAMP)
		_band(-1.,0. if id==7 else s*.559,outside*.976,y+.061,y+.061,.021,.027,LED,.028,LAMP)
		_band(-1.,outside*.91,outside*.974,y-.055,y-.055,.246,.246,LED,.031,LAMP)
		if id==9:
			_band(-1.,s*.566,outside*.976,y-.186,y-.186,.02,.028,LED,.028,LAMP)
		else:
			for i in 3:
				for j in 3:
					var a:=s*(.41+i*.048)
					_band(-1.,a,a+.019*s,y+.056-j*.042,y+.056-j*.042,.018,.018,LED,.017,LAMP)
		return
	if id==8:
		_band(-1.,0.,outside,y-.034,y-.034,.179,.179,BLACK)
		for i in 6:
			var a:=s*(.377+i*.076)
			for j in 2:
				_band(-1.,a,a+s*.061,y+.002-j*.07,y+.002-j*.07,.059,.059,BULB if i in [1,2,3] and j==1 else LED,.018,LAMP)
		return
	var a:=s*(.342 if id!=5 else .491)
	var diff:=[.031,.067,.099,0.,0.,.04][id] as float
	_band(-1.,a,outside,y-diff,y-.011,.062,.128,GRILLE,.01)
	_band(-1.,a*1.05,outside*.982,y-diff,y-.021,.036,.086,PLASTIC,.016)
	_band(-1.,a,outside,y-diff+.019,y+.033,.012,.024,LED,.023,LAMP)
	if id==5:
		for j in 2:
			_band(-1.,s*(.531+j*.148),s*(.62+j*.148),y-.055,y-.048,.028,.028,LED,.023,LAMP)
			_band(-1.,s*(.535+j*.148),s*(.615+j*.148),y-.024,y-.018,.024,.024,LED,.024,LAMP)
		_band(-1.,.605*s,.767*s,y-.224,y-.216,.027,.033,BULB,.026,LAMP)
	else:
		for j in 2:
			var t:=.62+j*.176
			var cx:=lerpf(a,outside,t)
			var h:=y-lerpf(diff,.014,t)
			_disc(-1.,cx,h,.038,.0,BLACK,.024)
			if detailed:
				_disc(-1.,cx,h,.035,.030,POLISHED,.028)
				_disc(-1.,cx,h,.030,.026,LED,.029,LAMP)
				_disc(-1.,cx,h,.024,.019,SMOKE,.031)
				_disc(-1.,cx,h,.019,.0,BULB,.032,LAMP)
				_disc(-1.,cx-.004,h+.007,.004,.0,POLISHED,.034)
			else:
				_disc(-1.,cx,h,.028,.0,BULB,.026,LAMP)
		if id==1:
			for k in 3:
				var t:=s*(.412+k*.036)
				_band(-1.,t,t+.021*s,y-.066+k*.006,y-.055+k*.006,.025,.033,LED,.025,LAMP)
		if id==2:
			_band(-1.,outside*.93,outside,y-.055,y+.015,.033,.025,LED,.025,LAMP)
			_band(-1.,outside*.903,outside*.93,y-.214,y-.062,.028,.019,LED,.026,LAMP)

func _rear()->void:
	var top:=_belt(length_back)
	var y:=top-(.118 if not square else .187)
	var x:=width-.088
	var valance:=sill+(.236 if square else .142)
	var electric:bool=id in [7,8]
	for s:float in [-1.,1.]:
		var out:=s*x
		_band(1.,0.,out,(sill+valance)*.5,(sill+valance)*.5+.044,valance-sill,valance-sill+.074,CARBON)
		_band(1.,0.,out,valance-.036,valance+.023,.028,.032,CHROME if tall else BLACK,.015)
		_band(1.,s*.66,out*.94,valance-.022,valance+.013,.019,.03,RED,.02)
		if not electric and id!=6:
			for j in 2 if sport else 1:
				var cx:=s*(.683-j*.139)
				var h:=sill+.096
				var r:=.063 if sport else .056
				_disc(1.,cx,h,r,.0,CHROME,.028)
				_disc(1.,cx,h,r-.012,0.,GRILLE,.031)
		if detailed:
			for j in 4:
				_box(_face(1.,s*(.086+.112*j),sill+.018),Vector3(.023,.106,.068),GRILLE)
		if id in [6,7,9]:
			var a:=s*(.722 if id!=9 else .654)
			var middle:=y-.108
			_band(1.,a,out,middle,middle,.48,.48,BLACK)
			_band(1.,a+s*.018,out-s*.014,middle,middle,.45,.45,RED,.016)
			_band(1.,out-s*.058,out-s*.024,middle,middle,.428,.428,LED,.024,TAIL)
			if id==7:
				_band(1.,s*.105,out,y+.075,y+.092,.021,.033,LED,.023,TAIL)
				_band(1.,s*.696,a+s*.096,y+.043,y+.043,.076,.086,LED,.026,TAIL)
			else:
				for j in 2:
					var h:=y+.048-j*.185
					_band(1.,a+s*.013,out-.067*s,h,h,.13,.13,GRILLE,.021)
					_band(1.,a+s*.033,out-.091*s,h,h,.084,.084,LED,.025,TAIL)
			_band(1.,a+s*.018,out-.087*s,y-.264,y-.264,.044,.044,REVERSE,.027,LAMP)
		elif id==2:
			_band(1.,0.,out,y-.032,y,.162,.182,BLACK)
			for j in 2:
				var cx:=s*(.612+j*.187)
				_disc(1.,cx,y,.084,0.,RED,.016)
				_disc(1.,cx,y,.071,.05,LED,.02,TAIL)
				_disc(1.,cx,y,.045,.0,GRILLE,.023)
			_band(1.,s*.36,s*.461,y-.049,y-.049,.027,.027,REVERSE,.021,LAMP)
		else:
			var a:=0. if id in [1,5,8] else s*.321
			_band(1.,a,out,y-.026,y,.089,.147,SMOKE)
			_band(1.,a,out*.983,y-.019,y,.062,.103,GRILLE,.014)
			if id==8:
				for j in 7:
					var u:=s*(.374+j*.072)
					_band(1.,u,u+.059*s,y-.016,y-.016,.057,.057,LED,.023,TAIL)
			else:
				_band(1.,a,out*.99,y-.009,y+.041,.015,.028,LED,.022,TAIL)
				_band(1.,s*.58,out*.973,y-.031,y-.017,.018,.04,LED,.022,TAIL)
				if id==1:
					for j in 3:
						var u:=s*(.656+j*.093)
						_band(1.,u,u+.041*s,y-.018,y+.012,.058,.047,LED,.024,TAIL)
			_band(1.,s*.427,s*.56,y-.06,y-.056,.019,.019,REVERSE,.023,LAMP)
		if detailed:
			var h:=top-.025
			_band(1.,0.,out*.893,h,h-.009,.009,.008,BLACK,.009)

func _features()->void:
	if id==6:_spare()
	_wraparound()
	if id==9:
		# Ribbed tonneau with a recessed latch.
		var depth:=length_back-end-.063
		var z:=end+.05+depth*.5
		var y:=base_y+.131
		_box(Vector3(0,y,z),Vector3(1.788,.043,depth),CARBON)
		for j in (16 if detailed else 4):
			_box(Vector3(0,y+.026,end+.087+depth*j/16.),Vector3(1.739,.019,.017),BLACK)
		_box(Vector3(0,base_y-.032,length_back+.016),Vector3(.249,.097,.046),BLACK)
	for s:float in [-1.,1.]:
		if id in [5,6,7]:
			for j in 7:
				var z1:=lerpf(header,tail,float(j)/7.)
				var z2:=lerpf(header,tail,float(j+1)/7.)
				var a:=_crown(s,z1,.877)
				var b:=_crown(s,z2,.877)
				_strut(a+Vector3.UP*.036,b+Vector3.UP*.036,.058,.039,CHROME if id==7 else BLACK)
				if j in [0,3,6]:
					_strut(a-Vector3.UP*.01,a+Vector3.UP*.034,.053,.061,BLACK)
		if id in [6,9]:
			_box(Vector3(s*1.051,sill-.037,-.039),Vector3(.135,.059,axle*1.38),BLACK)
			_box(Vector3(s*1.119,sill-.035,-.039),Vector3(.013,.028,axle*1.35),CHROME)
		if id in [1,2]:
			var at:=length_back-.163
			var h:=_belt(at)
			if id==1:
				_strut(Vector3(0,h+.058,at),Vector3(s*.856,h+.045,at-.085),.162,.036,CARBON)
			else:
				_strut(Vector3(s*.589,h,at-.117),Vector3(s*.627,h+.156,at-.041),.083,.027,CARBON)
				_strut(Vector3(0,h+.159,at-.038),Vector3(s*.916,h+.186,at-.086),.181,.028,CARBON)
				_box(Vector3(s*.911,h+.183,at-.093),Vector3(.024,.096,.208),BLACK)
		if detailed:
			var prev:=_lid(s,-length_front,.752)
			for i in range(1,13):
				var z:=lerpf(-length_front,start,i/12.)
				var next:=_lid(s,z,.752+i*.014)
				_strut(prev,next,.008,.007,PLASTIC)
				prev=next
			var h:=_lid(s,start-.035,.64)
			_strut(_lid(s,start-.041,.05)+Vector3.UP*.016,h+Vector3.UP*.013,.015,.019,GRILLE)
	_stop_light()

func _stop_light()->void:
	if id in [5,6,7,8]:
		var point:=_crown(1.,tail,.0)
		_box(point+Vector3(.0,.004,.088),Vector3(space*1.63,.055,.25),CARBON)
		_box(point+Vector3(.0,-.005,.216),Vector3(.35,.023,.016),LED,TAIL)
	else:
		# Above the spoiler or the pickup bed. The old lamp in the
		# parcel shelf sat below the spoiler and the painted deck.
		var position:=_crown(1.,lerpf(tail,end,.245 if id!=9 else .334),.0)
		_box(position+Vector3.BACK*.004,Vector3(.32,.036,.039),BLACK)
		_box(position+Vector3.BACK*.024,Vector3(.294,.018,.009),LED,TAIL)

func _spare()->void:
	var y:=1.034
	var z:=length_back+.038
	var count:=38 if detailed else 16
	for j in count:
		var a:=TAU*j/count
		var b:=TAU*(j+1)/count
		var n:=Vector3(cos(a),sin(a),0)
		var m:=Vector3(cos(b),sin(b),0)
		var center:=Vector3(0,y,z)
		var d:=Vector3.BACK*.222
		var o:=center+d
		_quad(INLAY,center+n*.389,center+m*.389,o+m*.389,o+n*.389,n+m,GRILLE)
		_quad(INLAY,o+n*.389,o+m*.389,o+m*.342+d*.095,o+n*.342+d*.095,Vector3.BACK,CARBON)
		_quad(INLAY,o+n*.342+d*.095,o+m*.342+d*.095,o,o,Vector3.BACK,BLACK)
		if detailed:_box(center+n*.389+d*.5,Vector3(.011,.047,.184),CARBON,INLAY,Basis(Vector3.BACK,a))
	_box(Vector3(.0,y,z+.25),Vector3(.125,.048,.015),CHROME)

# Wrap hard trim from the fascia around to the wheel arch. Raised
# surrounds, inset air guides and a metal bash plate on utility models.
func _wraparound()->void:
	var truck:bool=id in [6,9]
	var bright:=POLISHED if truck else (CHROME if id in [0,7] else CARBON)
	for dir:float in [-1.,1.]:
		var z:=length_back if dir>0. else -length_front
		var upper:=sill+(.227 if truck else (.138 if dir>0. or tall else .094))
		var bar:=.091 if truck else .029
		for s:float in [-1.,1.]:
			var w:=width-.145
			if truck:
				_band(dir,0.,s*w,upper,upper+.003,.155,.147,CARBON,.027)
				_band(dir,0.,s*.537,upper-.083,upper-.068,.09,.123,CHROME,.046)
				_band(dir,s*.342,s*.475,upper-.058,upper-.051,.025,.026,GRILLE,.054)
				for b in 3:
					var a:float=s*(.055+.096*b)
					_band(dir,a,a+s*.044,upper-.084,upper-.084,.061,.061,BLACK,.056)
				_band(dir,s*.557,s*.77,upper+.006,upper+.006,.055,.053,GRILLE,.049)
			var prev:=_face(dir,s*w,upper,.027 if truck else .019)
			for k in 7:
				var u:=k/6.
				var d:=z-dir*u*(.364 if not sport else .263)
				var t:=clampf((upper-_arch(d))/(_shoulder(d)-_arch(d)),0.,1.)
				var point:=_side(s,d,t)+Vector3.RIGHT*s*.009+Vector3.BACK*dir*(.018*(1.-u))
				_strut(prev,point,.045,bar,BLACK if truck else CARBON)
				if detailed:_strut(prev+Vector3.UP*bar*.48,point+Vector3.UP*bar*.48,.041,.016,bright)
				prev=point
			if truck or id in [5,7]:
				var arch_r:=radius+.068
				for i in (28 if detailed else 12):
					var count:=28 if detailed else 12
					var a:=PI*i/count
					var b:=PI*(i+1)/count
					var za:=dir*axle+arch_r*cos(a)
					var zb:=dir*axle+arch_r*cos(b)
					var la:=_side(s,za,0.)+Vector3.RIGHT*s*.037
					var lb:=_side(s,zb,0.)+Vector3.RIGHT*s*.037
					var ta:=la+Vector3(0.,sin(a),cos(a))*(.063 if truck else .028)
					var tb:=lb+Vector3(0.,sin(b),cos(b))*(.063 if truck else .028)
					_quad(INLAY,la,lb,tb,ta,Vector3.RIGHT*s,CARBON if truck else BLACK)
					_quad(INLAY,ta,tb,tb-Vector3.RIGHT*s*.061,ta-Vector3.RIGHT*s*.061,Vector3(0,sin(a),cos(a)),PLASTIC)
					if truck and detailed and i%4==2:
						_box((la+ta)*.5+Vector3.RIGHT*s*.004,Vector3(.009,.013,.013),CHROME)
			if detailed and dir>0. and id not in [6,7,9]:
				_corner_lamp(s,dir,_belt(z)-.105,.333)
		if detailed and dir<0.:
			var top:=lip-(.35 if square else .158)
			var bottom:=sill+.094
			if id in [5,7,8]:top=lerpf(bottom,top,.49)
			var width_g:=.53 if square else (.326 if id==2 else .49)
			for s:float in [-1.,1.]:
				var l:=_face(dir,s*width_g,bottom+(top-bottom)*.18+.021,.023)
				var h:=_face(dir,s*width_g,top-(top-bottom)*.18+.017,.024)
				if not truck:
					_strut(l,h,.041,.029,bright)
					var other:=_face(dir,s*.052,top,.016)
					_strut(h,other,.035,.024,bright)
					if id!=7:_corner_lamp(s,dir,lip-.067,.217)

func _corner_lamp(s:float,dir:float,y:float,span:float)->void:
	var z:=length_back if dir>0. else -length_front
	var axis:=Vector3.BACK*dir
	var flank:=Vector3.RIGHT*s
	var point:=_face(dir,s*(width-(.103 if dir>0. else .152)),y,.021)
	var light:=point+axis*.017
	for i in 9:
		var t:=float(i)/8.
		var d:=z-dir*t*span
		var u:=clampf((y+.043*t-_arch(d))/(_shoulder(d)-_arch(d)),.15,.96)
		var next:=_side(s,d,u)+flank*.012+axis*((1.-t)*.012)
		var line:=next+(flank+axis*(1.-t))*.014
		_strut(point,next,.017,.04*(1.-.6*t),SMOKE)
		_strut(light,line,.012,.018*(1.-.45*t),LED,TAIL if dir>0. else LAMP)
		point=next
		light=line
