extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failed:=false

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error("FAIL "+label)

func _initialize()->void:call_deferred("run")

func convoy(hz:int,offset:bool)->void:
	var gang:=g.pursuit
	var dt:=1./hz
	var target:=g.player_car
	var start:=Vector3(1.46,.0,45.)
	target.transform=Transform3D(Basis.IDENTITY,start)
	target.show()
	g.current_car=target
	g.heat=5.5
	g.vehicle_obstacles.assign([target])
	for i in 3:
		var u:=gang.team[i]
		gang._park(g,u)
		u.showing=true
		u.arriving=false
		u.seen=true
		u.car.show()
		u.car.transform=target.transform
		u.car.position.z+=12.+10.*i
		if offset and i==2:u.car.position.x=-1.447
		u.car.set_meta("road_speed",22.+i)
		g.vehicle_obstacles.append(u.car)
	var last:=18.
	var closest:=Vector3.ONE*90.
	var peak:=.0
	var backs:=0
	var arrest:=false
	for i in hz*7:
		var t:float=float(i)/hz
		var speed:=maxf(.0,18.-maxf(.0,t-2.35)*13.)
		target.position.z-=(speed+last)*.5*dt
		last=speed
		target.set_meta("speed",speed)
		target.set_meta("wake_velocity",Vector3.FORWARD*speed)
		g.player.position=target.position
		g.game_time+=dt
		gang.age+=dt
		for k in 3:
			var u:=gang.team[k]
			var old:=u.car.position
			var hit:=gang._chase(g,u,k,target,dt)
			if hit:arrest=true
			if u.back>.0:backs+=1
			var step:=old.distance_to(u.car.position)/dt
			peak=maxf(peak,step)
		for k in 3:
			var car:=gang.team[k].car
			for j in k+1:
				var other:Node3D=g.vehicle_obstacles[j]
				closest[k]=minf(closest[k],car.position.distance_to(other.position))
	var label:=" at %d Hz offset %s"%[hz,offset]
	check(closest.x>=4.85 and closest.x<5.65 and arrest,"Lead vehicle can arrest without contact"+label)
	check(closest.y>6. and closest.z>5.9,"No bumper contact between units"+label)
	check(backs==0 and peak<27.,"No reversing or movement spikes"+label)
	for u in gang.team:
		check(absf(float(u.car.get_meta("road_speed")))<.1,"Stopped behind the player"+label)
	var end:=PackedVector3Array()
	for u in gang.team:end.append(u.car.position-target.position)
	print("TURNS ",hz," staggered ",offset," closest ",closest," reverse ticks ",backs," peak ",peak," arrest ",arrest," end ",end)
	for u in gang.team:gang._park(g,u)

func junction()->void:
	var gang:=g.pursuit
	var one:=gang.team[0]
	var two:=gang.team[1]
	var a:=one.car
	var b:=two.car
	one.showing=true
	two.showing=true
	a.show()
	b.show()
	a.transform=Transform3D(Basis.IDENTITY,Vector3.BACK*12.)
	b.transform=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3.LEFT*12.)
	for car in [a,b]:car.set_meta("road_speed",17.)
	var speed:=one.spacing.limit(gang.team,a,21.,1.)
	var follow:=two.spacing.limit(gang.team,b,21.,1.)
	check(speed==21. and follow<13. and two.spacing.crossing and two.spacing.ahead==a,"Simultaneous arrivals give way in dispatch order")
	b.position.x=-5.6
	check(one.spacing.limit(gang.team,a,21.,1.)<13. and two.spacing.limit(gang.team,b,21.,1.)==21.,"Closer vehicle keeps priority")
	b.position.x=5.6
	check(one.spacing.limit(gang.team,a,21.,1.)==21. and not one.spacing.yielding,"The crossing clears")
	b.transform=Transform3D(Basis.IDENTITY,Vector3.BACK*3.)
	b.set_meta("road_speed",.0)
	check(one.spacing.limit(gang.team,a,21.,1.)<10. and one.spacing.ahead==b,"Brake behind a stopped unit")
	b.set_meta("stolen",true)
	check(one.spacing.limit(gang.team,a,21.,1.)==21.,"Do not treat a stolen vehicle as backup")
	b.remove_meta("stolen")
	b.hide()
	check(one.spacing.limit(gang.team,a,21.,1.)==21.,"Released units do not block the road")
	for u in gang.team:gang._park(g,u)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	for car in g.vehicle_obstacles:car.hide()
	for person in g.people:person.position=Vector3(65.,0.,65.)
	for hz in [20,60,120]:
		for offset in [false,true]:convoy(hz,offset)
	junction()
	g.current_car=null
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS convoy")
	quit(int(failed))
