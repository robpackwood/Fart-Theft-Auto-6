extends SceneTree
const Plan:=preload("res://scripts/heist_floor.gd")
var issues:=0
func check(ok:bool,info:String)->void:
	if not ok:
		issues+=1
		if issues<13:print("FAIL ",info)
func _initialize()->void:
	var map:=Plan.new()
	var test:=[Plan.START,Vector2(-6.39,-2.89),Vector2(6.03,-3.12),Vector2(1.14,-4.56),Vector2(-6.8,3.22),Vector2(6.36,3.24)]
	test.append_array(Plan.PATROLS[0])
	test.append_array(Plan.PATROLS[1])
	for p:Vector2 in test:
		check(map.free_point(p),"occupied location "+str(p))
		for q:Vector2 in test:
			var path:=map.route(p,q)
			check(not path.is_empty(),"no route %s -> %s"%[p,q])
			var at:=p
			for next in path:at=map.slide(at,next-at)
			check(at.distance_to(q)<.018,"snag in %s -> %s at %s"%[p,q,at])
	var rng:=RandomNumberGenerator.new()
	rng.seed=3195
	var pos:=Plan.START
	for i in 4000:
		pos=map.slide(pos,Vector2.from_angle(rng.randf()*TAU)*.381)
		check(map.free_point(pos),"walked into furniture at "+str(pos))
	check(map.reach(Vector2(-3.,.0),Vector2(2.,.0))<.3,"saw through wall")
	check(not map.audible(Vector2(-3.,.0),Vector2(-1.,.0),3.),"hearing through wall")
	check(map.audible(Vector2(-3.,1.6),Vector2(-1.,1.6),3.),"did not hear through door")
	if issues==0:
		print(test.size()*test.size()," routes, 4000 bumps and 3 sensory tests")
		print("PASS heist_floor")
	quit(1 if issues else 0)
