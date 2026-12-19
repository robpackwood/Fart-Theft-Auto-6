extends RefCounted

const Parts:=preload("res://scripts/novelty_models.gd")
const T:=preload("res://scripts/air_type.gd")
const TITLE:=["Bare hands","Plunge Deluxe","Bean Machine","Sonic Toot"]
const PRICES:=[0,115,285,490]
const NOTES:=[
	"Use your regular swing, guard and dodges.",
	"One satisfying pop. Sticks like a guilty conscience.",
	"Hold for a steady stream of high-fibre confetti.",
	"Two bells. One big gust. Clears a crowded dance floor."
]
const DELAY:=[0.,.76,.156,1.37]
const REACH:=[.0,38.,34.,18.]
const COST:=[.0,2.,.6,6.]
const COLORS:=[T.PAPER,Color("ff7c61"),Color("d7ff61"),Color("f8a2ff")]
const POOL:=12
const CROSS:=Vector2(640,350)
const OBJECTS:=preload("res://scripts/street_objects.gd")

class Sight extends Control:
	var aim:=Vector2.ZERO
	var colour:=T.PAPER
	var locked:=false
	var pulse:=.0
	var delay:=.0
	var nameplate:=""
	var pad:=false
	var hits:=.0
	func _draw()->void:
		var r:float=(17. if locked else 11.)+8.*pulse
		var pt:=aim if locked else CROSS
		if locked:draw_circle(CROSS,2.,T.PAPER,true,-1.,true)
		for i in 4:
			var a:=i*PI*.5+PI*.25
			draw_arc(pt,r,a-.41,a+.41,10,T.INK,5.,true)
			draw_arc(pt,r,a-.41,a+.41,10,colour,2.3,true)
			if hits>0.:
				var dir:=Vector2.from_angle(a)
				draw_line(pt+dir*5.,pt+dir*11.,Color(T.PAPER,clampf(hits*6.,.0,1.)),2.1,true)
		draw_circle(pt,2.7,T.INK,true,-1,true)
		draw_circle(pt,1.75,colour,true,-1,true)
		if delay>.01:draw_arc(pt,r+5,-PI*.5,-PI*.5+TAU*delay,26,T.SUN,1.8,true)
		var p:=Vector2(1009,598)
		var bg:=StyleBoxFlat.new()
		bg.bg_color=Color("0c1222ef")
		bg.set_corner_radius_all(9)
		draw_style_box(bg,Rect2(p,Vector2(244,90)))
		draw_string(T.HEAD,p+Vector2(13,31),nameplate,HORIZONTAL_ALIGNMENT_LEFT,222,27,colour)
		var hint:="LT  Focus    RT  Fire" if pad else "Z  Focus      X  Fire"
		draw_string(T.BOLD,p+Vector2(14,54),hint,HORIZONTAL_ALIGNMENT_LEFT,223,16,T.PAPER)
		draw_string(T.BOLD,p+Vector2(14,76),"D-pad  ◀ / ▶   Switch" if pad else "J   Switch   /   Put away",HORIZONTAL_ALIGNMENT_LEFT,223,15,Color("b9c7d5"))

class Flight:
	var piece:=MeshInstance3D.new()
	var splash:=MeshInstance3D.new()
	var start:=Vector3.ZERO
	var end:=Vector3.ZERO
	var age:=.0
	var duration:=.0
	var id:=0
	var hit:=false
	var target:Variant
	var stop:=.0
	var direction:=Vector3.FORWARD
	func clear()->void:
		id=0
		piece.hide()
		splash.hide()
		target=null

var models:Dictionary={}
var finish:=Parts.surface()
var g:Node3D
var prop:=MeshInstance3D.new()
var sight:=Sight.new()
var shots:Array[Flight]=[]
var cursor:=0
var mode:=0
var raised:=.0
var tight:=.0
var cooldown:=.0
var recoil:=.0
var dry:=.0
var elapsed:=.0
var hitmark:=.0
var best:=INF
var prior:Variant
var focus:Variant
var anchor:=Vector3.ZERO
var request:=false
var live:=0
var enabled:=false
var pressed_before:=false
var fired:=0
var contacts:=0

