extends Node3D

# A local ocean floor follows the camera. Its height and material use
# world coordinates, so the sand stays fixed when the patch advances.
var g:Node3D
var sea:ShaderMaterial
var lens:=Environment.new()
var previous:Environment
var air:=ShaderMaterial.new()
var floor_mesh:=MeshInstance3D.new()
var rim:=OmniLight3D.new()
var back:=OmniLight3D.new()
var submerged:=false
var opacity:=.0

func build(game:Node3D,water:ShaderMaterial)->void:
	g=game
	sea=water
	hide()
	name="Beneath the ferry"
	lens.background_mode=Environment.BG_COLOR
	lens.background_color=Color("073747")
	lens.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lens.ambient_light_color=Color("2eaabf")
	lens.ambient_light_energy=.871
	lens.fog_enabled=true
	lens.fog_density=.0971
	lens.fog_light_color=Color("07546b")
	lens.fog_light_energy=.816
	lens.fog_sky_affect=1.
	lens.fog_aerial_perspective=.153
	lens.fog_sun_scatter=.003
	lens.tonemap_mode=g.city.atmosphere.tonemap_mode
	var bed:=PlaneMesh.new()
	bed.size=Vector2(96.,96.)
	bed.subdivide_depth=86
	bed.subdivide_width=86
	floor_mesh.mesh=bed
	floor_mesh.extra_cull_margin=2.
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sand:=ShaderMaterial.new()
	sand.shader=preload("res://scripts/sea_bed.gdshader")
	sand.set_shader_parameter("shoal",preload("res://assets/materials/shoal.res"))
	sand.set_shader_parameter("silt",preload("res://assets/materials/sea_field.png"))
	sand.set_shader_parameter("bottom",preload("res://assets/materials/sand_01_diff.jpg"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		sand.set_shader_parameter("caustics",preload("res://assets/detail/sun_pool.res"))
		sand.set_shader_parameter("seashells",preload("res://assets/detail/scallops.res"))
	floor_mesh.material_override=sand
	add_child(floor_mesh)
	var school:=MultiMeshInstance3D.new()
	var drops:=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.use_custom_data=true
	drops.mesh=QuadMesh.new()
	drops.instance_count=544
	drops.custom_aabb=AABB(Vector3(-10.,-6.,-10.),Vector3(20.,12.,20.))
	var rng:=RandomNumberGenerator.new()
	rng.seed=4418
	for i in drops.instance_count:
		drops.set_instance_transform(i,Transform3D.IDENTITY)
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),.23 if i<97 else rng.randf_range(.51,1.)))
	air.shader=preload("res://scripts/dive_bubbles.gdshader")
	school.material_override=air
	school.multimesh=drops
	school.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(school)
	add_child(rim)
	add_child(back)
	rim.light_color=Color("76faff")
	rim.omni_range=7.
	rim.light_specular=.8
	back.light_color=Color("52c7ff")
	back.omni_range=4.1
	back.light_energy=.963
	back.light_specular=.59

func end()->void:
	if not submerged:return
	submerged=false
	hide()
	sea.set_shader_parameter("underwater",false)
	g.camera.environment=previous
	previous=null

func view(at:Vector3,forward:Vector2,depth:float,boost:float,clock:float)->void:
	opacity=1.-smoothstep(.085,.429,absf(depth-.51))
	if depth<=.51:
		end()
		return
	if not submerged:
		submerged=true
		previous=g.camera.environment
		g.camera.environment=lens
		sea.set_shader_parameter("underwater",true)
		show()
	var direction:=Vector3(forward.x,.0,forward.y)
	var side:=direction.cross(Vector3.UP)
	global_position=Vector3(at.x,-2.56,at.z)
	floor_mesh.global_position=Vector3(at.x,-7.46,at.z)
	air.set_shader_parameter("swimmer",global_position)
	air.set_shader_parameter("axis",forward)
	air.set_shader_parameter("jet",boost)
	rim.position=direction*1.83+Vector3.UP*1.456+side*1.027
	rim.light_energy=3.289+.496*sin(8.337*clock)
	back.position=direction*(-.477)+Vector3.UP*.941-side*1.07
	# Below the water line, the camera looks up at the belly of the boat.
	g.camera.position=global_position-direction*(1.711+boost*.391)+side*1.845-Vector3.UP*.078
	g.camera.look_at(global_position+direction*.742+Vector3.UP*.271)
	g.camera.fov=56.46+boost*3.061
