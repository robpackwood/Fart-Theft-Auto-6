extends SceneTree

# A driver following the street grid through ordinary traffic, including
# the getaway loop. Only steer and use the pedals and game actions.
class Driver extends "res://tests/test_driver.gd":
	var steer := .0
	var gas_pedal := .0
	func axis(id:JoyAxis) -> float:
		match id:
			JOY_AXIS_TRIGGER_RIGHT:return maxf(gas_pedal,0.)
			JOY_AXIS_TRIGGER_LEFT:return maxf(-gas_pedal,0.)
			JOY_AXIS_LEFT_X:return steer
		return 0.
var g:Driver
var job:RefCounted
func _initialize():call_deferred("test")
func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(2373)
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	job=g.lunch
	job.start()
	for i in 3:
		if not job.board.visible:break
		job.board.slips[i].pressed.emit()
		print("start ",i," at ",job.cart.position)
		await road(i)
		if job.active:break
	var passed:bool = job.total==3 and job.gold.count(true)==3 and g.pursuit.escapes>=1
	var badge:int=g.bumper_stickers.LUNCH_STICKER
	var loaded:=preload("res://scripts/lunch_rush.gd").new()
	loaded.setup(g)
	passed=passed and loaded.gold.count(true)==3 and badge in g.bumper_stickers.unlocked(g) and job.cart.get_meta("sticker",-1)==badge
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.25).timeout
	if passed:print("PASS lunch_drive")
	else:push_error("Delivery run did not complete all three jobs cleanly")
	quit(0 if passed else 1)

func road(id:int) -> void:
	var route:Array=[
		[Vector2(0,-24),Vector2(-1.55,0),Vector2(-1.55,114),Vector2(-1.55,126)],
		[Vector2(92,-24.25),Vector2(90.65,0),Vector2(90.65,116.45),Vector2(103.2,116.45)],
		[Vector2(23,-24),Vector2(21.55,0),Vector2(21.55,70.47),Vector2(93.55,70.47),Vector2(93.55,21.55),Vector2(105,21.55)]
	][id]
	route[-1]=Vector2(job.curb.x,job.curb.z)
	var idx:=0
	var car:Node3D=job.cart
	var origin:=Vector2(car.position.x,car.position.z)
	var slow:=0.
	var boosted:=false
	var dt:=1./30.
	for t in 1050:
		var p:=Vector2(car.position.x,car.position.z)
		var point:Vector2=route[idx]
		var v:float=car.get_meta("speed",0.)
		var gap:=p.distance_to(point)
		var remain:float=job.distance()
		var advance:float=clampf(v*.27+2.7,3.7,6.6)
		while idx<route.size()-1 and (gap<advance or (p-point).dot(point-origin)>.0):
			idx+=1
			origin=point
			point=route[idx]
			gap=p.distance_to(point)
		var q:=Geometry2D.get_closest_point_to_segment(p,origin,point)
		var aim:=q.move_toward(point,advance)
		var error:=angle_difference(car.rotation.y,atan2(p.x-aim.x,p.y-aim.y))
		var final:=idx==route.size()-1
		var cap:=27. if id==2 else 18.5
		if id==1 and remain<51.:cap=7.6
		var entry:=8. if not final else 0.
		# Let cross traffic clear the first junction on the getaway.
		# Save the fart boost for the long straight toward the next turn.
		if id==2 and idx==1:cap=entry
		var safe:=sqrt(maxf(0.,(gap-advance)*28.+entry*entry))
		var target:=minf(cap,safe)
		if absf(error)>.49:target=minf(target,7.5)
		g.steer=clampf(-error*2.71,-1.,1.)
		g.gas_pedal=clampf((target-v)*.43,-1.,1.)
		if final and remain<4.9:
			g.keys=[KEY_SPACE]
			g.gas_pedal=0.
			g.steer=0.
		else:g.keys=[]
		if t==12 and id==2:g.honk()
		if id==2 and idx>=2 and not boosted:
			g.toot()
			boosted=true
		g._process(dt)
		if remain<4.9 and job.speed()<1. and id==0 and job.warmth<50.:g.toot()
		if job._ready_to_serve() and job.bullseye():
			g.read_review()
			if job.serving:
				print("SERVED ",id," at ",car.position," time ",job.elapsed," clean ",job.clean)
				g.keys=[]
				job.skip()
				return
		if absf(v)<.5 and t>10 and remain>=4.9:slow+=dt
		else:slow=.0
		if t%30==0:await process_frame
		if slow>2. or job.elapsed<.01:
			print("STOPPED ",id," at ",car.position)
			return
	print("DIDN'T MAKE IT ",id," at ",car.position)
