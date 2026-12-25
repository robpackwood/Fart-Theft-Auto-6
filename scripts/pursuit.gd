extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

const Units := preload("res://scripts/units.gd")

# Three persistent vehicles. All use the same traffic collision, wheel,
# impact, weather, river and rollover logic as the civilian fleet.
const Effects:=preload("res://scripts/patrol_effects.gd")
const Depot:=preload("res://scripts/motor_pool.gd")
const Foot:=preload("res://scripts/foot_patrol.gd")
const Press:=preload("res://scripts/press.gd")
const REPORTS:=[
	"Unit Two, that backfire came from inside the pants.",
	"Send backup. Unit Two's windows are stuck shut.",
	"All units, windows UP. It's worse outside."
]

const COUGHS:=[
	"Dispatch, I’ve lost the car. I can still taste it.",
	"That got through two air filters and a moustache.",
	"I need a new cabin filter. And a new cabin.",
	"Cancel the sniffer dog. He just quit.",
	"Is it too late to put in for bicycle duty?"
]

class Unit:
	var support:=preload("res://scripts/patrol_support.gd").new()
	var spacing:=preload("res://scripts/patrol_spacing.gd").new()
	var car:Node3D
	var flash:Node3D
	var cockpit:Node3D
	var officer:=Foot.new()
	var post:Depot.Station
	var arriving:=false
	var call:=Vector3.INF
	var returning_to:=Vector3.INF
	var leg:=0
	var route:=PackedVector2Array()
	var target:=Vector3.ZERO
	var waiting:=0.
	var delay:=0.
	var back:=0.
	var steering:=0.
	var stagger:=0.
	var showing:=false
	var lost:=0.
	var quiet:=false
	var seen:=false
	var cough:=0.
	var recovering:=0.
	var intake:=Vector3.INF

# The report stays pinned to one street until there's a new sighting.
var center:=Vector3.INF
var radius:=48.
var outside:=false
var base_heat:=0.
var calling:Label3D
var caller:Node3D
var witnesses:=preload("res://scripts/witness_call.gd").new()
var phone_time:=.0
var pending:=.0
var scene:=Vector3.ZERO
var reason:=""
var report_time:=.0
var reports:=0
var searching:=false

static func rating(value:float)->int:
	return clampi(floori(value),0,5)

func tense()->bool:
	return active and not outside

func _log(g:Node3D,where:Vector3)->void:
	center=Vector3(where.x,0.,where.z)
	search=0.
	searching=false
	outside=false
	base_heat=g.heat

func _cancel_call()->void:
	if calling:calling.hide()
	caller=null
	phone_time=0.
	pending=0.

func _witness(g:Node3D,where:Vector3)->Node3D:
	var best:Node3D
	var distance:=22.*22.
	for person:Node3D in g.people:
		var d:=person.position.distance_squared_to(where)
		if d>=distance or not person.visible or g.injuries.is_active(person) or person==g.boxing.rival:continue
		if not g._street_visible(where,person.position,.91):continue
		distance=d
		best=person
	return best

func incident(g:Node3D,amount:float,where:Vector3,what:String,driver:=false)->bool:
	if g.wedding.active or g.dash.active or g.immersion.active or g.campaign.race.active or (g.tax.active and g.tax.stage!=3):return false
	for u in team:
		if u.showing and not u.quiet and u.seen:
			report(g,amount)
			return true
	if driver:
		reports+=1
		report(g,amount+pending)
		if is_instance_valid(caller):witnesses.interrupt(caller)
		_cancel_call()
		_log(g,where)
		reason=what
		report_time=2.2
		return true
	var witness:=_witness(g,where)
	if not witness:return false
	if pending==0.:
		phone_time=.54
		caller=witness
		witnesses.dial(caller)
		reason=what
		scene=where
	pending=minf(6.,pending+amount)
	return true

func _calls(g:Node3D,dt:float)->void:
	witnesses.step(g,dt)
	report_time=maxf(.0,report_time-dt)
	if pending==.0:return
	var speaker:=witnesses.speaker(caller) if is_instance_valid(caller) else null
	if speaker and speaker.visible and speaker.position.distance_squared_to(scene)<26.*26.:
		if not calling:
			calling=g.city._sign(g,"CALLING…",Vector3.ZERO,32,Press.MANGO)
			calling.pixel_size=.006
			calling.outline_size=8
			calling.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			calling.visibility_range_end=23.
		calling.position=speaker.position+Vector3.UP*(2.18+g.Relief.ground(speaker.position))
		calling.show()
	elif calling:calling.hide()
	phone_time-=dt
	if phone_time>.0:return
	reports+=1
	var confirmed:=active and not searching
	report(g,pending)
	if not confirmed:_log(g,scene)
	report_time=2.4
	if not g.wedding.active and not g.tax.active and g.heat>=1.:
		var words:String=LINES[(reports-1)%LINES.size()]
		var spoken:float=g.game_interface.overheard("CALLER   /   "+reason,words,speaker)
		witnesses.answer(speaker,words,spoken)
	_cancel_call()

