extends RefCounted

const Kit:=preload("res://assets/detail/entrances.res")
const Finish:=preload("res://scripts/surface_library.gd")
const Trim:=preload("res://scripts/high_street_details.gd")
const Indies:=preload("res://scripts/independents.gd")
const WOOD:=[Color("8b5031"),Color("394d58"),Color("734036"),Color("275246"),Color("814a29"),Color("48352e"),Color("903e35"),Color("2b425d")]
const PULL:=Vector3(1.34,1.02,.164)
const RELEASE:=Vector3(1.27,1.04,-.18)
var leaf:ArrayMesh=Kit.get_meta("Leaf")
var flat:ArrayMesh=Kit.get_meta("Flat")
var porch:ArrayMesh=Kit.get_meta("Porch")
var veranda:ArrayMesh=Kit.get_meta("Veranda")
var surround:ArrayMesh=Kit.get_meta("Jamb")
var material:=ShaderMaterial.new()

func _init()->void:
	material.shader=preload("res://scripts/entrances.gdshader")
	Finish.metal(material)
	Finish.glass(material)
	Finish.rooms(material)
	Finish.timber(material)

func mount(pivot:MeshInstance3D,stock:float=-1.,shadow:=false,player_home:=false)->void:
	pivot.mesh=porch if player_home else leaf
	if player_home:woodwork(pivot,Color("704054"),2)
	pivot.material_override=material
	pivot.set_instance_shader_parameter("doorway_bay",stock)
	pivot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shadow:
		# The anchor stores cast the outer silhouette. The fittings move
		# with the leaf without adding their geometry to every shadow cascade.
		var shade:=MeshInstance3D.new()
		shade.name="Shadow"
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.mesh=pivot.mesh.get_meta("caster")
		shade.visibility_range_end=pivot.visibility_range_end
		pivot.add_child(shade)

func paint(frame:MeshInstance3D,id:int)->void:
	frame.set_instance_shader_parameter("paint",Trim.COLORS[id%12])
	frame.set_instance_shader_parameter("accent",Trim.EDGE[id%12])

func woodwork(model:MeshInstance3D,color:Color,style:int)->void:
	model.set_instance_shader_parameter("residence",style)
	model.set_instance_shader_parameter("paint",color)
	model.set_instance_shader_parameter("accent",Color("dfb376") if style==1 else Color("eeddb9"))

# The street, preview and walkable room have different origins but the
# same address, glazing and door. Never inherit the previous tenant.
func tenant(pivot:MeshInstance3D,f:Dictionary,frame:MeshInstance3D=null)->void:
	var id:int=f.id
	var stock:=-1
	if f.zone=="house":
		var apartment:bool=f.trade=="Apartment"
		var style:=1 if apartment else 2
		var color:Color=WOOD[f.variant%WOOD.size()]
		pivot.mesh=flat if apartment else porch
		woodwork(pivot,color,style)
		stock=posmod(id,4)
		if frame:
			frame.mesh=surround if apartment else veranda
			woodwork(frame,color.darkened(.21) if apartment else Color("f7ead2"),style)
	else:
		pivot.mesh=leaf
		pivot.set_instance_shader_parameter("residence",0)
		if id>=Indies.FIRST:
			const Stock=preload("res://scripts/independent_windows.gd")
			stock=Stock.ROOMS[Stock.SHELVES[id-Indies.FIRST]]
		elif f.zone=="office":stock=4+posmod(id,4)
		if frame:
			frame.mesh=surround
			frame.set_instance_shader_parameter("residence",0)
			paint(frame,id)
	pivot.set_instance_shader_parameter("doorway_bay",float(stock))

func contact(pivot:MeshInstance3D,entering:bool)->Vector3:
	if pivot.mesh==leaf:return pivot.to_global(PULL if entering else RELEASE)
	return pivot.to_global(Vector3(1.296,.981,.151 if entering else -.151))
