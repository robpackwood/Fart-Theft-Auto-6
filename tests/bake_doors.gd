extends SceneTree

# Rebuild after modifying the coachwork, donor or wagon meshes.
# Runs in the same isolated profile as Test-GasCity.
const Driver:=preload("res://tests/test_driver.gd")
const Door:=preload("res://scripts/coach_door.gd")

func _initialize()->void:call_deferred("run")
func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Door.DATA))
	var seen:={}
	for car in g.vehicle_obstacles:
		var id:=Door.model(car)
		var key:=Door.panel_path(car,1.,0)
		if seen.has(key):continue
		seen[key]=true
		var parts:=Door.sources(car)
		for s in [-1.,1.]:
			for i in parts.size():
				var source:=parts[i]
				var result:=Door.generate(source.mesh,Door.rest(car,source),id,s)
				print(id," ",s," ",source.name," ",result.get_meta("count")," triangles, slots ",result.get_meta("moving_slots"))
				if not result.get_meta("count") or ResourceSaver.save(result,Door.panel_path(car,s,i),ResourceSaver.FLAG_COMPRESS)!=OK:
					push_error("Bad door "+str(id))
					quit(1)
					return
	print("Baked ",seen.size()," vehicles")
	g.queue_free()
	await process_frame
	await create_timer(.42).timeout
	quit(0 if seen.size()==15 else 1)