const LINES:=[
	"Hello? I’d like to report a hit and a very long squeak.",
	"It was the one with the personal fog machine.",
	"Could you send a car? And a clean pair of nostrils?",
	"Yes, I’m sure. The pigeons went home on foot."
]

var team:Array[Unit]=[]
var active:=false
var peak:=0.
var age:=0.
var search:=0.
var span:=0.
var next_car:=0.
var count:=0
var escapes:=0
var last_dispatch:=-1
var deadline:=.0
var dispatched:=false
var dusted:=0
var dust_time:=0.
var last_quip:=0
var card:Control
var caption:Label
var bar:ColorRect
var back:ColorRect
var bearing:Polygon2D
var tag:Label

func setup(g:Node3D)->void:
	for id in 3:
		var unit:=Unit.new()
		team.append(unit)
		if id==0:
			unit.car=g.police
			unit.flash=g.patrol_effects
		else:
			unit.car=g.make_car(g.POLICE_START,Color("e8eef6"),false,7 if id==1 else 1,"PATROL")
			g.cars.pop_back()
			g.vehicle_obstacles.append(unit.car)
			unit.flash=Effects.new()
			unit.car.add_child(unit.flash)
		var car:=unit.car
		car.hide()
		car.set_meta("patrol",true)
		unit.cockpit=car.get_node("Cockpit")
		g.far_vehicles.decorate(car,3)
		for body:MeshInstance3D in [car.get_meta("cabin_glass"),car.get_node("StreetBody")]:
			ObjectValues.write(body, "sedan_livery",3)
		var h:float=[1.437,1.786,1.243][id]
		unit.flash.setup_car(h,id,g.city)
		unit.officer.setup(g,car,id)
		unit.cockpit.assign_patrol(g.art.cabin_parts,unit.officer)
		# Door and hood decals are painted into the clearcoat on both LODs.
		car.get_node("LicensePlate").set_meta("unit",id)

func build_ui(g:Node3D)->void:
	card=Press.card(g.game_interface.gameplay,Rect2(1004,210,250,58))
	Press.strip(card,Rect2(0,0,250,52),Color("0b1229ea"),9)
	tag=Press.text(card,"",Rect2(36,2,202,20),12,Press.MANGO,false,HORIZONTAL_ALIGNMENT_RIGHT)
	caption=Press.text(card,"",Rect2(8,19,230,29),18,Press.PAPER,true,HORIZONTAL_ALIGNMENT_RIGHT)
	back=ColorRect.new()
	back.color=Color("382e51")
	back.position=Vector2(7,50)
	back.size=Vector2(230,4)
	card.add_child(back)
	bearing=Press.shape(card,PackedVector2Array([Vector2(0,-10),Vector2(8,8),Vector2(0,4),Vector2(-8,8)]),Press.MINT)
	bearing.position=Vector2(24,14)
	bar=ColorRect.new()
	bar.size=back.size
	back.add_child(bar)
	card.hide()

func pause(enabled:bool)->void:
	for unit in team:
		unit.flash.update(unit.showing and not unit.quiet,age,enabled or unit.officer.visible)

func reset(g:Node3D)->void:
	witnesses.reset()
	_cancel_call()
	center=Vector3.INF
	outside=false
	searching=false
	report_time=0.
	active=false
	age=0.
	search=0.
	span=0.
	peak=0.
	next_car=0.
	count=0
	dusted=0
	dust_time=0.
	last_dispatch=-1
	deadline=.0
	dispatched=false
	if card:card.hide()
	for unit in team:
		_park(g,unit)
	for post:Depot.Station in g.depot.posts:
		if post.opening>0.:post.shutter(.0)
	g.route_timer=0.
	g.arrest_timer=0.
	g.patrol_route.clear()

func take_car(g:Node3D,car:Node3D)->void:
	for u in team:
		if u.car!=car:continue
		_release_gate(u)
		u.support.release(g,car)
		u.flash.update(false,0.,false)
		u.showing=false
		u.quiet=false
		u.seen=false
		u.cough=.0
		u.recovering=.0
		u.intake=Vector3.INF
		u.route.clear()
		if u.officer.visible:
			u.officer.stranded=true
			car.remove_meta("on_foot")
		u.cockpit.patrol_pose(.0,.0,1.)
		g.arrest_timer=.0
		next_car=.0
		return

