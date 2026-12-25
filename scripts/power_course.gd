extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

# The channel is aligned to the actual ladder, with a longitudinal
# coordinate s and transverse offset u. W always swims toward the plant.
const Prop:=preload("res://scripts/mission_prop.gd")
const Stage:=preload("res://scripts/power_stage.gd")
const Water:=preload("res://scripts/swim_water.gd")
const Spray:=preload("res://scripts/salt_spray.gd")
const START:=Vector2(225.,-631.)
const FOOD:=[Vector2(20.,.0),Vector2(71.,-1.4),Vector2(118.,1.8),Vector2(147.,6.2),Vector2(181.,-1.6),
		Vector2(207.,-7.8),Vector2(232.,.82),Vector2(256.,5.19),Vector2(279.,.3)]
var water:=Water.new()
var spray:=Spray.new()
var plant:Stage
var finish:=Vector2.ZERO
var distance:=.0
var axis:=Vector2.UP
var side:=Vector2.RIGHT
var crossing:=Vector2.ZERO
var delays:=Vector2.ZERO
var ferry:RefCounted
var cans:Array[MeshInstance3D]=[]
var markers:Array[MeshInstance3D]=[]
var boats:Array[Node3D]=[]
var float_positions:Array[Vector2]=[]
var clearance:=Vector2.INF
var fore:=Vector2.INF
var threat:=-1
var strike:=-1
var last_can:=-1
var missed:=0

static func point(at:Vector2,y:=.0)->Vector3:
	return Vector3(at.x,y,at.y)

static func flat(at:Vector3)->Vector2:
	return Vector2(at.x,at.z)

func along(p:Vector2)->float:return (p-START).dot(axis)
func lateral(p:Vector2)->float:return (p-START).dot(side)
func at(s:float,u:=.0)->Vector2:return START+s*axis+side*u

func build(g:Node3D,platform:Stage)->void:
	name="Offshore crossing"
	plant=platform
	add_child(water)
	water.build(g)
	add_child(spray)
	spray.build()
	ferry=water.sea.shipping
	finish=flat(plant.to_global(Stage.LIP+Vector3.BACK*.723))
	distance=finish.distance_to(START)
	axis=(finish-START).normalized()
	side=Vector2(-axis.y,axis.x)
	for k in 2:
		# Solve the intersection with the shipping lane, then arrange
		# for the next boat to pass while the player is crossing.
		var route:Curve3D=ferry.routes[k]
		var s:=52. if k==0 else 105.
		for i in 5:
			s=along(flat(route.get_closest_point(point(at(s)))))
		crossing[k]=s
		boats.append(ferry.vessels[0 if k==0 else ferry.CRAFT[0]])
		var offset:=route.get_closest_offset(point(at(s)))
		delays[k]=(offset+(52. if k==1 else .0))/float(ferry.SPEED[k])
	var enamel:=Prop.coating(true)
	for i in FOOD.size():
		var tin:=Prop.mount(self,preload("res://assets/missions/Chili.res"),enamel)
		ObjectValues.write(tin, "ink_shift",i*.2673)
		cans.append(tin)
	for lane in 2:
		var buoy:=preload("res://assets/missions/Port.res") if lane==0 else preload("res://assets/missions/Starboard.res")
		var sign:=lane*2-1
		for s:float in [crossing.x-9.,crossing.x+9.,crossing.y-12.,crossing.y+12.,162.,209.,256.,distance-13.]:
			var p:=at(s,sign*(8.73 if s>distance-18. else 15.42))
			var body:=Prop.mount(self,buoy,enamel)
			ObjectValues.write(body, "ink_shift",s*.0134)
			markers.append(body)
			float_positions.append(p)
			body.position=point(p)

func reset(stage:int,start:float)->void:
	clearance=Vector2.INF
	fore=Vector2.INF
	threat=-1
	strike=-1
	last_can=-1
	missed=0
	water.jet_age=9.
	water.clock=.0
	water.foam.reset()
	water.sea.material.set_shader_parameter("churn_area",Vector4.ZERO)
	water.tick(.0)
	spray.clear()
	for i in FOOD.size():cans[i].visible=stage<3 and FOOD[i].x>=start-1.
	for i in markers.size():markers[i].visible=stage<3
	floats(at(start))
	traffic(point(at(start)),.0 if stage==0 else start/8.2)

