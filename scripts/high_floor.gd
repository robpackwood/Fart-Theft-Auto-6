extends Node3D

const Fittings:=preload("res://scripts/floor_fittings.gd")
const Book:=preload("res://scripts/floor_book.gd")
const Finish:=preload("res://scripts/interior_finishes.gd")
const T:=preload("res://scripts/air_type.gd")
const HALL:=1<<17
const LIMIT:=5
const Mirror:=preload("res://scripts/wall_mirror.gd")
var silver:Mirror
var cache:={}
var recent:Array[int]=[]
var current:Dictionary={}
var panorama_size:=Vector2i.ZERO
var detail:=false
var previous_look:=Basis.IDENTITY
var material:=ShaderMaterial.new()
var model:=MeshInstance3D.new()
var lights:Array[OmniLight3D]=[]
var glow:=OmniLight3D.new()
var glass:=MeshInstance3D.new()
var pane:=QuadMesh.new()
var glazing:=ShaderMaterial.new()
var outdoors:SubViewport
var lens:Camera3D
var view_at:=Vector3.INF
var renew:=.0
var tip_time:=.0
var display:Panel
var heading:Label
var nameplate:Label
var note:Label
var at_window:=false
var read_view:=false
var space:Dictionary
var ready_to_show:=false

func prepare(canvas:CanvasLayer)->void:
	name="OccupiedLevel"
	hide()
	add_child(model)
	add_child(glow)
	add_child(glass)
	display=T.frame(canvas,Rect2(34,32,456,142),Color("0b1d26ed"),12,1,Color("f1d3a139"))
	heading=T.label(display,"",Rect2(20,9,416,26),16,T.MINT,T.BOLD)
	nameplate=T.label(display,"",Rect2(20,35,416,41),37,T.PAPER,T.NARROW)
	note=T.label(display,"",Rect2(20,77,416,56),16,T.PAPER,T.BODY)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	display.hide()

func _build()->void:
	ready_to_show=true
	material.shader=preload("res://scripts/room_finish.gdshader")
	material.set_shader_parameter("branch",true)
	Finish.dress(material)
	model.material_override=material
	model.layers=HALL
	for i in 4:
		var bulb:=OmniLight3D.new()
		bulb.layers=HALL
		bulb.light_cull_mask=HALL|Mirror.ACTOR
		bulb.light_energy=1.224
		bulb.light_specular=.236
		lights.append(bulb)
		add_child(bulb)
	glow.layers=HALL
	glow.light_cull_mask=HALL|Mirror.ACTOR
	glow.light_color=Color("d8eaff")
	glow.light_specular=.218
	if DisplayServer.get_name()=="headless":return
	outdoors=SubViewport.new()
	outdoors.name="ThroughGlass"
	outdoors.render_target_update_mode=SubViewport.UPDATE_DISABLED
	outdoors.size=Vector2i(1280,384)
	outdoors.use_occlusion_culling=false
	add_child(outdoors)
	lens=Camera3D.new()
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.cull_mask &= ~(HALL|Mirror.ACTOR|Mirror.SILVER)
	outdoors.add_child(lens)
	lens.make_current()
	glazing.shader=preload("res://scripts/high_window.gdshader")
	preload("res://scripts/surface_library.gd").glass(glazing)
	glazing.set_shader_parameter("streets",outdoors.get_texture())
	material.set_shader_parameter("skyline_view",outdoors.get_texture())
	glass.mesh=pane
	glass.material_override=glazing
	glass.layers=HALL
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func arrange(f:Dictionary,level:int)->void:
	if not ready_to_show:_build()
	current=Book.plan(f,level)
	transform=current.root
	var id:int=current.seed
	if not cache.has(id):
		var kit:=Fittings.new()
		kit.build(current)
		cache[id]={"mesh":kit.bake(),"limits":kit.obstacles,"heights":kit.heights,
			"lamps":kit.lamps,"tone":kit.tone,"trim":kit.accent,"sill":kit.window_sill,
			"window":Vector2(kit.glass_width,kit.glass_height),"title":kit.feature_name,
			"line":kit.feature_line,"focus":kit.feature_at}
		if recent.size()==LIMIT:cache.erase(recent.pop_front())
	else:recent.erase(id)
	recent.append(id)
	space=cache[id]
	model.mesh=space.mesh
	Finish.tune(material,id,space.tone,current.d,current.w)
	Finish.contacts(material,space.limits,true)
	for i in lights.size():
		var lamp:=lights[i]
		lamp.position=space.lamps[i]-Vector3.UP*.184
		lamp.omni_range=3.61+.28*(current.w+current.d)
		lamp.light_color=Color("ffedd5").lerp(space.trim,.149) if i%2 else Color("edf5ff").lerp(space.tone,.08)
	glow.position=Vector3(.0,2.253,-current.d+.686)
	glow.omni_range=4.+current.d*.81
	if silver:silver.release()
	if outdoors and current.type in [Book.PILATES,Book.FITNESS]:
		if not silver:
			silver=Mirror.new()
			add_child(silver)
		silver.mount(Vector3(-current.w+.133,1.707,-current.d*.179),minf(5.159,current.d*1.188))
	if outdoors:
		glass.position=Vector3(.0,space.sill+space.window.y*.5,-current.d-.064)
		pane.size=space.window+Vector2(.038,.074)
		var width:=1536 if get_viewport().size.x>=1700 else 1152
		panorama_size=Vector2i(width,maxi(192,roundi(width*pane.size.y/pane.size.x)))
		outdoors.size=panorama_size
		detail=false
		glazing.set_shader_parameter("close_up",false)
		material.set_shader_parameter("aperture",Vector4(pane.size.x,space.sill-.037,pane.size.y,-glass.position.z))
		material.set_shader_parameter("full_window",true)
		glazing.set_shader_parameter("size_m",pane.size)
		glazing.set_shader_parameter("room_color",space.tone)
		view_at=Vector3.INF
		renew=.0
	heading.text="FLOOR %s   /   %s"%[Book.number(level),Book.title(f).to_upper()]
	T.fit(heading,16,412.)
	nameplate.text=Book.label(f,level).to_upper()
	T.fit(nameplate,37,412.)
	tip_time=.0
	read_view=false
	at_window=false