func _park(g:Node3D,unit:Unit)->void:
	var car:=unit.car
	_release_gate(unit)
	unit.post=null
	unit.arriving=false
	unit.call=Vector3.INF
	unit.returning_to=Vector3.INF
	unit.officer.remove()
	g.wrecks.release(car)
	if car.has_meta("stolen"):g.street_keys.restore_ai(g,car)
	unit.flash.update(false,0.,false)
	g.rollovers.reset(car)
	g.pushes.reset(car)
	g.vehicle_effects._finish_jolt(car)
	g.vehicle_effects.brake_lamps(car,false)
	g.vehicle_effects.reverse_lamps(car,false)
	g.vehicle_effects.running_lamps(car,false,false)
	car.set_meta("road_speed",0.)
	car.set_meta("wake_velocity",Vector3.ZERO)
	car.remove_meta("tire_sample")
	car.hide()
	unit.showing=false
	unit.seen=false
	unit.cough=0.
	unit.recovering=0.
	unit.intake=Vector3.INF
	unit.cockpit.patrol_pose(0.,0.,1.)
	unit.quiet=false
	unit.target=Vector3.ZERO
	unit.back=0.
	unit.steering=0.
	unit.waiting=0.
	unit.spacing.clear()
	unit.support.release(g,car)
	unit.delay=.0
	unit.stagger=0.
	unit.lost=0.
	unit.route.clear()

func report(g:Node3D,amount:float)->void:
	# Let staged performances and their checkpoint rules run independently.
	if g.wedding.active or g.dash.active or g.immersion.active or g.campaign.race.active:return
	g.heat=minf(6.,g.heat+amount)
	_log(g,g.current_car.position if g.current_car else g.player.position)

func _respond(g:Node3D,id:int)->bool:
	var unit:=team[id]
	var car:=unit.car
	var response:Depot.Response=g.depot.closest(center,car)
	var post:=response.station
	if not post:return false
	post.busy=true
	unit.post=post
	unit.arriving=true
	unit.route=response.path
	unit.leg=0
	unit.call=center
	if not dispatched:
		# A suspect waiting at the scene should see a real response even
		# when the route crosses the river. Leaving the radius always starts
		# the escape countdown; a blocked road can never trap the player.
		dispatched=true
		deadline=age+clampf(3.+response.length/11.,4.,36.)
	g.bodywork.restore(car)
	car.rotation=Vector3(0.,atan2(-post.out.x,-post.out.z),0.)
	car.position=post.threshold-post.out*2.83
	car.reset_physics_interpolation()
	car.set_meta("road_speed",.0)
	car.set_meta("leaving_garage",true)
	car.show()
	unit.showing=true
	unit.quiet=false
	unit.stagger=.0
	unit.waiting=.0
	unit.flash.update(true,age,false)
	if not g.wedding.active and id>last_dispatch:
		last_dispatch=id
		if id>0 or g.heat>=1.5:g.game_interface.overheard("DISPATCH",REPORTS[id])
	return true

func _release_gate(u:Unit)->void:
	if not u.car.has_meta("leaving_garage"):return
	u.car.remove_meta("leaving_garage")
	u.post.busy=false
	u.waiting=.0

# The car starts completely behind the roller door. Move straight through
# its own building envelope until the rear bumper clears it. Traffic and
# pedestrians still have priority over the driveway during the manoeuvre.
func _pull_out(g:Node3D,u:Unit,dt:float)->bool:
	var car:=u.car
	var post:=u.post
	var offset:=car.position-post.threshold
	var travel:=offset.dot(post.out)
	if travel>=2.81 or travel< -2.9 or absf(offset.cross(post.out).y)>.1 or g.rollovers.is_active(car) or car.has_meta("burning"):
		_release_gate(u)
		u.arriving=false
		return false
	if post.opening<.45:return true
	if u.waiting>1.7:
		# A moving obstruction can enter a previously clear driveway. Back
		# into the building before giving the job to a different garage.
		var reverse:=maxf(.0,minf(travel+2.83,dt*2.6))
		car.position-=post.out*reverse
		car.set_meta("road_speed",-2.6)
		car.set_meta("wake_velocity",-post.out*2.6)
		g.vehicle_effects.reverse_lamps(car,true,g.city.night)
		g._animate_wheels(car,-reverse,.0,dt)
		if travel-reverse<= -2.829:_park(g,u)
		return true
	if not g.depot.open_drive(post,car):
		car.set_meta("road_speed",.0)
		car.set_meta("wake_velocity",Vector3.ZERO)
		u.waiting+=dt
		return true
	u.waiting=.0
	# Set the steering while the rear bumper clears the door. Otherwise
	# the rack slew and entry speed carry a right turn into oncoming traffic.
	var target_speed:=8.1
	if u.route.size()>=2:
		var direction:=u.route[1]-u.route[0]
		var turn:=post.out.cross(Vector3(direction.x,0.,direction.y).normalized()).y
		if absf(turn)>.75:
			target_speed=minf(target_speed,sqrt(15.*g.city.road_grip()*3.42))
			if travel>1.12:
				u.steering=move_toward(u.steering,signf(turn),dt*5.6)
	var pace:=move_toward(float(car.get_meta("road_speed",.0)),target_speed,dt*11.5)
	var motion:=minf(2.81-travel,pace*dt)
	car.position+=post.out*motion
	car.set_meta("road_speed",pace)
	car.set_meta("wake_velocity",post.out*pace)
	g._animate_wheels(car,motion,-u.steering,dt)
	if travel+motion>=2.809:
		_release_gate(u)
	return true