func setup(game:Node3D)->void:
	g=game
	g.sound.street.clips[&"plunge"]=preload("res://assets/studio/plunge.wav")
	g.sound.street.clips[&"splurt"]=preload("res://assets/studio/splurt.wav")
	g.sound.street.clips[&"splat"]=preload("res://assets/studio/splat.wav")
	g.sound.street.clips[&"stereo-toot"]=preload("res://assets/studio/stereo-toot.wav")
	g.player.add_child(prop)
	prop.name="GagProp"
	prop.material_override=finish
	prop.hide()
	g.game_interface.gameplay.add_child(sight)
	sight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sight.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sight.hide()

func model(id:int)->ArrayMesh:
	if not models.has(id):models[id]=Parts.new().build(id)
	return models[id]

func _stock()->void:
	if not shots.is_empty():return
	var spray:=Parts.new()
	var rings:=Parts.new()
	for i in 18:
		var angle:=i*TAU/18.
		var v:=Vector3(cos(angle),sin(angle),0.)
		var d:=.57+.139*(i%4)
		var c:Color=COLORS[1+i%3]
		spray._bar(v*d,v*(d+.14)+Vector3.BACK*(.1+.037*(i%5)),.033,c,Parts.LAMP)
		spray.oval(v*d*.77,Vector3.ONE*(.052 if i%2 else .026),T.SUN,.0,.0,Parts.MAT,8)
	for i in 3:
		var pts:=[]
		var r:=.44-.076*i
		for j in 40:
			var a:=TAU*j/40.
			var b:=TAU*(j+1)/40.
			var at:=Vector3(0,0,.206*i)
			rings._bar(at+Vector3(cos(a)*r,sin(a)*r,0),at+Vector3(cos(b)*r,sin(b)*r,0),.018,COLORS[3-i],Parts.LAMP)
	models[12]=rings.bake()
	models[13]=spray.bake()
	for i in POOL:
		var f:=Flight.new()
		for item:MeshInstance3D in [f.piece,f.splash]:
			g.add_child(item)
			item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			item.material_override=finish
			item.hide()
		f.splash.mesh=models[13]
		shots.append(f)

func available()->bool:
	return g.running and not (g.current_car or g.wedding.active or g.tax.active or g.club.active or g.dash.active or g.lunch.active or g.campaign.race.active or g.campaign.finale.active or g.immersion.active or g.boxing.rival or g.campaign.copies.active or g.backlot.job.active or g.midway.fight.active) and g.mission==10

func clear()->void:
	for f in shots:f.clear()
	live=0
	request=false
	sight.hide()
	prop.hide()
	enabled=false
	tight=.0
	raised=.0
	focus=null
	cooldown=.0
	recoil=.0

func selected()->int:
	var id:int=g.wallet.get_item("blaster")
	return id if id>=0 and id<TITLE.size() else 0

func cycle(dir:int)->void:
	if not available():return
	var id:=selected()
	for i in TITLE.size():
		id=posmod(id+dir,TITLE.size())
		if g.wallet.owns("blaster",id):break
	if id==selected():
		g.message("No gadgets yet. Visit The Whoopee Cushion.",2.4)
	elif g.wallet.equip("blaster",id,0,TITLE[id]):
		request=false
		g.message(TITLE[id].to_upper()+"   /   "+(NOTES[id] if id else "Ready for a street fight."),2.55)
	else:g.message(g.wallet.error)

func input(event:InputEvent)->bool:
	if not available():return false
	var code:int=event.keycode if event is InputEventKey and event.pressed else 0
	var btn:int=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if code in [KEY_J,KEY_BRACKETLEFT,KEY_BRACKETRIGHT] or btn in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		cycle(-1 if code==KEY_BRACKETLEFT or btn==JOY_BUTTON_DPAD_LEFT else 1)
		return true
	if selected()==0:return false
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		g.view_yaw=wrapf(g.view_yaw-event.relative.x*.005,-PI,PI)
		g.view_tilt=clampf(g.view_tilt+event.relative.y*.003,-.64,.72)
		g.look_hold=1.45
		return true
	if code==KEY_X or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
		request=true
		return true
	return false

