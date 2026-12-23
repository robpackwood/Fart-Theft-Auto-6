extends Control

const Units := preload("res://scripts/units.gd")

# Persistent one-line phone prompt above the map. An incoming text expands
# over it for a few seconds, without covering the player or the subtitles.
const T:=preload("res://scripts/air_type.gd")
const Mail:=preload("res://scripts/station_mail.gd")
const Book:=preload("res://scripts/episodes.gd")
var story:Node
var prompt:Control
var key:Label
var nameplate:Label
var badge:Control
var amount:Label
var notice:Control
var sender:Label
var subject:Label
var todo:Label
var remaining:=0.
var last:=-1
var pad:=false
var job:Control
var destination:Label
var kind:Label
var length:Label
var nav_arrow:Polygon2D
var site:Control
var height:Label
var route_id:=""
const Relief:=preload("res://scripts/relief.gd")

func build(c:Node)->void:
	story=c
	name="AirMailHUD"
	var host:Control=story.g.game_interface.gameplay
	host.add_child(self)
	host.move_child(self,story.g.destination_map.get_index())
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	prompt=T.frame(self,Rect2(32,441,188,36),Color("0a1125ec"),17,1,Color("819ebd8c"))
	T.frame(prompt,Rect2(6,5,48,26),T.MINT,12)
	key=T.label(prompt,"Tab",Rect2(6,3,48,28),16,T.INK,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	nameplate=T.label(prompt,"Phone",Rect2(64,1,112,33),17,T.PAPER,T.BOLD)
	badge=T.frame(prompt,Rect2(151,6,29,24),T.CORAL,12)
	amount=T.label(badge,"1",Rect2(0,-1,29,25),15,T.INK,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	notice=T.frame(self,Rect2(32,310,345,122),Color("0a1125f5"),18,1,Color("69f6d9ad"))
	sender=T.label(notice,"",Rect2(18,8,310,24),16,T.MINT,T.BOLD)
	subject=T.label(notice,"",Rect2(18,30,310,38),24,T.PAPER,T.BOLD)
	T.frame(notice,Rect2(18,76,303,1),Color("516482"))
	todo=T.label(notice,"",Rect2(18,78,310,35),18,T.SUN,T.BOLD)
	notice.hide()
	job=T.frame(self,Rect2(24,22,389,77),Color("0a1125ed"),13,1,Color("829dbf66"))
	T.frame(job,Rect2(12,10,58,57),T.SUN,11)
	nav_arrow=Polygon2D.new()
	nav_arrow.position=Vector2(41,38)
	nav_arrow.color=T.INK
	nav_arrow.antialiased=true
	nav_arrow.polygon=PackedVector2Array([Vector2(0,-18),Vector2(15,14),Vector2(0,7),Vector2(-15,14)])
	job.add_child(nav_arrow)
	kind=T.label(job,"",Rect2(84,6,208,28),16,T.MINT,T.BOLD)
	length=T.label(job,"",Rect2(285,6,86,28),17,T.SUN,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	destination=T.label(job,"",Rect2(83,29,285,40),28,T.PAPER,T.BOLD)
	site=Control.new()
	site.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(site)
	var triangle:=Polygon2D.new()
	triangle.polygon=PackedVector2Array([Vector2(-11,-17),Vector2(11,-17),Vector2(0,-4)])
	triangle.antialiased=true
	triangle.color=T.SUN
	site.add_child(triangle)
	T.frame(site,Rect2(-42,-45,84,30),T.SUN,14,2,T.INK)
	height=T.label(site,"",Rect2(-42,-46,84,30),17,T.INK,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	job.hide()
	site.hide()
	hide()

func incoming(id:String)->void:
	if id=="":return
	var msg:=Mail.note(id)
	sender.text="AIRMAIL    /    "+msg[0]
	subject.text=msg[1]
	T.fit(subject,24,302.)
	var next:String=story.logbook.tracked
	todo.text="GPS    /    "+Book.title(next) if next!="" else "Check your inbox"
	T.fit(todo,18,302.)
	remaining=6.5
	notice.show()
	notice.modulate.a=0.

func read()->void:
	remaining=0.
	notice.hide()

func tick(dt:float)->void:
	var g:Node3D=story.g
	visible=story.live and not (g.paused or g.wedding.ui.completed or g.destination_map.visible or g.lunch.serving or g.photo_mode.active or g.tax.on_mic or g.game_interface.choice_overlay.visible or g.wedding.ending!="")
	if not visible:return
	if pad!=g.using_pad or last!=story.logbook.revision:
		pad=g.using_pad
		last=story.logbook.revision
		key.text="Back" if pad else "Tab"
		var unread:int=story.logbook.unread()
		badge.visible=unread>0
		amount.text=str(unread)
		nameplate.text="Phone" if story.logbook.issue.is_empty() else "Save issue"
	if remaining>0.:
		remaining=maxf(.0,remaining-dt)
		var f:=smoothstep(6.5,6.21,remaining)
		notice.position.x=32.-(1.-f)*52.
		notice.modulate.a=f*smoothstep(0.,.35,remaining)
		notice.visible=remaining>.0

func guide()->bool:
	var g:Node3D=story.g
	job.visible=story.gps!="" and not (g.pursuit.active or g.boxing.card.visible or g.lunch.active or g.tax.active or g.wedding.active or g.inspection_time>0. or g.delivery_time>0.)
	site.hide()
	if not job.visible:return false
	var point:Vector3=story.last_position
	var here:Vector3=g.current_car.position if g.current_car else g.player.position
	var way:Vector2=Vector2(point.x,point.z)
	var origin:=Vector2(here.x,here.z)
	var route:PackedVector2Array=g.destination_map.route
	var direct:=origin.distance_to(way)
	if route.size()>=2 and direct>9.:
		var index:=1
		while index<route.size()-1 and route[index].distance_squared_to(origin)<5.:index+=1
		way=route[index]
	var step:=way-origin
	if g.current_car:
		nav_arrow.rotation=g.destination_map.bearing(step)
	else:
		var local:Vector3=g.camera.global_basis.inverse()*Vector3(step.x,0.,step.y)
		nav_arrow.rotation=atan2(local.x,-local.z)
	if route_id!=story.gps:
		route_id=story.gps
		destination.text=Book.title(route_id)
		T.fit(destination,28,284.)
	var arrive:=direct<9.
	length.text="HERE" if arrive else Units.distance(direct)
	kind.text=("[%s]   START JOB"%("R3" if g.using_pad else "Enter")) if arrive else "GPS    /    "+Book.INFO[route_id].type
	if direct>120. or direct<4.:return true
	point.y+=Relief.ground(point)+2.65
	var camera:Camera3D=g.camera
	if camera.is_position_behind(point):return true
	var px:=get_global_transform_with_canvas().affine_inverse()*camera.unproject_position(point)
	if Rect2(115,175,1050,310).has_point(px) and not (g.banner.visible and g.banner.get_global_rect().grow(49).has_point(px)):
		site.position=px+Vector2.UP*(3.*sin(g.game_time*3.))
		height.text=length.text
		site.show()
	return true