# Keep the assigned road while the report stays on the same block.
func _follow_road(g:Node3D,u:Unit,goal:Vector3,top:float,dt:float)->bool:
	const TURN_IN:=4.78
	var pos:=u.car.position
	if pos.distance_squared_to(goal)<11.*11.:return false
	var here:=Vector2(pos.x,pos.z)
	if u.call.distance_squared_to(goal)>8.*8.:
		var grid:AStarGrid2D=g.city.island.routes()
		u.route=g.depot.road_path(g._patrol_cell(pos,grid),g._patrol_cell(goal,grid))
		u.call=goal
		u.leg=0
	var route:=u.route
	while u.leg<route.size() and here.distance_squared_to(route[u.leg])<TURN_IN*TURN_IN:
		u.leg+=1
	if u.leg>=route.size():return false
	var end:=u.leg
	if end>0:
		var dir:=(route[end]-route[end-1]).normalized()
		while end+1<route.size() and end<u.leg+5 and dir.dot((route[end+1]-route[end]).normalized())>.93:
			end+=1
		# Reserve a little of the turn-in distance to wind on steering.
		# Wet pavement limits cornering speed as well as braking.
		if end+1<route.size() and dir.dot((route[end+1]-route[end]).normalized())<.8:
			var room:=maxf(.0,here.distance_to(route[end])-TURN_IN)
			top=minf(top,sqrt(g.city.road_grip()*(15.*(TURN_IN-.94)+2.*15.*room)))
	var aim:=Vector3(route[end].x,.0,route[end].y)
	_drive(g,u,aim,top,dt)
	return true

func _next_turn(g:Node3D,u:Unit,goal:Vector3,clear:bool,dt:float)->Vector3:
	var car:=u.car
	# A driver can see past a pole that would catch the front bumper.
	# Stay on the road until the cruiser fits or is already alongside.
	if clear and car.position.distance_squared_to(goal)>6.*6.:
		clear=g.city.prop_path_clear(car.position,goal,g.city.vehicle_half_width(car),true)
	if clear:
		u.stagger=0.
		return goal
	u.stagger-=dt
	if u.stagger<=0.:
		var grid:AStarGrid2D=g.city.island.routes() if g.crosses_island(car.position,goal) else g.patrol_grid
		var from:Vector2i=g._patrol_cell(car.position,grid)
		var end:Vector2i=g._patrol_cell(goal,grid)
		u.route=grid.get_point_path(from,end,true)
		u.stagger=.34
		u.target=goal
		# Look through successive open cells on a straight. Replanning
		# every few tenths keeps curved roads smooth and avoids sharp turns.
		if u.route.size()>1:
			var step:=u.route[1]-u.route[0]
			var index:=1
			for i in range(2,mini(6,u.route.size())):
				if (u.route[i]-u.route[i-1]).normalized().dot(step.normalized())<.87:break
				index=i
			var at:=u.route[index]
			u.target=Vector3(at.x,0.,at.y)
	if car.position.distance_squared_to(u.target)<4.:u.stagger=0.
	return u.target

# Distance to a crossing driver's yield point. Both rays are in street
# space, so this works on two-way roads and the diagonal island approaches.
# Skip traffic already committed to the intersection. Stopping there would
# put a waiting car directly across the open lane.
func crossing_room(car:Node3D,direction:Vector3,room:float)->float:
	for unit in team:
		if not unit.showing or unit.quiet or unit.back>0. or unit.car.has_meta("rolling"):continue
		var patrol:=unit.car
		var offset:=car.position-patrol.position
		if offset.length_squared()>54.*54.:continue
		var lateral:=patrol.basis.x
		var across:=lateral.dot(direction)
		if absf(across)<.66:continue
		var crossing:=-offset.dot(lateral)/across
		if crossing<3.97 or crossing>15.:continue
		var speed:=float(patrol.get_meta("road_speed",0.))
		if speed<2.:continue
		var along:=(offset+direction*crossing).dot(-patrol.basis.z)
		if along< -3.6 or along>minf(52.,speed*1.43+7.5):continue
		room=minf(room,maxf(0.,crossing-5.45))
	return room

