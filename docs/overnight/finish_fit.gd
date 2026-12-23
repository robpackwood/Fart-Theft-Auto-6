extends "res://docs/overnight/pod_fit.gd"

# Find a real installation of each material, including the children that
# are batched by block. Keep world positions and weather in the capture.
const LOOKS:={
	"window_surround":["mill_finish",Vector3(.75,.44,2.49)],
	"solar_roof":["solar_cells",Vector3(.83,2.43,1.18)],
	"condenser":["cooling_fins",Vector3(-.52,.31,1.74)],
	"roof_windows":["sash",Vector3(.42,.39,2.42)],
	"windowbox":["terracotta",Vector3(1.04,.39,1.83)],
	"fountain_water":["basin_light",Vector3(.84,1.96,2.3)],
	"fountain_stone":["calcification",Vector3(.54,1.27,3.86)]
}

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	var subjects:={}
	for obj:Node in g.city.find_children("*","GeometryInstance3D",true,false):
		var inst:=obj as GeometryInstance3D
		if inst.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
		var mat:=inst.material_override as ShaderMaterial
		if not mat or not mat.shader:continue
		var key:=mat.shader.resource_path.get_file().get_basename()
		if not LOOKS.has(key) or subjects.has(key):continue
		if key=="roof_windows" and not inst.name.begins_with("Dormer"):continue
		if key=="fountain_stone" and inst.name!="FountainBasinStone":continue
		var anchor:=inst.global_transform
		var mesh:Mesh
		if inst is MultiMeshInstance3D:
			var batch:MultiMesh=inst.multimesh
			if not batch or batch.instance_count==0:continue
			anchor=anchor*batch.get_instance_transform(0)
			mesh=batch.mesh
		elif inst is MeshInstance3D:mesh=inst.mesh
		if not mesh:continue
		var label:String=LOOKS[key][0]
		if not (mat.get_shader_parameter("finish_"+label) is Texture2D):
			push_error("Missing "+label)
			failed=true
		anchor.origin=anchor*mesh.get_aabb().get_center()
		subjects[key]=anchor.orthonormalized()
	for key in LOOKS:
		if not subjects.has(key):
			push_error("No installation of "+key)
			failed=true
			continue
		var anchor:Transform3D=subjects[key]
		var label:String=LOOKS[key][0]
		print("VIEW ",label," at ",anchor.origin)
		if key=="condenser":anchor.origin.y+=.28
		await shot(label,anchor*LOOKS[key][1],anchor.origin,44.)
	if g.tokens.is_empty():
		failed=true
	else:
		var coin:Node3D=g.tokens[0]
		coin.show()
		var focus:Vector3=coin.get_child(0).global_position
		await shot("token",focus+Vector3(.52,.12,1.26),focus,38.)
	g._start_dash()
	g.game_interface.hide()
	var found:=false
	for item in g.dash.get_children():
		if item is MeshInstance3D and item.material_override in g.dash.latex.values():
			var centre:Vector3=item.global_position
			await shot("balloons",centre+Vector3(-2.93,.34,1.51),centre,47.)
			found=true
			break
	if not found:
		push_error("No balloons in the sprint")
		failed=true
	var garage:=preload("res://scripts/showroom.gd").new()
	g.add_child(garage)
	garage.load_car(g.vehicle_obstacles[0])
	for i in 8:
		await process_frame
		RenderingServer.force_draw(false,1./30.)
	var showroom:=garage.stage.get_texture().get_image()
	if not showroom or showroom.is_empty() or showroom.save_jpg("user://turntable.jpg",.97)!=OK:failed=true
	garage.sleep()
	garage.queue_free()
	g.sound.suspend()
	RenderingServer.render_loop_enabled=true
	for frame in 8:await RenderingServer.frame_post_draw
	await create_timer(.95).timeout
	finish()