func close()->void:
	if silver:silver.release()
	if outdoors:outdoors.render_target_update_mode=SubViewport.UPDATE_DISABLED
	hide()
	display.hide()
	read_view=false

func window(g:Node3D,dt:float,force:=false)->void:
	glow.light_energy=.21 if g.city.night else lerpf(1.614,.748,clampf(g.city.weather.air.x+.22*g.city.weather.air.z,.0,1.))
	if not outdoors:return
	if silver:silver.reflect_room(g,dt,force)
	var eye:=to_local(g.camera.global_position)
	renew-=dt
	# Fixed glass, moving eye. Project from the exact head position through
	# all four edges. Clip just beyond the façade and its balcony rails.
	var local:=eye-glass.position
	# At arm's length, a full-width projection would stretch a small
	# fraction of the glass texture across the display. Spend these pixels
	# on the actual view instead, keeping the glazing on the original quad.
	var zoom:=read_view or local.z<1.846
	if zoom!=detail:
		detail=zoom
		force=true
		var size:Vector2i=get_viewport().size
		var native:=Vector2(size)*minf(1.,2304./maxf(size.x,1.))
		outdoors.size=Vector2i(native.round()) if zoom else panorama_size
		glazing.set_shader_parameter("close_up",zoom)
		material.set_shader_parameter("full_window",not zoom)
	if detail and not previous_look.is_equal_approx(g.camera.global_basis):force=true
	if not force and (local.z<=.05 or (renew>.0 and view_at.distance_squared_to(eye)<.0025)):return
	if not force and not g.camera.is_position_in_frustum(glass.global_position):
		if renew>-.13:return
	renew=.09
	view_at=eye
	var clip:=maxf(.18,local.z)+.734
	var ratio:=clip/maxf(.12,local.z)
	var offset:=Vector2(-local.x,-local.y)*ratio
	if detail:
		lens.global_transform=g.camera.global_transform
		previous_look=lens.global_basis
		lens.set_perspective(g.camera.fov,clip,maxf(1600.,g.camera.far))
	else:
		lens.global_transform=global_transform.translated_local(eye)
		lens.set_frustum(pane.size.y*ratio,offset,clip,maxf(1600.,g.camera.far))
	glazing.set_shader_parameter("moisture",g.city.weather.rain*.895+g.city.weather.film*.093)
	outdoors.render_target_update_mode=SubViewport.UPDATE_ONCE