func _drive(g:Node3D,u:Unit,to:Vector3,top:float,dt:float)->void:
	var car:=u.car
	var before:=car.position
	g._carry_impulse(car,g.people,dt)
	# The impact is already integrated and decayed in _carry_impulse.
	# Measuring engine speed from 'before' would add the shove every frame.
	var powered_start:=car.position
	var vec:=to-powered_start
	vec.y=0.
	var slip:=angle_difference(car.rotation.y,atan2(-vec.x,-vec.z)) if vec.length_squared()>.001 else .0
	# Commit to one side of a U-turn across the +/- PI wrap.
	if absf(slip)>2.91 and absf(u.steering)>.12:
		slip=signf(u.steering)*absf(slip)
	var grip:float=g.city.road_grip()
	var previous:=float(car.get_meta("road_speed",0.))
	# Keep braking through the apex. The next waypoint can be on a
	# long straight even while the cruiser is still turning onto it.
	var tight:=sqrt(15.*grip*3.84)
	var pace:=lerpf(top,minf(top,tight),smoothstep(.14,.78,absf(slip)))
	pace=minf(pace,vec.length()*1.95)
	var reversing:=u.back>0.
	if u.showing and not reversing:
		pace=u.spacing.limit(team,car,pace,grip)
	else:u.spacing.clear()
	if reversing:
		pace=-4.6
		u.back=maxf(0.,u.back-dt)
	var speed:=move_toward(previous,pace,dt*grip*(11.5 if pace>previous else 21.))
	# Limit yaw by the wheelbase at parking speed and lateral grip on
	# faster roads. Slew the steering rack, including when backing out.
	var rate:=minf(absf(speed)/3.55,15.*grip/maxf(absf(speed),.1))
	var lock:=clampf(slip*5./maxf(rate,.1),-1.,1.)*signf(speed)
	u.steering=move_toward(u.steering,lock,dt*5.6)
	var yaw:=u.steering*signf(speed)*rate*dt
	g.city.turn_car(car,clampf(yaw,-absf(slip),absf(slip)),g.vehicle_obstacles,g.people)
	var front:=-car.basis.z
	var travel:=front*speed*dt
	car.position=g.city.slide_car(car,travel,g.vehicle_obstacles,g.people)
	var moved:=car.position-before
	var signed_speed:=(car.position-powered_start).dot(front)/maxf(dt,.001)
	car.set_meta("road_speed",signed_speed)
	car.set_meta("wake_velocity",moved/maxf(dt,.001))
	var turn:=-u.steering
	g._animate_wheels(car,moved.dot(front),turn,dt)
	if car.position.distance_squared_to(g.camera.position)<24.*24.:
		u.cockpit.patrol_pose(u.steering,u.cough,dt)
	g.vehicle_effects.brake_lamps(car,speed<previous-.04 or (absf(signed_speed)<.8 and not reversing))
	g.vehicle_effects.reverse_lamps(car,reversing,g.city.night)
	g.vehicle_effects.running_lamps(car,g.city.night,car.position.distance_squared_to(g.player.position)<29.*29.)
	var film:float=g.city.tyre_water(car.position) if car.position.distance_squared_to(g.camera.position)<33.*33. else .0
	if film>.0:
		g.vehicle_effects.update_trail(car,before,car.position,true,false,g.camera,moved.length()/maxf(dt,.001),film)
	else:
		car.remove_meta("tire_sample")
	if not reversing and not u.spacing.yielding and top>2. and vec.length()>3. and absf(signed_speed)<.56:
		u.waiting+=dt
		if u.waiting>.96:
			u.back=.81
			u.stagger=0.
			u.waiting=0.
	else:u.waiting=0.

# Sweep the air intake through the actual windblown cloud. Sampling just
# the centre of the vehicle misses a narrow plume at low frame rates.
func _inhale(g:Node3D,u:Unit,id:int,dt:float)->void:
	u.cough=maxf(0.,u.cough-dt)
	u.recovering=maxf(0.,u.recovering-dt)
	var car:=u.car
	var nose:=car.position-car.basis.z*(1.52*float(car.get_meta("length_ratio",1.)))
	var start:=u.intake
	u.intake=nose
	if u.recovering>0. or g.clouds.is_empty() or not g.street_guide.open_road(g):return
	if not start.is_finite() or start.distance_squared_to(nose)>9.*9.:start=nose
	for cloud in g.clouds:
		if cloud.visual_only or cloud.lift>1.8 or cloud.life<.24:continue
		var closest:=nose
		if start.distance_squared_to(nose)>.00001:
			closest=Geometry3D.get_closest_point_to_segment(cloud.position,start,nose)
		var radius:=1.54*float(cloud.strength)
		if cloud.position.distance_squared_to(closest)>radius*radius:continue
		if not g._street_visible(closest,cloud.position,.47):continue
		u.cough=2.27
		u.recovering=6.8
		u.stagger=0.
		u.back=0.
		u.waiting=0.
		dusted+=1
		if dust_time<=0.:
			g.game_interface.overheard("UNIT %02d  /  CROP DUSTED"%(id+1),COUGHS[last_quip])
			last_quip=(last_quip+1)%COUGHS.size()
			u.flash.sputter(g.sound.raspberries.clips[&"cough"])
		dust_time=2.1
		break

