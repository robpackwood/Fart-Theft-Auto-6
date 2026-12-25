extends RefCounted

# Facade orientation is encoded alongside the plaster / brick / office
# selector, so shadows and fittings agree on each side of a corner lot.
const Pieces:=preload("res://scripts/high_street.gd")
const Roof:=preload("res://scripts/roofline.gd")
const Rear:=preload("res://scripts/rear_front.gd")
const CROWNS:=[&"Cisterns",&"Lanterns",&"ClockTowers"]
const REACH:={&"Stairs":258.,&"Landings":258.,&"Balustrades":259.,&"SunDecks":318.,&"Ventilation":145.,&"BriseSoleil":392.,&"Cisterns":645.,&"Lanterns":0.,&"ClockTowers":0.,&"LoadingDocks":215.,&"Arcades":215.,&"Galleries":215.}
const FLOOR:=3.08
var meshes:Dictionary={}
var material:=ShaderMaterial.new()
var stats:Dictionary={}
var clock:=ShaderMaterial.new()

func show_time(minutes:float)->void:
	var minute:=TAU*fposmod(minutes,60.)/60.
	var hour:=TAU*fposmod(minutes,720.)/720.
	clock.set_shader_parameter("hands",Vector4(sin(minute),cos(minute),sin(hour),cos(hour)))