func control(dt:float)->float:
	var id:=selected()
	enabled=id!=0 and available()
	if enabled:
		if mode!=id:
			_stock()
			prop.mesh=model(id)
			elapsed=.0
			mode=id
		prop.show()
		sight.show()
		var aim:bool=g.pressed(KEY_Z) or g.axis(JOY_AXIS_TRIGGER_LEFT)>.35 or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		tight=move_toward(tight,1. if aim else .0,dt*5.)
		raised=move_toward(raised,1.,dt*7.)
		var firing:bool=g.pressed(KEY_X) or g.axis(JOY_AXIS_TRIGGER_RIGHT)>.45 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if firing and (mode==2 or not pressed_before):request=true
		pressed_before=firing
		g.boxing.pressed_before=firing
		g.boxing.block=false
		return lerpf(.89,.55,tight)
	if sight.visible:
		sight.hide()
		prop.hide()
		raised=.0
		focus=null
	tight=move_toward(tight,.0,dt*5.)
	request=false
	return g.boxing.guard_input(g,dt)

# Coordinates are expressed on the street plane until projection. This
# keeps the same lock in an elevated neighbourhood and at sea level.
func _loc(obj:Variant)->Vector3:
	if obj is OBJECTS.Prop:return obj.home.origin+Vector3.UP*minf(obj.half.y,1.42)
	if obj is Node3D:return obj.position+Vector3.UP*(1.06 if obj.has_meta("index") else .83)
	return anchor

func _valid(obj:Variant)->bool:
	if obj is OBJECTS.Prop:return not obj.displaced
	if obj is Node3D:
		return obj.visible and (not obj.has_meta("index") or not g.injuries.is_active(obj))
	return false

func _render(pos:Vector3)->Vector3:
	return pos+Vector3.UP*g.Relief.ground(pos)

func _candidate(obj:Variant,at:Vector3,point:Vector2)->void:
	var delta:Vector3=at-g.player.position
	var reach:float=REACH[mode]
	if delta.length_squared()>reach*reach or not _valid(obj):return
	var area:=_render(at)
	if g.camera.is_position_behind(area):return
	var screen:Vector2=g.camera.unproject_position(area)
	var diff:=screen-point
	diff.y*=.76
	var w:float=diff.length()
	if w>224.:return
	var distance:=delta.length()
	var priority:=w+.65*distance-(23. if obj==prior else .0)
	if obj is Node3D and obj.has_meta("index"):priority-=15.
	if priority>=best:return
	var behind:=at-delta.normalized()*(minf(distance*.44,.24) if not obj is OBJECTS.Prop else minf(distance*.44,1.08))
	if not g._street_visible(g.player.position,behind,.55):return
	best=priority
	focus=obj

func _choose()->void:
	var p:=CROSS
	best=INF
	prior=focus
	for actor:Node3D in g.people:_candidate(actor,actor.position+Vector3.UP*1.06,p)
	for car:Node3D in g.vehicle_obstacles:_candidate(car,car.position+Vector3.UP*.83,p)
	var objects:RefCounted=g.city.street_objects
	var pos:Vector3=g.player.position
	var first:=Vector2i((Vector2(pos.x,pos.z)/OBJECTS.CELL).floor())
	var radius:=ceili(REACH[mode]/OBJECTS.CELL)
	for x in range(first.x-radius,first.x+radius+1):
		for z in range(first.y-radius,first.y+radius+1):
			var tile:=Vector2i(x,z)
			if objects.cells.has(tile):
				for o:OBJECTS.Prop in objects.cells[tile]:_candidate(o,_loc(o),p)
	if best==INF:focus=null

