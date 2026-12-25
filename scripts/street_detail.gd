extends RefCounted

# A disabled fade uses its margin for hysteresis. Only Forward+ provides
# a real transition. Keep the same screen coverage on Compatibility.
static func soften(part:GeometryInstance3D,span:float)->void:
	if part.visibility_range_end<=0.:return
	part.visibility_range_end+=span
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		part.visibility_range_end_margin=span
		part.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

# Let the detailed mesh fade over its own silhouette. A second end
# test on the detailed instance can cull it before the parent fades in.
static func grove(nearby:GeometryInstance3D,distant:GeometryInstance3D)->void:
	nearby.lod_bias=1.35
	if RenderingServer.get_current_rendering_method()!="forward_plus":return
	distant.visibility_range_begin_margin=14.
	distant.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DEPENDENCIES
	nearby.visibility_range_end=0.
	nearby.visibility_parent=nearby.get_path_to(distant)

# Apply once, after the shops, street furniture and junctions are built.
# A lot of small fittings on an open boulevard remain in the camera's
# frustum from the opposite side of the island. Keep the architecture,
# trim and skyline resident and let the renderer select the fittings.
static func prepare(city:Node3D)->void:
	for light:OmniLight3D in city.find_children("*","OmniLight3D",true,false):
		if light.distance_fade_enabled:continue
		light.distance_fade_enabled=true
		light.distance_fade_begin=maxf(64.,light.omni_range*9.)
		light.distance_fade_length=32.
	for part:GeometryInstance3D in city.find_children("*","GeometryInstance3D",true,false):
		if not part.visibility_parent.is_empty() or part.visibility_range_begin>0. or part.visibility_range_end>0.:continue
		if not (part is MeshInstance3D or part is MultiMeshInstance3D):continue
		var mat:=part.material_override
		if city.tower_trim.has(mat):continue
		# The iron guards use a standard material, so identify their
		# graded mesh before applying the generic street furniture rule.
		if part is MultiMeshInstance3D and part.multimesh and part.multimesh.mesh==preload("res://assets/detail/railing.res"):continue
		var type:=""
		if mat is ShaderMaterial and mat.shader:type=mat.shader.resource_path.get_file()
		var limit:=0.
		match type:
			# Sector meshes have author-defined reaches. A 0 end distance
			# keeps the skyline visible even on a device with deferred bounds.
			"high_street.gdshader","distant_buildings.gdshader","sky_crown.gdshader","tower_crane.gdshader","mechanical_room.gdshader","tower_frame.gdshader","civic_clock.gdshader":continue
			# Window frames and flowers have their own coarsest geometry.
			"window_surround.gdshader","windowbox.gdshader","casement.gdshader":continue
			# These pavement batches span downtown, even if their bounds
			# have not been uploaded when this pass runs.
			"road_paint.gdshader","tactile_paving.gdshader","storm_grate.gdshader","foundry.gdshader","bridge_fan.gdshader","bridge_wire.gdshader":continue
			"signal_lens.gdshader","lamplight.gdshader":limit=285.
			"contact_shadow.gdshader","signal_reflection.gdshader":limit=141.
			"parking_concrete.gdshader","street_material.gdshader","street_enamel.gdshader","static_enamel.gdshader","weathered_wood.gdshader","canvas_awning.gdshader","billboard_print.gdshader","":
				var bounds:AABB=part.global_transform*part.get_aabb()
				var span:=bounds.get_longest_axis_size()
				if span<=10. and bounds.end.y<14.:
					limit=clampf(107.+span*43.,141.,465.)
			_:
				if part is MultiMeshInstance3D:
					var bounds:AABB=part.global_transform*part.get_aabb()
					if bounds.end.y<8. and bounds.get_longest_axis_size()<14.:limit=256.
		if limit>0.:
			part.visibility_range_end=limit
			part.visibility_range_end_margin=limit*.09
			soften(part,minf(32.,limit*.13))
