extends RefCounted

# A real take-a-number sign. Only the island branch has the mechanical dill.
const Type:=preload("res://scripts/air_type.gd")
const Kit:=preload("res://scripts/studio_parts.gd")
const Stock:=preload("res://assets/interiors/deli.res")
const VISIT:=[
	["NOW BLAMING", "YOU"],
	["STILL BLAMING", "YOU"],
	["NOW AIRING", "OUT"],
	["NOW SERVING", "OUTSIDE"]
]
var dial:MeshInstance3D
var guest:MeshInstance3D
var finish:ShaderMaterial
var counter:Label3D
var number:Label3D
var chime:AudioStreamPlayer3D
var elapsed:=-1.
var round_no:=0
var direction:=.0
var car_horn:=false
var response_pending:=false
var mount_point:=Vector3.ZERO
var forward:=Vector3.ZERO
var opening:Node3D
var service:Node3D
static var parts:Dictionary={}

static func glaze(inside:bool)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/deli_counter.gdshader")
	mat.set_shader_parameter("on_counter",inside)
	mat.set_shader_parameter("toasted",preload("res://assets/materials/griddle.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		mat.set_shader_parameter("crust_detail",preload("res://assets/detail/baked_crust.res"))
		mat.set_shader_parameter("filling_detail",preload("res://assets/detail/relish.res"))
	mat.set_shader_parameter("porcelain",preload("res://assets/materials/enamel.res"))
	return mat

static func place(piece:String,parent:Node3D,mat:Material,at:Vector3,size:=1.)->MeshInstance3D:
	if not parts.has(piece):
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,Stock.surface_get_arrays(Stock.surface_find_by_name(piece)))
		parts[piece]=mesh
	var model:=MeshInstance3D.new()
	model.name=piece
	model.mesh=parts[piece]
	model.material_override=mat
	model.position=at
	model.scale=Vector3.ONE*size
	model.visibility_range_end=76.
	model.visibility_range_end_margin=9.
	parent.add_child(model)
	return model

func tray(room:Node3D,show_deli:bool)->void:
	if show_deli and not service:
		service=Node3D.new()
		service.name="The Special"
		room.add_child(service)
		var ceramic:=glaze(true)
		place("Service",service,ceramic,Vector3(-.251,1.078,.203))
		preload("res://scripts/deli_order.gd").stock(service)
	if service:service.visible=show_deli

func put(city:Node3D,lot:Node3D,step:Vector3,out:Vector3)->void:
	mount_point=step
	forward=out
	opening=lot
	finish=glaze(false)
	dial=place("Dill",lot,finish,Vector3(-3.794,3.058,4.959),1.048)
	guest=place("Hero",lot,finish,Vector3(3.79,3.362,4.931),1.316)
	var board:=Kit.new()
	for s in [-1.,1.]:
		var x:float=3.73*s
		for y in [2.66,3.088]:
			board._box(Vector3(x,y,4.533),Vector3(.182,.088,.78),Kit.CHARCOAL)
			board._bar(Vector3(x,2.39,4.183),Vector3(x,y,4.795),.037,Kit.STEEL)
	board.pad_mesh(Vector3(3.73,2.437,4.99),Vector3(1.813,.821,.209),Kit.WALNUT,Kit.STEELWORK,.071)
	board.pad_mesh(Vector3(3.73,2.437,5.065),Vector3(1.766,.768,.093),Kit.GILT,Kit.STEELWORK,.034)
	board._box(Vector3(3.73,2.437,5.114),Vector3(1.676,.681,.039),Color("142629"),Kit.MAT)
	for side in [-1.,1.]:
		for row in 6:
			board.cap(Vector3(3.73+side*.783,2.169+row*.107,5.14),.021,.01,Kit.AMBER,Kit.LAMP,9,PI*.5)
	board._box(Vector3(3.73,2.513,5.14),Vector3(1.441,.013,.013),Kit.GILT,Kit.STEELWORK)
	board.mount(lot,finish,Vector3(.06,.189,.0)).visibility_range_end=77.
	counter=_letters(city,Vector3(3.79,2.844,5.157),Type.BOLD,Type.SUN)
	number=_letters(city,Vector3(3.79,2.517,5.159),Type.NARROW,Type.MINT)
	_read("NOW SERVING","42")
	chime=AudioStreamPlayer3D.new()
	lot.add_child(chime)
	chime.position=Vector3(3.79,2.66,5.13)
	chime.max_distance=23.
	chime.unit_size=6.
	chime.volume_db=-8.
	chime.stream=preload("res://assets/odd_jobs/ticket.ogg")

func _letters(city:Node3D,at:Vector3,font:Font,tint:Color)->Label3D:
	var signpost:=Label3D.new()
	signpost.font=font
	signpost.font_size=100
	signpost.position=at
	signpost.modulate=tint
	signpost.outline_size=0
	signpost.double_sided=false
	city.lettering.mount(signpost,68.)
	opening.add_child(signpost)
	return signpost

func _read(label:String,who:String)->void:
	counter.text=label
	number.text=who
	for signpost in [counter,number]:
		var extent:float=signpost.font.get_string_size(signpost.text,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x
		signpost.pixel_size=minf(.00234 if signpost==counter else .00414,1.394/maxf(1.,extent))

func call_out(source:Vector3,horn:bool)->void:
	if not dial:return
	var delta:=source-mount_point
	if delta.length_squared()>182.25 or delta.dot(forward)<-1.0:return
	if elapsed>=.0 and elapsed<.81:return
	car_horn=horn
	elapsed=.0
	response_pending=true
	direction=clampf(opening.to_local(source).x*.4+.42,-1.,1.)

func tick(dt:float)->void:
	if elapsed<.0:return
	elapsed+=dt
	if response_pending and elapsed>=.52:
		response_pending=false
		if car_horn:
			_read("WRONG","HORN")
		else:
			var reply:Array=VISIT[round_no]
			_read(reply[0],reply[1])
			round_no=(round_no+1)%VISIT.size()
		chime.pitch_scale=.824 if car_horn else 1.-.044*round_no
		chime.play()
	var shock:=smoothstep(.0,.17,elapsed)*(1.-smoothstep(.17,.49,elapsed))
	var surprise:=smoothstep(.06,.23,elapsed)*(1.-smoothstep(2.28,3.18,elapsed))
	dial.rotation.z=.172*sin(elapsed*17.)*shock+.04*surprise*direction
	guest.rotation.z=.093*shock*cos(elapsed*19.)+.033*surprise
	finish.set_shader_parameter("alarm",Vector3(shock,surprise,direction*surprise))
	if elapsed>5.1:
		elapsed=-1.
		_read("NOW SERVING","42")
