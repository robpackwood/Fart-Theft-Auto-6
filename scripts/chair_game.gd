extends Node3D

const Set:=preload("res://scripts/office_furniture.gd")
const T:=preload("res://scripts/air_type.gd")
const GOALS:=[.0,2.046,-1.016]
const STARTS:=[Vector2(0,-.385),Vector2(-1.41,.235),Vector2(1.875,.737)]
const POSTS:=[[],[Vector2(.17,-1.49)],[Vector2(-2.998,-1.018),Vector2(1.278,-.374)]]
const ENTRY:=Vector2(0.,2.121)
var shift:Node
var g:Node3D
var stage:=0
var shots:=0
var wheel:=Vector2.ZERO
class Slide:
	var at:=Vector2.ZERO
	var speed:=Vector2.ZERO
	var hit:=false

	func bounce(normal:Vector2)->void:
		if normal.dot(speed)>=.0:return
		speed=speed.bounce(normal)*.665
		hit=true

var run:=Slide.new()
var guide:=Slide.new()
var green:Material
var amber:Material
var on_target:=false
var runner:=Vector2.ZERO
var goal:=Vector2.ZERO
var size:=.363
var spin:=.0
var chair:Node3D
var lobby:=Node3D.new()
var plant:Array[Node3D]=[]
var dots:Array[MeshInstance3D]=[]
var puffs:Array[MeshInstance3D]=[]
var wake:=.0
var whoosh:=Vector2.ZERO
var impulse:=Vector2.ZERO
var bump:=.0
var rolling:=false
var plank:MeshInstance3D

func setup(host:Node)->void:
	shift=host
	g=shift.g
	name="TheBoard"
	hide()

func _point(p:Vector2,h:=.0)->Vector3:
	return Vector3(p.x,h,p.y)

func _build()->void:
	var finish:Material=g.city.shopfronts.enamel
	var studio:=Set.new()
	studio.loft()
	studio.mount(self,finish)
	var glazing:=StandardMaterial3D.new()
	glazing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.albedo_color=Color(.16,.49,.68,.152)
	glazing.roughness=.192
	glazing.cull_mode=BaseMaterial3D.CULL_DISABLED
	glazing.metallic=.56
	for i in 3:
		var pane:=MeshInstance3D.new()
		var glass:=BoxMesh.new()
		glass.size=Vector3(10.18,3.71,.037) if i==0 else Vector3(.037,3.71,7.734)
		pane.position=[Vector3(0,1.963,-3.871),Vector3(5.12,1.963,0),Vector3(-5.12,1.963,0)][i]
		pane.mesh=glass
		pane.material_override=glazing
		pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pane)
	studio=Set.new()
	studio.swivel()
	chair=studio.mount(self,finish)
	add_child(lobby)
	studio=Set.new()
	studio.elevator()
	studio.mount(lobby,finish)
	studio._sign(lobby,"LIFT    ▼",Vector3(0,2.722,.213),.25,1.69,T.MINT)
	studio=Set.new()
	studio.planter(Vector3.ZERO)
	var pot:=studio.bake()
	for i in 2:
		var plant_mesh:=MeshInstance3D.new()
		plant_mesh.mesh=pot
		plant_mesh.material_override=finish
		add_child(plant_mesh)
		plant.append(plant_mesh)
	var spot:=SphereMesh.new()
	spot.radius=.043
	spot.height=.055
	spot.radial_segments=9
	spot.rings=4
	amber=shift.art._lit(T.SUN)
	green=shift.art._lit(T.MINT)
	var puff:Material=shift.art._lit(Color("bcf284"))
	for i in 23:
		var bead:=MeshInstance3D.new()
		bead.mesh=spot
		bead.material_override=amber
		add_child(bead)
		dots.append(bead)
		if i<11:
			var smoke:=MeshInstance3D.new()
			smoke.mesh=spot
			smoke.material_override=puff
			add_child(smoke)
			puffs.append(smoke)
	var felt:=CylinderMesh.new()
	felt.top_radius=.394
	felt.bottom_radius=.394
	felt.height=.012
	plank=MeshInstance3D.new()
	plank.mesh=felt
	plank.material_override=shift.art._lit(Color("3b2530"))
	add_child(plank)
	var source:=OmniLight3D.new()
	source.omni_range=10.
	source.light_energy=1.34
	source.light_color=Color("ffdea7")
	source.position=Vector3(.0,3.977,.314)
	add_child(source)