func foot_target(g:Node3D)->Foot:
	if not active or g.current_car:return null
	var closest:Foot
	var gap:=INF
	for u in team:
		if u.showing and not u.quiet and u.officer.in_reach():
			var d:=u.officer.position.distance_squared_to(g.player.position)
			if d<gap:
				gap=d
				closest=u.officer
	return closest

func dust(g:Node3D)->bool:
	var which:=foot_target(g)
	if not which:return false
	which.dust()
	team[which.index].seen=false
	return true

func _walk(g:Node3D,u:Unit,dt:float)->bool:
	var grab:=u.officer.follow(dt)
	u.seen=u.officer.seen
	u.lost=.0 if u.seen else u.lost+dt
	u.flash.update(true,age,true)
	return grab

func _chase(g:Node3D,u:Unit,id:int,target:Node3D,dt:float)->bool:
	var car:=u.car
	u.seen=false
	if u.support.engaged() and (u.officer.visible or g.rollovers.is_active(car) or car.has_meta("burning") or car.has_meta("leaving_garage")):
		u.support.release(g,car)
	if u.officer.visible:return _walk(g,u,dt)
	if g.rollovers.is_active(car) or car.has_meta("burning"):
		u.intake=Vector3.INF
		u.flash.update(false,age,false)
		u.lost+=dt
		return false
	u.flash.update(true,age,false)
	var gap:=target.position-car.position
	var distance:=gap.length()
	if car.has_meta("leaving_garage") and _pull_out(g,u,dt):return false
	_inhale(g,u,id,dt)
	if u.cough>0.:
		u.support.release(g,car)
		u.lost+=dt
		# Coast and brake in the current lane. No steering toward a hidden
		# target or starting an arrest through the cloud.
		_drive(g,u,car.position-car.basis.z*8.,3.7,dt)
		return false
	u.seen=distance<(38.+g.heat*2.) and g._street_visible(car.position,target.position,1.6)
	if u.arriving:
		var response_speed:float=(19.+g.heat*1.9)*(.72 if g.wedding.active else 1.)
		if not u.seen and _follow_road(g,u,center,response_speed,dt):return false
		u.arriving=false
		u.lost=.0
	# Don't reverse back and forth in a queue of traffic. If the driver
	# can see a suspect on foot from a stalled car, finish on foot.
	if u.seen and not g.current_car and g.campaign.live and g.street_guide.open_road(g):
		var speed:=absf(float(car.get_meta("road_speed",.0)))
		u.delay=clampf(u.delay+(dt if speed<2.4 else -dt*1.21),.0,1.5)
		if (distance<7.86 and speed<6.47) or (distance<31. and speed<2.4 and u.delay>.82):
			u.delay=.0
			if u.officer.dismount():return _walk(g,u,dt)
	else:u.delay=.0
	if u.seen:u.lost=0.
	else:u.lost+=dt
	var lead:=Vector3.ZERO
	if g.current_car:
		lead=-target.basis.z*clampf(float(target.get_meta("speed",0.)),-10.,42.)
	else:
		lead=g.runner.velocity
	# One car follows. Reinforcements favour the next intersection.
	var spot:=target.position if u.seen else center
	if not u.seen and u.lost>1.3:
		# Sweep separate blocks around the last call.
		var offset:=Vector3.FORWARD.rotated(Vector3.UP,TAU*(float(id)/3.+floorf(u.lost/3.)*.34))
		var at:=center+offset*radius*.54
		var grid:AStarGrid2D=g.city.island.routes() if g.crosses_island(center,at) else g.patrol_grid
		var p:Vector2=Vector2(g._patrol_cell(at,grid))*grid.cell_size
		spot=Vector3(p.x,0.,p.y)
	elif u.seen and distance>9.:
		var prediction:=lead*minf(distance*.029,[.22,.61,.96][id])
		if g.city.clear_at(spot+prediction,1.12):spot+=prediction
	if id==2 and u.seen and g.current_car and g.heat>=4.5 and u.back<=.0 and not g.wedding.active:
		var parallel:=u.support.line_up(g,team,car,target,dt)
		if parallel.is_finite():spot=parallel
	elif u.support.engaged():u.support.release(g,car)
	var direct:bool=u.seen and (distance<11. or g._street_visible(car.position,spot,1.55))
	var aim:=_next_turn(g,u,spot,direct,dt)
	var top:float=12.+g.heat*2.83 if not g.current_car else 21.+g.heat*3.45
	if g.wedding.active:top*=.72
	if u.seen and not g.current_car:
		# Brake before the final turn with a margin below the 21 m/s²
		# limit. Keep the hood clear while staying in arrest range on
		# missions where officers remain in the car.
		top=minf(top,sqrt(2.*12.5*g.city.road_grip()*maxf(.0,distance-3.1)))
	if not g.current_car and distance<9.:top=minf(top,5.2)
	if u.seen and g.current_car:
		# Match a fleeing car's pace. Leave room to stop inside the
		# arrest radius when the driver brakes or turns across our path.
		var opening:=maxf(.0,lead.dot(gap.normalized()))
		var room:=maxf(.0,distance-5.17)
		if u.support.engaged():
			opening=u.support.opening
			room=u.support.remaining
		top=minf(top,u.spacing.approach(opening,room,g.city.road_grip()))
	elif u.seen and distance<3.04:
		top=minf(top,lead.length()*.86)
	_drive(g,u,aim,top,dt)
	if id==0:
		g.route_timer=u.stagger
		g.patrol_route=u.route
	return u.seen and distance<(5.65 if g.current_car else 3.32) and lead.length()<2.7

