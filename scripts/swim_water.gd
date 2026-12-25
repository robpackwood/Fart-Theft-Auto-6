extends MeshInstance3D

# At sea level the offshore LOD rings are too far apart to float a
# swimmer. Only while the race is active, replace the three sectors off
# North Pier. The boundary fans stitch into the original 83 radial steps.
const Ocean:=preload("res://scripts/coastal_water.gd")
const FIRST:=37
const SECTORS:=3
const K:=[.246,.423,.73,1.12]
const AMPLITUDE:=[.39,.186,.093,.038]
const AXIS:=[Vector2(-.893,.45),Vector2(.362,.932),Vector2(-.184,.983),Vector2(.772,-.636)]
const BOUNDS:=Vector2(834.,667.)
var foam:=preload("res://scripts/swim_foam.gd").new()
var shore:RefCounted
var sea:Ocean
var original:Array[MeshInstance3D]=[]
var saved_visible:Array[bool]=[]
var clock:=.0
var gain:=1.
var registered:=false
var hull_time:=.0
var saved_rip:={}
var boost_at:=Vector2.ZERO
var jet_age:=9.

func build(game:Node3D)->void:
	shore=game.city.island
	sea=shore.ocean
	name="North Pier swell"
	for i in range(FIRST,FIRST+SECTORS):
		original.append(sea.sea_root.get_node("Breakers%d"%i))
	var bands:=PackedFloat32Array()
	var join:=PackedInt32Array()
	for j in Ocean.RINGS+1:
		var d:=j*.5-5.
		if j>46:d+=pow(j-46,2.)*.093
		if j>70:d+=pow(j-70,3.)*1.35
		if j>0 and bands[-1]<439.:
			var old:=bands[-1]
			var splits:=ceili((d-old)/.867)
			for k in range(1,splits):bands.append(lerpf(old,d,k/float(splits)))
		join.append(bands.size())
		bands.append(d)
	var around:=SECTORS*Ocean.SEGMENTS
	var stride:=bands.size()
	var points:=PackedVector3Array()
	var tex:=PackedVector2Array()
	var face:=PackedInt32Array()
	points.resize((around+1)*stride)
	tex.resize(points.size())
	var slope:=PackedVector2Array()
	slope.resize(points.size())
	for i in around+1:
		var sample:=i+FIRST*Ocean.SEGMENTS
		var angle:=TAU*sample/float(Ocean.SECTORS*Ocean.SEGMENTS)
		var edge:Vector2=shore.shore(angle)
		var axis:=Vector2.from_angle(angle)
		axis/=700.*(axis/BOUNDS).length()
		var gradient:=Ocean.depth_gradient(shore,angle,axis)
		for j in stride:
			slope[i*stride+j]=gradient
			var p:=edge+axis*bands[j]
			points[i*stride+j]=Vector3(p.x,.0,p.y)
			tex[i*stride+j]=Vector2(sample,bands[j])
		if i==around:continue
		if i==0 or i==around-1:
			for id in Ocean.RINGS:
				var start:=i*stride+join[id]
				var end:=i*stride+join[id+1]
				if i==0:
					face.append_array([start,end,start+stride])
					for k in range(start,end):face.append_array([k+stride,end,k+stride+1])
				else:
					for k in range(start,end):face.append_array([k,k+1,start+stride])
					face.append_array([start+stride,end,end+stride])
		else:
			for j in stride-1:
				var a:=i*stride+j
				face.append_array([a,a+1,a+stride,a+stride,a+1,a+stride+1])
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_TEX_UV]=tex
	data[Mesh.ARRAY_TEX_UV2]=slope
	data[Mesh.ARRAY_INDEX]=face
	mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	material_override=sea.material
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin=4.
	hide()

func begin(game:Node3D)->void:
	if registered:return
	registered=true
	foam.begin(self,sea.material)
	sea.material.set_shader_parameter("pod_skin",preload("res://assets/detail/pod_volume.res"))
	saved_visible.clear()
	for panel in original:
		saved_visible.append(panel.visible)
		panel.hide()
	show()
	var weather:RefCounted=game.city.weather
	gain=.859+.392*weather.waves+.444*weather.air.y
	for key in ["water_vehicle","water_drift","water_strike","water_hull","water_tint"]:
		saved_rip[key]=sea.material.get_shader_parameter(key)
		sea.material.set_shader_parameter(key,Vector4.ZERO)
	tick(.0)

