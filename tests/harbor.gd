extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Island := preload("res://scripts/island.gd")
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,msg:String)->void:
	if ok:print("OK ",msg)
	else:
		push_error(msg)
		failures+=1

func hardware(fleet:RefCounted)->void:
	var seen:=0
	for k in 2:
		var ship:ArrayMesh=fleet.HULLS[k]
		var box:=ship.get_aabb()
		var counts:PackedInt32Array=ship.get_meta("indices")
		var levels:Array=ship.get("_surfaces")[0].get("lods",[])
		var valid:=ship.get_surface_count()==1 and levels.size()==4 and counts.size()==3
		if valid:
			valid=counts[0]==ship.surface_get_array_index_len(0) and counts[0]<186000
			valid=valid and counts[1]<counts[0] and counts[2]<counts[0]*.10 and counts[2]<15000
		check(valid,"Both lower hull levels share one draw on "+ship.resource_name)
		check(absf(box.end.x-fleet.KEEL[k])<.12 and absf(box.position.x+fleet.KEEL[k])<.58 and box.position.y<-1.,"Bow, stern and propeller clearance on "+ship.resource_name)
		var a:=ship.surface_get_arrays(0)
		var slots:={}
		var pilot:=AABB()
		var face:=0
		for i in a[Mesh.ARRAY_INDEX]:
			var code:=roundi(a[Mesh.ARRAY_TEX_UV2][i].x)
			slots[code]=true
			if code==17:
				var pt:Vector3=a[Mesh.ARRAY_VERTEX][i]
				pilot=AABB(pt,Vector3.ZERO) if face==0 else pilot.expand(pt)
				face+=1
		check(slots.size()==17 and not slots.has(12),"Solid surfaces have no closed bridge panes on "+ship.resource_name)
		var glass:ArrayMesh=ship.get_meta("panes")
		check(glass.surface_get_array_index_len(0)>150 and glass.get_aabb().has_point(pilot.get_center()) and face>3000,"Fitted helmsman inside clear bridge on "+ship.resource_name)
		for i in fleet.CRAFT[k]:
			if fleet.vessels[seen].mesh!=ship or fleet.vessels[seen].get_node("Cabin glass").mesh!=glass:valid=false
			seen+=1
		check(valid,"All vessels on the route reuse "+ship.resource_name)

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	var beach:=Node3D.new()
	root.add_child(beach)
	var island:=Island.new()
	var sea:=island.ocean
	sea.build(beach,island)
	var fleet:=sea.shipping
	hardware(fleet)
	var obstacles:=PackedVector2Array()
	for i in 6:obstacles.append(Island.shore(PI*.48+.047*(i-2),-26.-13.5*(i%3)))
	for i in 7:obstacles.append(Island.shore(PI+(i-3)*.094,-65.-41.*(i%2)))
	var total:=get_node_count()
	check(fleet.vessels.size()==18 and not fleet.nearby,"Ships are parked on startup")
	for k in 2:
		var route:=fleet.routes[k]
		var duration:=route.get_baked_length()/absf(fleet.SPEED[k])
		var fixed:=INF
		var dry:=INF
		var max_error:=0.
		var valid:=true
		var wake_error:=.0
		var bend:=.0
		var last:=fleet.position_at(k,0,0.)
		for sample in range(1,ceili(duration/.15)+2):
			var t:=sample*.15
			var at:=fleet.position_at(k,0,t)
			var p:=Vector2(at.x,at.z)
			dry=minf(dry,-Island.inland(p))
			for danger in obstacles:fixed=minf(fixed,p.distance_to(danger))
			max_error=maxf(max_error,absf(at.distance_to(last)/.15-absf(fleet.SPEED[k])))
			if sample%7==0:
				var shore:=Island.shore(p.angle(),39.)
				fleet.track(Vector3(shore.x,4.,shore.y),39.,t)
				var frame:Vector4=sea.material.get_shader_parameter("skiff" if k==0 else "ferry")
				valid=valid and Vector2(frame.x,frame.y).distance_to(p)<.01 and Vector2(frame.z,frame.w).dot((p-Vector2(last.x,last.z)).normalized())>.98
				valid=valid and fleet.shown>0 and fleet.shown<9
				var path:PackedVector4Array=sea.material.get_shader_parameter("skiff_path" if k==0 else "ferry_path")
				valid=valid and path.size()==9
				for j in path.size():
					var previous:=fleet.position_at(k,0,t-10.*j/absf(fleet.SPEED[k]))
					var history:=Vector2(path[j].x,path[j].y)
					wake_error=maxf(wake_error,history.distance_to(Vector2(previous.x,previous.z)))
					if j==4:bend=maxf(bend,absf((p-history).angle_to(Vector2(frame.z,frame.w))))
			last=at
		print("Lane ",k," clearance ",fixed," from land ",dry," speed error ",max_error)
		check(fixed>fleet.KEEL[k]+9. and dry>20.,"Lane clears headlands, yachts and turbine bases")
		check(max_error<.23,"Speed stays consistent around the seam")
		check(valid,"A stable subset tracks the shore and supplies correctly oriented wakes")
		print("Wake sample error ",wake_error," departure from tangent ",rad_to_deg(bend))
		check(wake_error<.003 and bend>.17,"Eighty metres of wake follow the actual track, including the route seam")
	sea.weather(true)
	check(fleet._paint.get_shader_parameter("storm")==true,"Storm moves hulls with the sea")
	fleet.track(Vector3.ZERO,700.,1200.)
	check(not fleet.nearby and fleet.shown==0 and not fleet.vessels[0].is_visible_in_tree() and sea.material.get_shader_parameter("skiff")==Vector4.ZERO and sea.material.get_shader_parameter("ferry")==Vector4.ZERO,"Inland view retires boats and clears water effects")
	check(total==get_node_count(),"No objects accumulate over complete circuits")
	beach.free()
	if failures==0:print("PASS harbor")
	quit(1 if failures else 0)