func _retire(g:Node3D,u:Unit,dt:float)->void:
	# Stop the siren immediately. Follow the roads back towards a station
	# and only return the slot to the pool beyond the player's view.
	u.flash.update(false,0.,false)
	u.quiet=true
	u.support.release(g,u.car)
	if u.officer.visible:
		u.officer.follow(dt,true)
		return
	var car:=u.car
	if car.has_meta("leaving_garage") and _pull_out(g,u,dt):return
	if car.position.distance_squared_to(g.player.position)>109.*109. and not g.island_traffic._on_screen(car.position):
		_park(g,u)
	elif not g.rollovers.is_active(car) and not car.has_meta("burning"):
		if not u.returning_to.is_finite():
			u.returning_to=g.depot.return_street(car.position,u.post)
			u.call=Vector3.INF
		if not _follow_road(g,u,u.returning_to,9.6,dt):u.returning_to=Vector3.INF

func _clear(g:Node3D,escaped:bool)->void:
	if escaped:
		escapes+=1
		if not g.wedding.active and age>2.:
			var bonus:=75*maxi(1,ceili(peak))
			g.score+=bonus
			g.message("SCENT LOST   +%d\nThe police have issued a warrant for a nearby dog."%bonus,2.75)
			if peak>=2.5:g.wallet.award("Clean getaway",roundi(50.+peak*16.))
	active=false
	center=Vector3.INF
	outside=false
	searching=false
	count=0
	last_dispatch=-1
	for u in team:
		if u.showing:
			u.quiet=true
			u.flash.update(false,0.,false)
	g.heat=0.
	g.arrest_timer=0.
	g.route_timer=0.
	g.patrol_route.clear()
	card.hide()

func _status(g:Node3D,visible_count:int)->void:
	card.visible=not g.wedding.active
	if not card.visible:return
	card.position.y=209. if g.passenger else 176.
	var role:="TRACKED" if visible_count or search<0.36 else "SEARCHING"
	if not visible_count:
		if outside:role="SEARCHING"
		elif count==0 or age<deadline:role="DISPATCH"
	if g.arrest_timer>0.:role="MOVE!"
	var nearest := INF
	var direction := Vector3.ZERO
	var origin:Depot.Station
	for unit in team:
		if not unit.showing or unit.quiet:continue
		var gap:Vector3 = (unit.officer.position if unit.officer.visible else unit.car.position) - g.player.position
		if gap.length_squared() < nearest:
			nearest = gap.length_squared()
			direction = gap
			origin = unit.post
	bearing.visible = is_finite(nearest)
	if bearing.visible:
		var forward: Vector3 = -g.camera.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		bearing.rotation = atan2(direction.dot(g.camera.basis.x),direction.dot(forward))
		tag.text = "NEAREST   %s     /     %d %s" % [Units.distance(sqrt(nearest)),count,"PATROL" if count == 1 else "PATROLS"]
	else:
		tag.text = "AIR POLICE     /     DISPATCH"
	var amount:=clampf(g.heat/6.,0.,1.)
	var tint:=Color("ff666e")
	match role:
		"MOVE!":
			caption.text="BUSTED IN   %.1f s"%(2.-g.arrest_timer)
			amount=clampf(g.arrest_timer*.5,0.,1.)
		"SEARCHING":
			var rate:=1. if outside else .53
			caption.text=("OUTSIDE   " if outside else "SEARCHING   ")+"%.1f s"%(maxf(0.,span-search)/rate)
			amount=clampf(search/maxf(.1,span),0.,1.)
			tint=Press.MINT
		"TRACKED":
			caption.text="SHAKE THE TAIL" if report_time<=0. else reason
			if dust_time>0.:caption.text="MORE ON YOUR TAIL" if visible_count else "CROP DUSTED!"
			tint=Color("51caff") if fposmod(age,.8)<.4 else tint
		"DISPATCH":
			caption.text="FROM "+origin.title.to_upper() if origin else "WAITING FOR UNIT"
			tint=Press.MANGO
	if g.current_car and g.current_car.has_meta("burning"):caption.text="CAR ON FIRE"
	caption.modulate=tint
	bearing.color=tint
	bar.color=tint
	bar.size.x=amount*back.size.x