func end(game:Node3D)->void:
	if not registered:return
	registered=false
	foam.end(sea.material)
	sea.material.set_shader_parameter("pod_present",false)
	sea.material.set_shader_parameter("pod_skin",null)
	for i in original.size():original[i].visible=saved_visible[i]
	for key in saved_rip:sea.material.set_shader_parameter(key,saved_rip[key])
	saved_rip.clear()
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	for key in ["swimmer","stroke","exhaust","tin_ring"]:sea.material.set_shader_parameter(key,Vector4.ZERO)
	sea.material.set_shader_parameter("pod_trails",PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO]))
	sea.shipping.track(game.camera.position,shore.inland(Vector2(game.camera.position.x,game.camera.position.z)),game.game_time)
	hide()

func tick(dt:float)->void:
	clock+=dt
	jet_age+=dt
	RenderingServer.global_shader_parameter_set("gas_tide_time",clock)

func jet(at:Vector2)->void:
	boost_at=at
	jet_age=.0

func wake(at:Vector2,axis:Vector2,pace:float,angle:float,boost:float,amount:float)->void:
	foam.track(0,at,clock,amount*minf(1.,pace*.256),boost)
	sea.material.set_shader_parameter("swimmer",Vector4(at.x,at.y,axis.x,axis.y))
	sea.material.set_shader_parameter("stroke",Vector4(pace,angle,boost,amount))
	sea.material.set_shader_parameter("exhaust",Vector4(boost_at.x,boost_at.y,jet_age,1. if jet_age<2. else .0))

func depth(at:Vector2)->float:
	# Mesh UV.y is elliptical distance measured from this bearing's coast.
	# Only take the offshore shortcut past the largest possible beach
	# radius plus the entire breaker band: 667*(1+(39+31+12+45)/700).
	if at.y<-800.:return 64.
	var edge:Vector2=shore.shore(at.angle())
	return ((at/BOUNDS).length()-(edge/BOUNDS).length())*700.

func field(p:Vector2,d:float,t:float)->Vector3:
	# Match swell.gdshaderinc and the shore-breaking part of open_ocean.
	var amp:=gain*smoothstep(-2.,39.,d)
	var y:=.0
	var orbit:=Vector2.ZERO
	for i in 4:
		var phase:float=K[i]*p.dot(AXIS[i])-sqrt(9.81*K[i])*t
		y+=sin(phase)*AMPLITUDE[i]
		orbit+=AXIS[i]*(cos(phase)*AMPLITUDE[i])
	y*=amp
	orbit*=.68*amp
	if d<45.:
		var q:=p+orbit
		var bend:=1.13*sin(p.x*.071+p.y*.089)+.52*sin(p.x*.13-p.y*.22)
		var phase:=d*.747+t*2.74+bend+.56*sin(d*.26+t*.89+q.y*.146+q.x*.112)
		var wave:=Vector2(.86,0.)+.386*Vector2.from_angle(165.*p.angle()-.198*d-.39*t)
		phase+=wave.angle()
		var group:=.55+.45*sin(t*.64+p.x*.038+p.y*.051)
		var shoal:=smoothstep(-1.,5.,d)*(1.-smoothstep(12.,45.,d))*gain
		y+=.27*(sin(phase)-.195*cos(2.*phase))*shoal*(.62+.38*group)*wave.length()
		var surf:=d+1.06+.92*sin(t*1.41+bend*.59)+.33*cos(t*2.1+q.y*.47)
		var runup:=.034+.045*smoothstep(.0,2.,surf)
		var wet:=lerpf(runup,y-.09,smoothstep(.25,6.,d))
		wet=maxf(wet,.014-.35*smoothstep(-.35,3.,d))
		y=lerpf(wet,y-.09,smoothstep(3.,7.,d)) if d>3. else wet
	else:y-=.09
	return Vector3(orbit.x,y,orbit.y)

func height(p:Vector2,time:=clock)->float:
	# Invert the horizontal motion of each crest before sampling height.
	var d:=depth(p)
	var v:=field(p,d,time)
	var sample:=p-Vector2(v.x,v.z)
	v=field(sample,d,time)
	sample=p-Vector2(v.x,v.z)
	return field(sample,depth(sample) if d<45. else d,time).y
