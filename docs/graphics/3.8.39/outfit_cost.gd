extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Tailor:=preload("res://scripts/citizen_tailor.gd")

func _initialize()->void:call_deferred("run")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var bank:RefCounted=g.art.residents
	var skin:Skin=g.people[0].get_meta("actor_model").find_children("*","MeshInstance3D",true,false)[0].skin
	var vertices:=0
	var triangles:=0
	var keys:Array=bank.builds.keys()
	keys.sort()
	for key:Vector3i in keys:
		var mesh:ArrayMesh=bank.builds[key]
		vertices+=mesh.surface_get_array_len(0)
		triangles+=mesh.surface_get_array_index_len(0)/3
	print("CUTS ",keys)
	for person:Node3D in g.people+g.island_crowds._resting:
		var id:int=person.get_meta("index")
		if not ((id>=14 and id<64) or (id>=408 and id<444)):continue
		var part:MeshInstance3D=person.get_meta("actor_model").find_children("*","MeshInstance3D",true,false)[0]
		var index:Vector3i=part.get_meta("cut")
		var coat:ShaderMaterial=person.get_meta("clothing")
		var old:=Tailor.pattern(6 if coat.get_shader_parameter("freight_worker") else id%6,coat.get_shader_parameter("raincoat"))
		print("RESIDENT ",id," ",index.x," ",index.y," ",index.z," ",old)
	for i in 3:
		var start:=Time.get_ticks_usec()
		for key:Vector3i in keys:
			var piece:=Tailor.new().make(bank.original,skin,key.x,key.y==1,key.z)
			if piece.surface_get_array_len(0)!=bank.builds[key].surface_get_array_len(0):
				push_error("Unexpected cache entry")
		print("RESULT ",i," ",keys.size()," ",vertices," ",triangles," ",(Time.get_ticks_usec()-start)*.000001)
	g.queue_free()
	await process_frame
	await create_timer(.38).timeout
	print("PASS outfit cost")
	quit()
