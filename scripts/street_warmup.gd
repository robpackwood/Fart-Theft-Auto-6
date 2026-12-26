extends CanvasLayer

# The island is resident from boot. A few actual views exercise the same
# materials, MSAA and framebuffers as gameplay, including on drivers that
# defer upload or shader specialization until a surface is first drawn.
const Press:=preload("res://scripts/press.gd")
const VIEWS:=[
	# The first bend on Gust exposes surfaces hidden by the starting block.
	[Vector3(-1.33,3.34,-1.4),Vector3(.11,1.48,-13.4),"CHECKING THE LIGHTS"],
	[Vector3(.18,3.08,-16.8),Vector3(-2.,1.48,-28.3),"CLEARING THE CROSSWALK"],
	[Vector3(4.9,1.8,9.6),Vector3(1.2,1.15,3.),"WARMING THE SEATS"],
	[Vector3(-61.,2.1,69.),Vector3(79.,2.,69.),"CHECKING THE AIR QUALITY"],
	[Vector3(31.,2.,69.),Vector3(-119.,1.5,69.),"OPENING THE SHOPS"],
	[Vector3(103.,4.,-70.),Vector3(164.,2.,-81.),"ROLLING DOWN THE WINDOWS"],
	[Vector3(404.,3.,69.),Vector3(230.,2.,69.),"TESTING THE EXHAUST"],
	[Vector3(761.,3.,31.),Vector3(810.,2.,-67.),"CLEARING THE AIR"]
]
var caption:Label
var count:Label
var strip:Polygon2D

func _input(_event:InputEvent)->void:
	get_viewport().set_input_as_handled()

func build_meter()->void:
	layer=65
	# The real title sits above the street cameras, so loading can use
	# the same moving background and logo without drawing another copy.
	var type:=preload("res://scripts/air_type.gd")
	Press.strip(self,Rect2(67,346,407,53),Press.INK,12)
	Press.strip(self,Rect2(392,346,82,53),type.SUN,12)
	caption=type.label(self,"",Rect2(88,345,306,53),23,type.PAPER,type.NARROW)
	count=type.label(self,"",Rect2(397,345,70,53),18,type.INK,type.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	strip=Press.strip(self,Rect2(67,399,394,5),type.MINT,2.)
	type.label(self,"Built by Asstra",Rect2(937,655,276,38),18,type.PAPER,type.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)

func percent(value:float)->void:
	strip.scale.x=maxf(.009,value)
	count.text="%d%%"%roundi(value*100.)

func warm(game:Node3D)->void:
	game.add_child(self)
	var view:Camera3D=game.camera
	var start:=view.transform
	var mask:=view.cull_mask
	var angle:=view.fov
	var title:Control=game.game_interface.title_screen
	offset=title.position
	get_viewport().size_changed.connect(func()->void:
		if is_instance_valid(title):offset=title.position
	)
	title.suspend_street(false)
	title.page.hide()
	build_meter()
	caption.text="PREPARING GAS CITY"
	percent(.7)
	await RenderingServer.frame_post_draw
	for i in VIEWS.size():
		if game.running or not game.game_interface.title_screen.visible:break
		var pose:Array=VIEWS[i]
		caption.text=pose[2]
		percent(.7+.3*float(i+1)/VIEWS.size())
		view.cull_mask=0xfffff
		view.fov=69.
		view.position=pose[0]
		view.look_at(pose[1])
		await RenderingServer.frame_post_draw
	if not game.running and game.game_interface.title_screen.visible:
		view.transform=start
		view.fov=angle
		view.cull_mask=mask
		title.suspend_street(true)
		title.page.show()
		title.play.grab_focus()
	hide()
	set_process_input(false)
	queue_free()
