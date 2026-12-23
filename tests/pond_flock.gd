extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failed:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failed+=1
		push_error("FAIL "+what)

func step(n:int,velocity:=Vector3.ZERO)->void:
	for i in n:
		g.player.position+=velocity*.025
		g.game_time+=.025
		g.city.flock.tick(g.city,g.player.position,true,.025,g.game_time)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var f=g.city.flock
	var centre:Vector3=f.pond.global_position
	check(f.chicks.size()==6 and g.city.pond_duck.has_node("DuckPermit"),"Club story and badge match the family")
	check(f.parent.mesh==preload("res://assets/missions/Mallard.res") and f.chicks.all(func(chick):return chick.mesh==preload("res://assets/missions/Duckling.res")),"Family shares the sculpted birds and their distance meshes")
	f.reply(centre+Vector3.FORWARD*9.,0.)
	check(not f.family,"A car park away is too far")
	g.player.position=centre+Vector3.BACK*3.2
	g.gas=56.
	g.toot()
	check(f.family and is_equal_approx(g.gas,48.),"A single real fart calls them at the normal price")
	step(8)
	check(f.response==0,"Let the original sound land")
	step(85)
	check(f.response==5,"Only five peeps")
	step(70)
	check(f.response==6 and f.calls[5].stream==f.ECHO,"Sixth duck answers in kind")
	step(40,Vector3.BACK*3.5)
	step(25,Vector3.RIGHT*3.)
	step(30)
	var a:Node3D=f.chicks.front()
	var b:Node3D=f.chicks.back()
	check(a.position.x>b.position.x+.9 and a.position.z>b.position.z+.7,"Followers round a corner in single file")
	var placed:=true
	for chick:Node3D in f.chicks:
		placed=placed and chick.position.y>.06 and chick.position.y<.33 and chick.position.is_finite()
	check(placed,"Webbed feet on the garden path")
	step(230,Vector3.RIGHT*1.09)
	check(f.history.size()<69,"The trail is bounded")
	f.tick(g.city,g.player.position,false,.025,g.game_time)
	check(not f.family and f.history.is_empty() and f.chicks[0].position.distance_to(centre)<1.6,"Driving puts the family back on the water")
	f.reply(centre+Vector3.RIGHT*3.5,3.)
	f.tick(g.city,Vector3.ZERO,true,.1,4.)
	check(not f.family,"Do not teleport into a mission")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.2).timeout
	if not failed:print("PASS pond_flock")
	quit(failed)