func floats(p:Vector2)->void:
	var time:=water.clock
	spray.tick(time)
	for i in markers.size():
		var pos:=float_positions[i]
		if p.distance_squared_to(pos)>9610.:continue
		var y:=water.height(pos)
		var body:=markers[i]
		body.position.y=y
		body.rotation.z=(water.height(pos+Vector2.RIGHT)-y)*.69
		body.rotation.x=(y-water.height(pos+Vector2.DOWN))*.69
	var ring:=Vector4.ZERO
	for i in FOOD.size():
		var tin:=cans[i]
		if not tin.visible:continue
		var pos:=at(FOOD[i].x,FOOD[i].y)
		var d:=pos.distance_squared_to(p)
		# Keep the flotation collar partly submerged at the top of its bob.
		tin.position=point(pos,(water.height(pos) if d<17424. else .0)+.078+.046*sin(time*3.76+i))
		if d<144.:ring=Vector4(pos.x,pos.y,-2.*i,1.-smoothstep(49.,144.,d))
		tin.rotation=Vector3(.126*sin(time*2.57+i),.409+.519*sin(time*1.59+i),.157*cos(time*3.026+i))
	water.sea.material.set_shader_parameter("tin_ring",ring)

func collect(p:Vector2)->int:
	for i in FOOD.size():
		if not cans[i].visible:continue
		if at(FOOD[i].x,FOOD[i].y).distance_squared_to(p)<6.25:
			cans[i].hide()
			last_can=i
			return i
		if along(p)>FOOD[i].x+10.:
			cans[i].hide()
			missed+=1
	return -1

func next_can(p:Vector2)->int:
	var s:=along(p)
	for i in FOOD.size():
		if cans[i].visible and FOOD[i].x>=s-.18:return i
	return -1

func traffic(eye:Vector3,time:float)->void:
	# With the fastest route a jet can clear the first bow. At a
	# leisurely pace it passes in front. Retrying repeats this timing.
	ferry.track(eye,-41.,time,delays-Vector2(4.133,11.573))

func collision(p:Vector2,v:Vector2)->void:
	threat=-1
	strike=-1
	for i in 2:
		clearance[i]=INF
		fore[i]=INF
		var before:=along(p)-crossing[i]
		if absf(before)>65.:continue
		var first:int=0 if i==0 else ferry.CRAFT[0]
		for j in range(first,first+ferry.CRAFT[i]):
			var ship:Node3D=ferry.vessels[j]
			if not ship.visible:continue
			var delta:=p-flat(ship.global_position)
			if delta.length_squared()>3136.:continue
			var dir:=flat(ship.global_basis.x)
			var tangent:=Vector2(-dir.y,dir.x)
			var span:=2.513 if not i else 3.489
			var width:float=ferry.KEEL[i]+.726
			var bow:=dir.dot(delta)
			var gap:=tangent.dot(delta)
			boats[i]=ship
			fore[i]=bow
			clearance[i]=gap
			# Test the next two seconds of relative movement for a horn.
			var relative:Vector2=v-dir*absf(ferry.SPEED[i])
			var approach:=clampf(-delta.dot(relative)/maxf(relative.length_squared(),.001),.0,2.28)
			var near:=delta+relative*approach
			if absf(near.dot(dir))<width+1.53 and absf(near.dot(tangent))<span+2.04:
				threat=i
			if absf(bow)<width and absf(gap)<span:strike=i
			break

func constrain(p:Vector2)->Vector2:
	var s:=clampf(along(p),.0,distance)
	var limit:=lerpf(26.,.68,smoothstep(distance-37.,distance,s))
	var u:=clampf(lateral(p),-limit,limit)
	var result:=at(s,u)
	# Keep the swimmer on the seaward side of the fenders even on a
	# diagonal approach. They narrow to the rails at the very end.
	if s>distance-6.:
		var local:=plant.to_local(point(result))
		var gap:=local.z-Stage.LIP.z
		local.x=clampf(local.x,Stage.LIP.x-1.083,Stage.LIP.x+1.083) if gap<3.43 else local.x
		local.z=maxf(Stage.LIP.z+.485,local.z)
		result=flat(plant.to_global(local))
	return result