func enter()->void:
	if not chair:_build()
	shift.s.room.hide()
	var roof:Vector3=shift.venue.lot.global_position
	var tile:=Vector2i(floori(roof.x/23.),floori(roof.z/23.))
	var high:float=g.city.tower_tops.get(tile,g.city.camera_roofs.get(tile,19.))
	position=roof+Vector3.UP*(high+2.43)
	show()

func leave()->void:
	shift.s.room.show()
	hide()

func reset(n:int)->void:
	stage=n
	runner=ENTRY if stage==0 else Vector2(STARTS[n].x,2.548)
	wheel=STARTS[n]
	goal=Vector2(GOALS[n],-3.286)
	lobby.position=_point(goal)
	run.speed=Vector2.ZERO
	rolling=false
	spin=.0
	wake=.0
	chair.rotation=Vector3.ZERO
	size=.44 if n==2 else .363
	chair.scale=Vector3.ONE*(1.17 if n==2 else 1.)
	shots=5+stage+shift.assists*2
	for i in 2:
		plant[i].visible=i<POSTS[n].size()
		if plant[i].visible:plant[i].position=_point(POSTS[n][i])
	_pose(.0)

func status()->String:
	return ["THE INTERN’S CHAIR","HUMAN RESOURCES","THE CHAIRMAN"][stage]

func tip(pad:bool)->String:
	if rolling:return "Give it room to roll."
	if wheel.distance_to(runner)>2.33:return "Move close behind the chair and aim at the lift"
	if on_target:return ("[RB]" if pad else "[F]")+"    Lined up! Fart to send it down."
	return ("[RB]" if pad else "[F]")+"    Fart to move the chair. Turn the line green."

func _aim()->Vector2:
	var axis:Vector2=runner.direction_to(wheel)
	if axis.is_zero_approx():return Vector2.UP
	var target:=wheel.direction_to(goal)
	var tolerance:float=.17+shift.assists*.036
	if absf(axis.angle_to(target))<tolerance:axis=target
	return axis

func push()->void:
	if rolling:return
	if runner.distance_to(wheel)>2.33:
		shift._prompt("Closer! Stand just behind the chair.")
		return
	var dir:=_aim()
	g.player.rotation.y=atan2(dir.x,dir.y)
	g.sound.let_rip(g,false)
	shift.ready_for_input=true
	shots-=1
	rolling=true
	_launch(run,dir)
	spin=3.9*signf(dir.x+.023)
	wake=.75
	whoosh=runner
	impulse=dir

func _launch(slide:Slide,axis:Vector2)->void:
	slide.at=wheel
	slide.speed=axis*(5.11 if stage==2 else 5.96)
	slide.hit=false

func _pinch(p:Vector2,center:Vector2,r:float)->Vector2:
	var along:=p-center
	if along.length_squared()>=r*r:return p
	return center+(along.normalized() if not along.is_zero_approx() else Vector2.DOWN)*r

# Both the preview and the real chair travel in small increments, with
# the same floor drag and wall restitution even at low frame rates.
func _step(slide:Slide,d:float)->bool:
	slide.at+=slide.speed*d
	if absf(slide.at.x-goal.x)<.873 and slide.at.y<goal.y+.731:return true
	if absf(slide.at.x)>4.02:
		slide.at.x=signf(slide.at.x)*4.02
		slide.bounce(Vector2.LEFT*signf(slide.at.x))
	if absf(slide.at.y)>2.635:
		slide.at.y=signf(slide.at.y)*2.635
		slide.bounce(Vector2.UP*signf(slide.at.y))
	for post:Vector2 in POSTS[stage]:
		var prev:=slide.at
		slide.at=_pinch(prev,post,.347+size)
		if prev!=slide.at:slide.bounce(post.direction_to(slide.at))
	slide.speed=slide.speed.move_toward(Vector2.ZERO,d*3.52)
	return false