func step(g:Node3D,dt:float)->void:
	if dt<=0.:return
	g.depot.shutters(dt)
	_calls(g,dt)
	if g.heat<=0. and active:_clear(g,false)
	for parked in team:
		var cruiser:=parked.car
		if cruiser.has_meta("stolen") and parked.officer.visible:parked.officer.follow(dt,true)
		if cruiser.has_meta("stolen") and cruiser!=g.current_car and cruiser!=g.air_miles.fare_car and cruiser!=g.fragile_air.delivery_car and cruiser.position.distance_squared_to(g.player.position)>254.*254. and not parked.officer.visible and not g.island_traffic._on_screen(cruiser.position):
			_park(g,parked)
	if not active and g.heat<1.:
		g.heat=maxf(0.,g.heat-dt*.26)
		if g.heat<=.0:center=Vector3.INF
		for u in team:
			if u.showing:_retire(g,u,dt)
		return
	if not active:
		active=true
		if not center.is_finite():_log(g,g.current_car.position if g.current_car else g.player.position)
		base_heat=g.heat
		age=0.
		next_car=0.
		peak=g.heat
		dusted=0
		dust_time=0.
		search=0.
		span=3.5+peak*1.19
		count=0
		deadline=.0
		dispatched=false
	dust_time=maxf(0.,dust_time-dt)
	age+=dt
	if g.heat>peak:
		if g.heat>peak+.2:search=0.
		peak=g.heat
		span=3.5+peak*1.19
	var target:Node3D=g.current_car if g.current_car else g.player
	radius=38.+rating(g.heat)*6.5
	var requested:=1+int(g.heat>=2.55)+int(g.heat>=4.5)
	if g.wedding.active:requested=1
	var visible_count:=0
	var caught:=false
	count=0
	next_car-=dt
	# Reserve places for cars already responding. A recovered lower-
	# numbered car shouldn't replace a visible unit mid-pursuit.
	var vacancies:=requested
	for u in team:
		if u.showing and not u.quiet and not u.car.has_meta("stolen"):vacancies-=1
	for i in team.size():
		var u:=team[i]
		if u.car.has_meta("stolen"):continue
		if u.showing and u.quiet:
			# A unit on its way back can witness a new offense. Otherwise it
			# must finish retiring; a new call comes from a real station.
			if vacancies<=0 or u.car.position.distance_squared_to(center)>38.*38. or not g._street_visible(u.car.position,center,1.6):
				_retire(g,u,dt)
				if u.showing:continue
			else:
				vacancies-=1
				u.quiet=false
				u.arriving=false
				u.returning_to=Vector3.INF
				u.stagger=.0
		if count>=requested:
			if u.showing:_retire(g,u,dt)
			continue
		if not u.showing and vacancies>0 and next_car<=0. and (not dispatched or search<1.4):
			var ok:=_respond(g,i)
			if ok:vacancies-=1
			next_car=1.47 if ok else .46
		if not u.showing:continue
		if _chase(g,u,i,target,dt):caught=true
		if u.showing:
			count+=1
			if not u.arriving:deadline=.0
		if u.seen:visible_count+=1
	if visible_count>0:
		if not g.wedding.active:g.heat=minf(6.,g.heat+dt*.056)
		_log(g,target.position)
	else:
		searching=true
		outside=target.position.distance_squared_to(center)>radius*radius
		var rate:=1. if outside or g.wedding.active else .53
		if outside or age>=deadline:search+=dt*rate
		if search>=span:
			_clear(g,true)
			return
		# Lose whole burritos, without making a brief reacquisition restore
		# the old peak. Keep one until the all-clear.
		var steps:=maxi(1,rating(base_heat))
		var lost:=floori(search*steps/span)
		g.heat=clampf(base_heat-lost,1.,minf(6.,float(steps-lost)+.99))
	# Give the driver the full escape countdown. Officers can still follow.
	if target.has_meta("burning"):caught=false
	g.arrest_timer=g.arrest_timer+dt if caught else maxf(0.,g.arrest_timer-3.*dt)
	if g.arrest_timer>2.:
		g.arrest()
		return
	_status(g,visible_count)
