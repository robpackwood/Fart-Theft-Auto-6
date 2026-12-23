extends RefCounted

const LIBRARY := preload("res://assets/detail/dinerkit.res")
const Finish := preload("res://scripts/surface_library.gd")
const Batches := preload("res://scripts/facade_batches.gd")
var finish := ShaderMaterial.new()

func _init() -> void:
	finish.shader = preload("res://scripts/diner_trim.gdshader")
	finish.set_shader_parameter("clay",preload("res://assets/detail/stoneware.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		finish.set_shader_parameter("firing",preload("res://assets/detail/crazing.res"))
	finish.set_shader_parameter("limestone",preload("res://assets/detail/limestone.res"))
	Finish.stone(finish)
	Finish.metal(finish)

func _add(lot: Node3D, batches: Batches, model: String, pose: Transform3D) -> void:
	var item := MeshInstance3D.new()
	item.mesh = LIBRARY.get_meta(model)
	item.material_override = finish
	item.transform = pose
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(item)
	batches.decal(item,Batches.Kind.FIXED)

func mount_pizza(lot: Node3D) -> void:
	# The roof is part of the skyline. Keep its coarsest mesh beyond the
	# distance at which the smaller fixed shop fittings are culled.
	var item:=MeshInstance3D.new()
	item.name="PizzaRoof"
	item.mesh=preload("res://assets/detail/pizza-butt.res")
	item.material_override=finish
	lot.add_child(item)

func mount(lot: Node3D, batches: Batches, taco: bool) -> void:
	var restaurant := "Bell" if taco else "Castle"
	for side in 4:
		var facing := Basis(Vector3.UP,side*PI*.5)
		var pose := Transform3D(facing,facing*Vector3(0,0,4.5))
		var pier := Transform3D(facing,facing*Vector3(4.28,0,4.28))
		_add(lot,batches,"Corner"+restaurant,pier)
		if side==0:
			# The front retains its working door, shop window and canopy.
			_add(lot,batches,"Front"+restaurant,pose)
		else:
			_add(lot,batches,"Side"+restaurant,pose)
			if not taco:_add(lot,batches,"RoofCastle",pose)
