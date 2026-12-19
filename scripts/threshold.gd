extends CanvasLayer

# The exterior and the walkable room can have different culling masks
# and even different origins. Match the actor's stride across the sill.
const Actor:=preload("res://scripts/access_pose.gd")
const HALL:=1<<17
const OPEN:=PI*.484
const Relief:=preload("res://scripts/relief.gd")
var g:Node3D
var s:RefCounted
var actor:=Actor.new()
var shop:Dictionary
var active:=false
var started:=false
var entering:=false
var interior:=false
var visitor:=false
var leaf:Node3D
var inner:Transform3D
var entry:Transform3D
var landing:Transform3D
var pavement:Vector3
var destination:Vector3
var old_lens:Transform3D
var old_fov:=.0
var old_near:=.0
var old_visibility:=false
var old_panels:={}
var time:=.0
var duration:=.0
var crossing:=.0
var dim:=ColorRect.new()
var plate:MeshInstance3D
var street:SubViewport
var lens:Camera3D
var near_side:=.0
var far_side:=.0
var swing:=.0
var initial:=.0
var foot_left:=false
var step_mark:=0
var click:=false
var latch:=false
var ground:=.144

func setup(service:RefCounted)->void:
	s=service
	g=s.g
	g.add_child(self)
	layer=63
	dim.size=Vector2(1280,720)
	dim.color=Color("0d0e13")
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.hide()

func queue(f:Dictionary,inside:bool,angle:float)->void:
	if active:finish()
	shop=f
	leaf=f.door
	if not is_instance_valid(leaf):return
	visitor=shop.kind=="visit"
	entering=inside
	initial=clampf(angle,0.,OPEN) if entering else .0
	time=.0
	active=true
	started=false
	click=false
	latch=false
	step_mark=0
	ground=.118 if f.kind=="home" else .144 if visitor else .158
	var forward:Vector3=f.get("normal",Vector3.BACK)
	var face:=Basis(Vector3.UP,atan2(forward.x,forward.z))
	var width:=.752 if visitor else .75 if f.kind=="home" else .81
	var edge:Vector3=leaf.global_position+face.x*width
	if f.kind=="home":edge.y+=ground
	entry=Transform3D(face,edge)
	var floor_root:Node3D=s.visit if visitor else s.home if f.kind=="home" else s.room
	var at:=Vector3(.0,ground,4.008 if visitor else 4.018 if f.kind=="home" else 4.518)
	landing=floor_root.global_transform.translated_local(at)
	pavement=entry.affine_inverse()*(s.before.origin if entering else g.player.position)
	pavement.z=clampf(pavement.z,.326,2.654)
	pavement.x=clampf(pavement.x,-1.391,1.391)
	pavement.y=Relief.ground(entry*pavement)+maxf(.0,g.city.wet_footstep_height(entry*pavement)-.023)-edge.y
	destination=s.on_floor-at
	destination.y=.0
	# A back-button exit from a distant counter cuts to the aisle in
	# front of the door. A walked exit starts at the player's actual foot.
	if not entering:
		destination.z=clampf(destination.z,-1.872,-.386)
		destination.x=clampf(destination.x,-.622,.622) if s.on_floor.z>3.264 else .0
	near_side=clampf(pavement.length()/2.186,.415,1.112)
	far_side=clampf(destination.length()/2.248,.491,.912)
	crossing=near_side if entering else far_side
	duration=near_side+far_side+.161

func _start()->void:
	started=true
	old_lens=g.camera.transform
	old_fov=g.camera.fov
	old_near=g.camera.near
	old_visibility=g.player.visible
	g.camera.near=.039
	for item in [s.overlay,g.game_interface.gameplay,g.campaign.layer]:
		old_panels[item]=item.visible
		item.hide()
	if visitor:inner=s.visit.leaf.transform
	actor.take(g)
	actor.rig.reset_physics_interpolation()
	interior=entering
	_switch(not entering)
	g.camera.reset_physics_interpolation()

func _switch(inside:bool)->void:
	if interior==inside:return
	interior=inside
	if visitor:
		if inside:
			s.windows.shut()
			s.visit.enter_room(s)
			if active:_street_view()
		else:
			_close_view()
			s.visit.leave_room(s)
			s.windows.reveal(shop,s.visit)
	if g.city.rain_sheets:g.city.rain_sheets.visible=g.city.wet and not inside

func _street_view()->void:
	if not street:
		if DisplayServer.get_name()=="headless":return
		street=SubViewport.new()
		street.size=Vector2i(512,656)
		street.use_occlusion_culling=false
		add_child(street)
		lens=Camera3D.new()
		lens.keep_aspect=Camera3D.KEEP_HEIGHT
		street.add_child(lens)
		lens.make_current()
		plate=MeshInstance3D.new()
		var plane:=QuadMesh.new()
		plane.size=Vector2(1.589,2.054)
		plate.mesh=plane
		plate.layers=HALL
		plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material:=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_texture=street.get_texture()
		plate.material_override=material
		g.add_child(plate)
	plate.global_transform=landing*Transform3D(Basis(Vector3.UP,PI),Vector3(0,.978,.086))
	lens.cull_mask=s.visit.street_mask & ~HALL
	plate.show()
	street.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func _close_view()->void:
	if not plate:return
	plate.hide()
	street.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _outside_in()->void:
	if not visitor:return
	if not interior:
		s.windows.peek(s.visit)
		return
	if not street:return
	var eye:Vector3=plate.to_local(g.camera.global_position)
	eye.z=maxf(.331,eye.z)
	lens.global_transform=entry*Transform3D(Basis(Vector3.UP,PI),Vector3(0,.978,.038)).translated_local(eye)
	var near:=eye.z+.182
	var ratio:=near/eye.z
	lens.set_frustum(2.054*ratio,-Vector2(eye.x,eye.y)*ratio,near,g.camera.far)