func _init()->void:
	clock.shader=preload("res://scripts/civic_clock.gdshader")
	clock.set_shader_parameter("patina",preload("res://assets/detail/quay_rust.res"))
	clock.set_shader_parameter("steel",preload("res://assets/detail/brightwork.res"))
	clock.set_shader_parameter("sandstone",preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	material.shader=preload("res://scripts/high_street.gdshader")
	preload("res://scripts/surface_library.gd").metal(material)
	material.set_shader_parameter("grain_map",preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	material.set_shader_parameter("zinc",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	for kind:StringName in REACH:
		var kit=Rear.new() if kind in [&"LoadingDocks",&"Arcades",&"Galleries"] else Roof.new()
		match kind:
			&"Stairs",&"Landings":kit.landing(kind==&"Stairs")
			&"Balustrades",&"SunDecks":kit.veranda(kind==&"SunDecks")
			&"Ventilation":kit.condenser()
			&"BriseSoleil":kit.fins()
			&"Cisterns":kit.tank()
			&"Lanterns":kit.lantern()
			&"LoadingDocks":kit.dock()
			&"Arcades",&"Galleries":kit.promenade(kind==&"Galleries")
			&"ClockTowers":
				meshes[kind]=preload("res://assets/detail/CivicClock.res")
		if kind!=&"ClockTowers":meshes[kind]=kit.mesh()
		stats[kind]=0

static func facing(tile:Vector2i)->int:
	# Face the longer streets, with an occasional stair or gallery in an alley.
	var k:=absi(hash(tile))
	if k%9==0:return k%4
	if k%2==0:return 1 if tile.x%2==0 else 3
	return 0 if tile.y%2==0 else 2

static func classify(tile:Vector2i,style:int)->float:
	return float(style)*.44+float(facing(tile))*.036

func _fit(city_grid:RefCounted,kind:StringName,point:Vector3,width:float,dye:Color,dir:int,rise:=1.)->void:
	city_grid._instance(kind,point,Vector3(width,rise,1.),dye,dir*PI*.5)
	stats[kind]+=1

func crown(city_grid:RefCounted,tile:Vector2i,style:int,at:Vector3,plate:Vector3,height:float,tint:Color,paint:Color)->bool:
	var pick:=absi(hash(tile+Vector2i(1735,10)))
	var kind:StringName
	if style==0 and height>=9.2 and pick%4==0:kind=&"Cisterns"
	elif style==2 and height>44. and pick%6==0:kind=&"Lanterns"
	elif style!=2 and height>21. and height<37. and pick%15==0:kind=&"ClockTowers"
	else:return false
	var size:=clampf(minf(plate.x,plate.z)/7.,.82,1.321)
	var up:=Vector3(size,(.83+.28*tint.b)*size,size)
	# The dials must be circular from all four streets. Preserve the
	# spindle height and reduce the footprint on wider roofs.
	if kind==&"ClockTowers":
		up=Vector3.ONE*minf(up.y,up.x)
		size=up.x
	city_grid._instance(kind,at,up,Color(paint,tint.g),facing(tile)*PI*.5)
	city_grid.stamp_roof(at,1+CROWNS.find(kind),size)
	stats[kind]+=1
	return true

func build(city_grid:RefCounted,tile:Vector2i,style:int,base:Vector3,size:Vector3,tint:Color,trim:Color,from_floor:int,storeys:int)->void:
	if storeys<1:return
	var dir:=facing(tile)
	var key:=absi(hash(tile))
	var out:=Vector3.BACK.rotated(Vector3.UP,dir*PI*.5)
	var normal_width:=size.x if dir%2 else size.z
	var width:=size.z if dir%2 else size.x
	var start:=base+out*normal_width*.5
	var paint:=Color(trim,tint.g)
	var cases:=floori(7.*tint.g)
	var clearance:=2 if from_floor==0 else 1
	# The longer office screens run right up to each setback. Divide the face
	# into two spans where the plate is wide enough.
	if style==2 and cases in [0,2,4,5]:
		var columns:=2 if width>9.6 else 1
		var span:=(width-.92)/columns
		for k in range(maxi(1,clearance-1),storeys):
			if cases==4 and (k+from_floor)%3==2:continue
			for j in columns:
				if cases==2 and j==0 and columns==2:continue
				var x:=(j+.5-columns*.5)*span
				var p:=start+Vector3.UP*FLOOR*k+out.cross(Vector3.UP)*x
				_fit(city_grid,&"BriseSoleil",p,span/4.94,paint,dir)
	elif style==1 and cases in [0,2,3,4,5]:
		var column:=out.cross(Vector3.UP)*maxf(.0,minf(2.79,(width-5.58)*.5))
		var full:=cases in [0,2,4]
		for i in range(1,storeys):
			if i+from_floor>12:break
			if i==1 and from_floor==0:continue
			var lamp:=Color(trim,fposmod(tint.g+i*.217,1.))
			var p:=start+Vector3.UP*(FLOOR*i+.072)
			if full:
				_fit(city_grid,&"SunDecks",p+column*(1. if cases==4 else -1. if cases==2 else .0),minf(1.16,width/5.66),lamp,dir)
			else:
				var twin:=width>8.56
				_fit(city_grid,&"Balustrades",p+column,1.17,lamp,dir)
				if twin:_fit(city_grid,&"Balustrades",p-column,1.17,Color(trim,1.-lamp.a),dir)
	elif style!=2 and width>5.45 and cases!=6:
		for i in range(clearance,storeys):
			if i+from_floor>12:break
			var p:=start+Vector3.UP*(FLOOR*i+.124)
			var kind:=&"Stairs" if i<storeys-1 and i+from_floor<12 else &"Landings"
			_fit(city_grid,kind,p,1.,paint,dir)
	# Service fittings occupy one of the remaining faces and stay on that
	# face as the tower steps back. Keep clear of its wider corner columns.
	if style==2 and key%4!=0:return
	var vent_side:=(dir+1+2*(key%2))%4
	var vent_normal:=Vector3.BACK.rotated(Vector3.UP,vent_side*PI*.5)
	var dx:=vent_normal.cross(Vector3.UP)*(normal_width*.321)
	var wall:=base+vent_normal*(width*.5)
	for k in range(1,storeys):
		if k+from_floor>9:break
		var seed:=absi(hash(Vector2i(key,k+from_floor)))
		if seed%5<2:continue
		var p:=wall+Vector3.UP*(k*FLOOR+.36)
		_fit(city_grid,&"Ventilation",p+dx,1.,paint,vent_side)
		if seed%4==0:_fit(city_grid,&"Ventilation",p-dx,1.,paint,vent_side)
