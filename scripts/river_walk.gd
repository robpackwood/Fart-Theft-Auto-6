extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

const KIT:=preload("res://assets/detail/moorings.res")
const Finish:=preload("res://scripts/surface_library.gd")
var finish:=ShaderMaterial.new()
var clock:=.0
var rows:={}
var sites:=PackedVector3Array()

func _init()->void:
	finish.shader=preload("res://scripts/moorings.gdshader")
	Finish.stone(finish)
	Finish.metal(finish)
	Finish.timber(finish)

func advance(delta:float)->void:
	clock=fposmod(clock+delta,TAU*100.)
	finish.set_shader_parameter("seconds",clock)

# Each rail starts at the joint of the preceding one, even on bends.
# Group by bank and bridge interval to cull the far reaches independently.
func section(a:Vector3,b:Vector3,side:float,j:int,gap:float)->void:
	var along:=(b-a).normalized()
	var across:=Vector3.UP.cross(along)
	var frame:=Basis(across*-side,Vector3.UP,along*-side)
	var key:=Vector2i(int(side),floori(a.z/92.))
	var pieces:Dictionary=rows.get_or_add(key,{})
	pieces.get_or_add("Walk",[]).append(Transform3D(Basis(across,Vector3.UP,(b-a)*.5),(a+b)*.5))
	# The landing already has its own ladder. Clear the deck of wall
	# fittings, including the rub post behind the central dock.
	if j%12!=0 and (j%46!=12 or gap<=3.):return
	var occupied:=false
	for point in sites:
		var separation:=point.distance_to(a)
		if separation<.77:return
		if separation<3.45:occupied=true
	if j%12==0:
		pieces.get_or_add("Beacon",[]).append(Transform3D(frame,a))
		if not occupied:pieces.get_or_add("Fender",[]).append(Transform3D(frame,a))
	elif not occupied:
		pieces.get_or_add("Steps",[]).append(Transform3D(frame,a))

func assemble(bank:Node3D)->void:
	for key:Vector2i in rows:
		var segment:=Node3D.new()
		segment.name="Quay_%s_%s"%[key.x,key.y]
		bank.add_child(segment)
		for part:String in rows[key]:
			var poses:Array=rows[key][part]
			var mesh:ArrayMesh=KIT.get_meta(part)
			var batch:=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.mesh=mesh
			batch.instance_count=poses.size()
			for i in poses.size():batch.set_instance_transform(i,poses[i])
			var model:=MultiMeshInstance3D.new()
			model.name=part
			model.multimesh=batch
			model.material_override=finish
			segment.add_child(model)
			if part in ["Walk","Beacon"]:
				# Keep shadows in sync with the gap opened by a vehicle.
				preload("res://scripts/rail_civil.gd").shadow(model,mesh,poses)
				var shadow:=model.get_node("Shadow") as MultiMeshInstance3D
				shadow.material_override=finish
				for draw in [model,shadow]:ObjectValues.write(draw, "breakaway",true)
			else:
				model.visibility_range_end=116.
				model.visibility_range_end_margin=12.
				model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rows.clear()

func landing(bank:Node3D,wall:Vector3,along:Vector3,side:float,paint:Color)->void:
	sites.append(wall)
	var pair:=Node3D.new()
	pair.name="Berth%d"%sites.size()
	var out:=Vector3.UP.cross(along)*-side
	pair.transform=Transform3D(Basis(out,Vector3.UP,along),wall+out*.96-Vector3.UP*2.29)
	bank.add_child(pair)
	for part:String in ["Landing","Tender"]:
		var model:=MeshInstance3D.new()
		model.name=part
		model.mesh=KIT.get_meta(part)
		model.material_override=finish
		model.visibility_range_end=188.
		model.visibility_range_end_margin=16.
		model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pair.add_child(model)
		if part=="Tender":
			model.position=Vector3(1.95,-.38,0)
			model.extra_cull_margin=.14
			ObjectValues.write(model, "afloat",true)
			ObjectValues.write(model, "hull_color",Vector3(paint.r,paint.g,paint.b))