func _prop(angle:float)->void:
	leaf.rotation.y=angle
	if visitor and interior:
		# Face the inside of the same leaf into the foyer.
		var p:Node3D=s.visit.leaf
		p.transform=Transform3D(Basis(Vector3.UP,PI+angle)*Basis.from_scale(Vector3(-1,1,1)),Vector3(-.81,.15,4.006))
	swing=angle

func _picture(location:Transform3D,point:Vector3,progress:float)->void:
	var eye:=Vector3(.966,1.519,2.879)
	if interior:eye=Vector3(.748,1.579,-2.942)
	eye.z+=clampf(point.z,-.893,.816)*.516
	eye.x*=.967+.106*sin(progress*PI)
	var target:=location*(Vector3(.0,.972,.0)+point*.627)
	var world_eye:=location*eye
	if not interior:
		var clear:Vector3=g.city.camera_clearance(target,world_eye,g.vehicle_obstacles)
		if clear.distance_to(target)>1.547:world_eye=clear
	var shot:=Transform3D(Basis.IDENTITY,world_eye).looking_at(target)
	var fade_to_game:=smoothstep(duration-.204,duration,time)
	if not interior:
		if entering:
			var blend:=smoothstep(.0,.279,time)
			shot=s.old_cam.interpolate_with(shot,blend)
		else:
			shot=shot.interpolate_with(old_lens,fade_to_game)
	g.camera.transform=shot
	g.camera.fov=lerpf(64.,old_fov,fade_to_game)
	_outside_in()
	var edge:=absf(time-crossing)
	var veil:=1.-smoothstep(.0,.085,edge)
	if entering:veil=maxf(veil,smoothstep(duration-.122,duration,time))
	else:veil=maxf(veil,1.-smoothstep(.0,.103,time))
	dim.visible=veil>.001
	dim.modulate.a=veil

func advance(dt:float)->void:
	if not active:return
	if s.inside!=entering or not is_instance_valid(leaf) or s.operating!=shop or not g.running:
		finish()
		return
	if not started:_start()
	time+=minf(dt,.103)
	if time>=duration:
		finish()
		return
	var crossed:=time>=crossing
	_switch(entering if crossed else not entering)
	var t:=clampf(time/duration,.0,1.)
	var pre:=clampf(time/crossing,.0,1.)
	var post:=clampf((time-crossing)/(duration-crossing),.0,1.)
	var open:=smoothstep(.0,.708 if entering else .346,pre)
	var close:=smoothstep(.736 if entering else .464,.998,post)
	_prop(lerpf(initial,OPEN,open)*(1.-close))
	if not click and open>.044 and initial<OPEN*.62:
		click=true
		g.sound.collisions.cue(&"open",entry.origin+Vector3.UP,-19.2,1.153)
	if not latch and close>.893:
		latch=true
		g.sound.collisions.cue(&"close",entry.origin+Vector3.UP,-19.8,1.188)
	var location:=landing if interior else entry
	var from:=destination if interior else pavement
	var walk_t:=lerpf(post,smoothstep(.0,1.,post),.28) if crossed else 1.-pre
	if not crossed and not entering:walk_t=1.-smoothstep(.242,1.14,pre)/smoothstep(.242,1.14,1.)
	var point:=from*walk_t
	point.x*=smoothstep(.0,.923,walk_t)
	if interior:point.x+=.194*sin(walk_t*PI)
	var yaw:=.0 if entering else PI
	if not crossed:
		var approach:=atan2(from.x,from.z)
		yaw=lerp_angle(approach,yaw,smoothstep(.0,.709,pre))
	var root:=location*Transform3D(Basis(Vector3.UP,yaw),point)
	var distance:=pavement.length()+destination.length()
	var meters:float=(distance-from.length()*(1.-walk_t)) if crossed else from.length()*(1.-walk_t)
	var stride:=.342+.043*sin(t*PI)
	actor.walk(root,meters,stride*(1.-smoothstep(.804,1.,t)),.092*sin(TAU*t))
	if open>.01 and not crossed and initial<OPEN*.62:
		var knob:=location*Vector3(-.75+cos(swing)*1.311,1.013,-sin(swing)*1.311)
		var hand_weight:=smoothstep(.067,.311,pre)*(1.-smoothstep(.573,.912,pre))
		actor.wrist(1 if entering else 0,knob,hand_weight)
	if floori(meters/.691)>step_mark:
		step_mark+=1
		foot_left=not foot_left
		g.footstep_audio.contact(1,2.184,foot_left,.0)
	_picture(location,point,t)

func finish()->void:
	if not active:return
	active=false
	if started:
		_switch(entering)
		if visitor:s.visit.leaf.transform=inner
		actor.release()
		g.player.visible=old_visibility
		g.camera.transform=old_lens
		g.camera.fov=old_fov
		g.camera.near=old_near
		g.camera.reset_physics_interpolation()
		g.player.reset_physics_interpolation()
		if is_instance_valid(leaf):leaf.rotation.y=.0
		if not entering:
			s.latch=shop.step
			if visitor:
				# The player may stay at the threshold after the door closes.
				s.windows.shut()
				s.visit.hide()
		for item in old_panels:item.visible=old_panels[item]
		old_panels.clear()
		dim.hide()
		started=false
	# On entry the camera stays inside after the leaf shuts. Hiding the
	# plate alone would still render the street once per frame.
	_close_view()
	shop={}
	leaf=null
