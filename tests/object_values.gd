extends SceneTree

# Run on a real graphics device. The grid exceeds the Mac GL limit in
# 3.8.31. Include both draw paths and a second copy of the material.
const Values := preload("res://scripts/object_values.gd")
const N := 80
const HALF := (N-1)*.5
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)
	else:
		print("OK ", label)

func capture() -> Image:
	for frame in 3:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func matches(image: Image, swap: bool, dim: bool) -> bool:
	for i in N*N:
		var column := i % N
		@warning_ignore("integer_division")
		var row := i / N
		var point := Vector2((column+0.5)/N, (row+0.5)/N)
		var color := image.get_pixelv(Vector2i(point * Vector2(image.get_size())))
		var red := ((i%2)==0) != (swap and i%5==0)
		var channel := color.r if red else color.b
		if channel < 0.15 or (color.b if red else color.r) > 0.09:
			return false
		if dim != (channel < 0.7):
			return false
	return true

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(480,480)
	root.content_scale_size = root.size
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = N
	camera.position.z = 3.
	root.add_child(camera)
	var panel := QuadMesh.new()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://scripts/object_values.gdshaderinc"
OBJECT_VALUE float red OBJECT_SLOT(3) = 0.;
uniform float power = 1.;
void fragment() { ALBEDO = vec3(red,0.,1.-red) * power; }"""
	var shared := ShaderMaterial.new()
	shared.shader = shader
	panel.material = shared
	var container := Node3D.new()
	for i in N*N:
		var shape := MeshInstance3D.new()
		Values.write(shape, &"red", float(i%2==0))
		shape.mesh = panel
		if i%3==0:
			shape.material_override = shared
		@warning_ignore("integer_division")
		shape.position = Vector3(i%N-HALF, HALF-i/N, 0.)
		container.add_child(shape)
	root.add_child(container)
	check(matches(await capture(), false, false), "%d unique draws on one shared material"%(N*N))
	for i in range(0,N*N,5):
		var shape := container.get_child(i) as MeshInstance3D
		Values.write(shape, &"red", 1.0 - float(Values.read(shape, &"red")))
	shared.set_shader_parameter("power", .2)
	check(matches(await capture(), true, true), "Local and shared changes arrive together")
	# Swap geometry like a lead change in a car. Some shapes retain
	# the same base, and some switch back before the next draw.
	var spare:=shared.duplicate() as ShaderMaterial
	var new_panel:=panel.duplicate() as QuadMesh
	for i in range(0,N*N,3):
		var shape:=container.get_child(i) as MeshInstance3D
		shape.mesh=new_panel
		if i%2==0:Values.override_material(shape,spare)
		Values.override_material(shape,shared)
	check(matches(await capture(),true,true),"A refit keeps both unchanged and reassigned overrides")
	root.remove_child(container)
	root.add_child(container)
	check(matches(await capture(), true, true), "Tree re-entry restores both kinds of override")
	container.queue_free()
	await process_frame
	await process_frame
	check(Values._active.is_empty() and Values._sources.is_empty() and Values._waiting.is_empty(), "Releases all cached draws")
	if not failed:
		print("Object values renderer ", RenderingServer.get_current_rendering_method())
		print("PASS object_values")
	quit(int(failed))