func _roll(dt:float)->void:
	if not rolling:return
	var steps:=maxi(1,ceili(dt*120.))
	for j in steps:
		if _step(run,dt/steps):
			rolling=false
			wheel=goal+Vector2.DOWN*.44
			run.speed=Vector2.ZERO
			shift._pass(["Going down.","The motion carries.","Motion to adjourn. Unanimous."][stage])
			return
		wheel=run.at
		if run.hit:
			run.hit=false
			spin=-spin*.667
			if bump<=.0:
				g.sound.cue(false)
				bump=.195
	if run.speed.length_squared()<.01:
		run.speed=Vector2.ZERO
		rolling=false
		if shots<=0:shift._fail()

func _preview()->void:
	on_target=false
	var count:=0
	if runner.distance_to(wheel)<=2.33 and not rolling and shift.passed<=.0:
		_launch(guide,_aim())
		var dist:=.0
		for j in 212:
			var prev:=guide.at
			on_target=_step(guide,1./120.)
			dist+=prev.distance_to(guide.at)
			if on_target or dist>=.48+count*.215:
				dots[count].position=_point(guide.at,.199)
				count+=1
			if count==dots.size() or on_target or guide.speed.length_squared()<.01:break
	for i in dots.size():
		dots[i].visible=i<count
		if i<count:dots[i].material_override=green if on_target else amber

func advance(dt:float,move:Vector2)->void:
	bump=maxf(.0,bump-dt)
	if not move.is_zero_approx():shift.ready_for_input=true
	_roll(dt)
	if not visible:return
	var prev:=runner
	var motion:=move*dt*3.52
	runner=(runner+motion).clamp(Vector2(-4.721,-3.46),Vector2(4.721,3.514))
	if absf(runner.x-goal.x)<1.55:runner.y=maxf(-2.654,runner.y)
	if absf(runner.x)>2.645:runner.y=maxf(-2.842,runner.y)
	for post:Vector2 in POSTS[stage]:runner=_pinch(runner,post,.579)
	runner=_pinch(runner,wheel,.251+size)
	g.runner.resolve(_point(motion),_point(runner-prev),.0,maxf(dt,.0001))
	if not move.is_zero_approx() and wake<.32:
		g.player.rotation.y=lerp_angle(g.player.rotation.y,atan2(-move.x,-move.y),minf(1.,dt*12.))
	g.art.animate(g.player,g.runner.speed/g.runner.RUN)
	if g.runner.contact:g.footstep_audio.contact(1,g.runner.speed,g.runner.left,.0)
	_pose(dt)

func _pose(dt:float)->void:
	g.player.position=position+_point(runner)
	chair.position=_point(wheel)
	plank.position=chair.position+Vector3.UP*.012
	chair.rotation.y+=spin*dt
	spin=move_toward(spin,.0,dt*2.56)
	g.camera.fov=63.
	var eye:=position+Vector3(.43*runner.x,4.924,7.083)
	g.camera.transform=Transform3D(Basis.IDENTITY,eye).looking_at(position+Vector3(runner.x*.21,.679,.0))
	_preview()
	wake=maxf(.0,wake-dt)
	for i in puffs.size():
		var part:=puffs[i]
		var age:=.75-wake-i*.028
		part.visible=age>.0 and age<.463 and wake>.0
		if not part.visible:continue
		part.position=_point(whoosh+impulse*(.36+age*3.112)+Vector2.from_angle(i*2.32)*.15,.837+age*.38)
		part.scale=Vector3.ONE*(1.73+sin(age*TAU)*1.05)