func _miss()->Vector3:
	var p:Vector3=g.player.position+Vector3.UP*1.19
	var dir:Vector3=g.camera.project_ray_normal(CROSS)
	var from:Vector3=g.camera.project_ray_origin(CROSS)
	var estimated:Vector3=from+dir*(from.distance_to(p)+REACH[mode]*.74)
	var flat:=Vector3(estimated.x,.0,estimated.z)
	var delta:Vector3=flat-g.player.position
	if delta.length()<1. or delta.dot(-g.camera.basis.z)<.0:
		flat=g.player.position+Vector3.FORWARD.rotated(Vector3.UP,g.view_yaw)*REACH[mode]
	var point:=flat+Vector3.UP*clampf(estimated.y-g.Relief.ground(flat),.09,3.7)
	var steps:=maxi(1,ceili(p.distance_to(point)/.5))
	for i in range(1,steps+1):
		var q:=p.lerp(point,float(i)/steps)
		if not g.city.clear_at(q,.0):return q
	return point

func _pose(dt:float)->void:
	var diff:Vector3=anchor-g.player.position
	var yaw:=atan2(-diff.x,-diff.z) if focus else float(g.view_yaw)
	g.player.rotation.y=lerp_angle(g.player.rotation.y,yaw,1.-exp(-dt*21.))
	var lift:float=g.jump_height+.916+.322*raised+.071*tight+.011*sin(g.game_time*9.)
	prop.position=Vector3(.094,lift,-.335-.064*raised+.064*recoil)
	var pitch:=clampf(atan2(diff.y-lift,maxf(.4,diff.length())), -.26,.26) if focus else -.07
	prop.rotation=Vector3(pitch+.24*recoil-.088*(1.-tight)-.77*(1.-raised),.0,-.06)
	

func _fire()->void:
	if cooldown>.0:return
	if g.gas<COST[mode]:
		if dry<=0.:
			g.message("RUNNING ON FUMES   /   Use bean paste or order a refill.",2.1)
			dry=2.
		return
	var f:=shots[cursor]
	if not f.id:live+=1
	cursor=(cursor+1)%POOL
	f.id=mode
	f.target=focus
	f.hit=false
	f.age=.0
	f.start=_render(prop.global_position-prop.global_basis.z*.304)
	f.end=_render(anchor if focus else _miss())
	f.duration=clampf(f.start.distance_to(f.end)/(43. if mode==1 else 60.),.067,.57)
	f.direction=f.start.direction_to(f.end)
	if f.direction.length_squared()<.9:f.direction=-g.player.basis.z
	f.stop=f.duration+([.0,1.22,.35,.41][mode] if focus else .31)
	f.piece.mesh=model(9+mode)
	f.piece.position=f.start
	f.piece.rotation=Vector3(0.,g.player.rotation.y,0.)
	f.piece.scale=Vector3.ONE
	f.piece.show()
	f.splash.hide()
	g.gas-=COST[mode]
	g.camera_shake=maxf(g.camera_shake,.024 if mode==2 else .061)
	recoil=1.
	cooldown=DELAY[mode]
	fired+=1
	var sound_name:StringName=[&"",&"plunge",&"splurt",&"stereo-toot"][mode]
	g.sound.street.cue(sound_name,-14. if mode==2 else -9.,.92+.037*(fired%5))

func _hit(target:Variant,direction:Vector3,id:int,contact:Vector3)->void:
	if not _valid(target):return
	var dir:=Vector3(direction.x,0.,direction.z).normalized()
	if dir.length_squared()<.5:dir=-g.player.basis.z
	var force:float=[.0,3.3,.81,7.6][id]
	contacts+=1
	hitmark=.19
	if target is OBJECTS.Prop:
		g.city.street_objects.strike(g,g.player,target,dir*(force+6.),false)
	elif target.has_meta("index"):
		target.set_meta("flee",3.)
		target.set_meta("flinch",.37)
		target.set_meta("flee_direction",dir)
		target.set_meta("walk_velocity",dir*force*1.9)
		g.art.react(target,int(target.get_meta("index")))
		g.pursuit.incident(g,.56 if id==2 else 1.16,target.position,"PRANK REPORT")
	else:
		g.pushes.strike(g,target,dir*force,contact)
		if id==3:g.bodywork.hit(target,contact,13.)
		if target.has_meta("patrol"):g.pursuit.report(g,1.44)
		else:g.pursuit.incident(g,.33 if id==2 else .84,target.position,"DENT REPORT",target in g.traffic or target.get_meta("occupied",false))
	g.score+=10

