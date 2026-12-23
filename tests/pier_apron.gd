extends SceneTree

# Standalone device check. No campaign, settings or saved data are loaded.
const Lights:=preload("res://scripts/pier_lights.gd")

static func casts(draw:MultiMeshInstance3D)->bool:
	var row:=draw.get_node_or_null("Shadow") as MultiMeshInstance3D
	if not row or draw.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:return false
	if row.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:return false
	var source:=draw.multimesh
	var batch:=row.multimesh
	if source.instance_count!=batch.instance_count or not row.transform.is_equal_approx(Transform3D.IDENTITY):return false
	if batch.mesh!=source.mesh.get_meta("caster"):return false
	var tiers:PackedInt32Array=source.mesh.get_meta("indices")
	var outline:=batch.mesh as ArrayMesh
	var indices:=outline.surface_get_array_index_len(0)
	if indices<36 or indices>=tiers[2] or indices>576:return false
	if not source.mesh.get_aabb().grow(.025).encloses(batch.mesh.get_aabb()):return false
	if DisplayServer.get_name()!="headless":
		for i in source.instance_count:
			if not batch.get_instance_transform(i).is_equal_approx(source.get_instance_transform(i)):return false
	return true

static func fitted(row:Node3D)->bool:
	if row.get_child_count()!=3:return false
	var counts:={"PierKerb":80,"PierFender":28,"PierLight":14}
	var correct:=true
	var positions:={}
	for draw:MultiMeshInstance3D in row.get_children():
		var group:=draw.multimesh
		var key:=group.mesh.resource_name
		var bounds:=group.mesh.get_aabb()
		correct=correct and casts(draw) and group.use_custom_data and group.use_colors and counts.get(key,0)==group.instance_count
		correct=correct and group.mesh.get_meta("indices").size()==3 and draw.material_override==row.get_child(0).material_override
		for i in group.instance_count:
			# The headless graphics driver discards the instance buffer.
			# Reconstruct each lane and compare it to actual device data in live runs.
			var side:=1. if i>=group.instance_count/2 else -1.
			var stride:=1 if group.mesh==Lights.CURB else 6 if group.mesh==Lights.LAMP else 3
			var z:=Lights.FIRST-(i%(group.instance_count/2))*stride*Lights.STEP
			var at:=Transform3D(Basis(Vector3.UP,PI if side<0 else .0),Vector3(side*Lights.EDGE,.0,z))
			if DisplayServer.get_name()!="headless":
				correct=correct and at.is_equal_approx(group.get_instance_transform(i))
				correct=correct and group.get_instance_color(i)==Color.WHITE
			var box:=at*bounds
			correct=correct and absf(at.origin.x)>18. and at.basis.x.x*at.origin.x>0.
			correct=correct and minf(absf(box.position.x),absf(box.end.x))>15.51
			if group.mesh==Lights.CURB:positions[at.origin]=true
			elif group.mesh==Lights.LAMP:
				var spec:=Lights.apron()
				var phase:=(spec.x-at.origin.z)/spec.y
				correct=correct and is_equal_approx(phase,roundf(phase)) and at.origin.z>=spec.z-.001
				correct=correct and box.position.y>.98 and box.end.y<9.1
			if group.mesh!=Lights.CURB:correct=correct and positions.has(at.origin)
	return correct and positions.size()==80

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Use a rendering device for the instance readback.")
		quit(2)
		return
	var row:=Lights.new()
	root.add_child(row)
	var ok:=fitted(row)
	row.queue_free()
	if ok:print("PASS pier_apron")
	else:push_error("Mismatched light, fender or barrier transform")
	quit(int(not ok))