func _walk(p:Vector3,travel:Vector3)->Vector3:
	var at:=Vector2(p.x,p.z)
	var steps:=maxi(1,ceili(travel.length()/.104))
	for i in steps:
		for axis in 2:
			var dest:=at
			dest[axis]+=(travel.x if axis==0 else travel.z)/steps
			dest.x=clampf(dest.x,-current.w+.356,current.w-.356)
			dest.y=clampf(dest.y,-current.d+.484,current.d-(.613 if absf(dest.x)<1.254 else .349))
			var blocked:=false
			for bounds:Rect2 in space.limits:
				if bounds.grow(.302).has_point(dest):
					blocked=true
					break
			if not blocked:at=dest
	return Vector3(at.x,0,at.y)

func _camera(s:RefCounted)->void:
	var target:Vector3=s.on_floor+Vector3.UP*1.338
	var boom:=Vector3(.372,.643,2.602).rotated(Vector3.RIGHT,-s.peek).rotated(Vector3.UP,s.turn)
	var fraction:=1.
	var limit:=Vector3(current.w-.239,2.627,current.d-.312)
	for axis in 3:
		if absf(boom[axis])<.0001:continue
		var end:=limit[axis] if boom[axis]>0. else -limit[axis]
		if axis==1 and boom[axis]<0.:end=.538
		fraction=minf(fraction,(end-target[axis])/boom[axis])
	for i in space.limits.size():
		if minf(target.y,target.y+boom.y*fraction)>space.heights[i]+.162:continue
		var b:Rect2=space.limits[i].grow(.143)
		var box:=AABB(Vector3(b.position.x,.0,b.position.y),Vector3(b.size.x,space.heights[i]+.233,b.size.y))
		var hit=box.intersects_segment(target,target+boom*fraction)
		if hit!=null:fraction=minf(fraction,maxf(.0,target.distance_to(hit)/boom.length()-.04))
	var first:=fraction<.349 or read_view
	var eye:Vector3=s.on_floor+Vector3.UP*1.624 if first else target+boom*fraction
	var ray:=Vector3.FORWARD.rotated(Vector3.RIGHT,-s.peek-(.0 if read_view else .114)).rotated(Vector3.UP,s.turn)
	if not first:ray=(target+ray*1.04-eye).normalized()
	s.g.player.visible=not first
	s.g.camera.fov=66. if not read_view else 55.
	s.g.camera.transform=transform*Transform3D(Basis.IDENTITY,eye).looking_at(eye+ray)

func action(s:RefCounted)->void:
	if at_window or read_view:
		read_view=not read_view
		if read_view:
			s.turn=0.
			s.peek=.071
		_camera(s)
		window(s.g,.0,true)
		return
	tip_time=6.7
	s.g.sound.cue(true)

func tick(s:RefCounted,dt:float)->void:
	var g:Node3D=s.g
	s._orbit(dt)
	s.entry_delay=maxf(.0,s.entry_delay-dt)
	var motion:Vector2=s.axes().rotated(-s.turn) if s.entry_delay<=.0 else Vector2.ZERO
	var prev:Vector3=s.on_floor
	if motion.length_squared()>.001:
		read_view=false
		s.on_floor=_walk(prev,Vector3(motion.x,0,motion.y)*dt*3.14)
		g.player.rotation.y=lerp_angle(g.player.rotation.y,rotation.y+atan2(-motion.x,-motion.y),minf(1.,dt*14.))
	g.runner.resolve(Vector3(motion.x,0,motion.y)*dt*3.14,s.on_floor-prev,.144,maxf(dt,.0001))
	g.art.animate(g.player,g.runner.speed/g.runner.RUN)
	g.player.get_meta("cartoon_hero").position.y=.144
	if g.runner.contact:g.footstep_audio.contact(1,g.runner.speed,g.runner.left,.0)
	g.player.position=transform*s.on_floor
	at_window=s.on_floor.z< -current.d+1.78
	_camera(s)
	window(g,dt)
	display.visible=not read_view
	tip_time=maxf(.0,tip_time-dt)
	var act:="Y" if g.using_pad else "E"
	var lift:="D-pad Up" if g.using_pad else "V"
	var turn:="Right stick" if g.using_pad else "Mouse"
	var use:=("Back" if read_view else "Look outside") if at_window or read_view else String(space.title)
	note.text=space.line if tip_time>.0 else "Walk to the glass for a closer view. Take the elevator to G to return to the street."
	s.footer.text="%s   %s      /      %s   Look      /      %s   Elevator"%[act,use,turn,lift]