func _resolve(f:Flight)->void:
	f.hit=true
	f.splash.show()
	f.splash.position=f.end
	f.splash.rotation=g.camera.rotation
	if f.id!=1 or not f.target:f.piece.hide()
	g.sound.street._at(&"splat",f.end,-12. if f.id==2 else -7.,[1.,.73,1.49,.89][f.id])
	if f.id==3:
		var aim:=Vector3(f.direction.x,0.,f.direction.z).normalized()
		for others:Array in [g.people,g.vehicle_obstacles]:
			for other:Node3D in others:
				if not other.visible or other==f.target:continue
				var diff:Vector3=other.position-g.player.position
				if diff.length_squared()>12.*12. or diff.normalized().dot(aim)<.8:continue
				if g._street_visible(g.player.position,other.position,.45):_hit(other,diff,3,other.position)
	if _valid(f.target):
		var at:=_loc(f.target)
		var from:=Vector3(f.start.x,0.,f.start.z)
		if g._street_visible(from,at+at.direction_to(from)*.31,.54) or f.target is OBJECTS.Prop:
			_hit(f.target,f.direction,f.id,at)

func _fly(dt:float)->void:
	for f in shots:
		if f.id==0:continue
		f.age+=dt
		if f.age>=f.stop:
			f.clear()
			live-=1
			continue
		if _valid(f.target):
			var follow:=_render(_loc(f.target))
			if follow.distance_squared_to(f.end)<25.:f.end=follow
			else:f.target=null
		if not f.hit:
			var t:=minf(1.,f.age/f.duration)
			f.piece.position=f.start.lerp(f.end,t)+Vector3.UP*(.45*sin(t*PI) if f.id==2 else .0)
			if absf(f.direction.y)<.96:f.piece.look_at(f.piece.position+f.direction)
			if f.id==2:f.piece.rotate_object_local(Vector3.RIGHT,27.*f.age)
			if f.id==3:f.piece.scale=Vector3.ONE*(.4+3.7*t)
			if t>=1.:_resolve(f)
		if f.hit:
			var t:=minf(1.,(f.age-f.duration)/.25)
			f.piece.position=f.end-f.direction*(.52 if f.target is Node3D and not f.target.has_meta("index") else .38)
			f.splash.scale=Vector3.ONE*(.09+t*.74)
			f.splash.visible=t<1.

func step(dt:float)->void:
	recoil=move_toward(recoil,.0,dt*(7. if mode!=2 else 12.))
	dry=maxf(.0,dry-dt)
	hitmark=maxf(.0,hitmark-dt)
	cooldown=maxf(.0,cooldown-dt)
	if live:_fly(dt)
	if not enabled:return
	elapsed-=dt
	if request or elapsed<=.0:
		_choose()
		elapsed=.066
	if not _valid(focus):focus=null
	anchor=_loc(focus) if focus else g.player.position-g.camera.basis.z*10.
	_pose(dt)
	if request:
		request=false
		_fire()
	sight.locked=focus!=null and not g.camera.is_position_behind(_render(anchor))
	sight.aim=g.camera.unproject_position(_render(anchor)) if sight.locked else CROSS
	sight.delay=cooldown/DELAY[mode]
	sight.colour=COLORS[mode]
	sight.hits=hitmark
	sight.pad=g.using_pad
	sight.nameplate=TITLE[mode].to_upper()
	sight.pulse=recoil
	sight.queue_redraw()
