extends RefCounted

# Through the shopfront glass. The two bays share the same room and the
# walking player takes it over with the same moving clerk and laundry.
# No interactive menus or missions run in the drive-by view.
const Shop:=preload("res://scripts/shopfront_set.gd")
const Finish:=preload("res://scripts/interior_finishes.gd")
const Surface:=preload("res://scripts/surface_library.gd")
const NONE:=Vector2(-10000.,-10000.)
const OFFSET:=Vector3(.0,1.32,4.514)
var occupied:=NONE
var signs:=preload("res://scripts/counter_boards.gd").new()
const Values:=preload("res://scripts/object_values.gd")
var pivot:MeshInstance3D
var original:ShaderMaterial
var frame:=ShaderMaterial.new()
var pane_finish:=ShaderMaterial.new()
var insert:MeshInstance3D

var crew:RefCounted
var room:Node3D
var walls:MeshInstance3D
var wood:=ShaderMaterial.new()
var voltage:=-1.
var veils:Array[MeshInstance3D]=[]
var stocks:Array[ShaderMaterial]=[]
var lamps:Array[OmniLight3D]=[]
var address:=Vector3.INF

func setup(city:Node3D)->void:
	room=Node3D.new()
	walls=MeshInstance3D.new()
	room.name="StreetInterior"
	room.hide()
	city.add_child(room)
	wood.shader=preload("res://scripts/room_finish.gdshader")
	Finish.dress(wood)
	walls.material_override=wood
	room.add_child(walls)
	signs.setup(room)
	var source:=preload("res://scripts/entrances.gdshader").code
	for material:ShaderMaterial in [frame,pane_finish]:
		var model:=Shader.new()
		model.code=("#define CLEAR_FRAME\n" if material==frame else "#define CLEAR_PANE\n")+source
		material.shader=model
		Surface.metal(material)
		Surface.glass(material)
		Surface.rooms(material)
		Surface.timber(material)
	insert=MeshInstance3D.new()
	insert.name="SwingGlass"
	insert.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	insert.material_override=pane_finish
	insert.hide()
	city.add_child(insert)
	var shade:=Shader.new()
	shade.code="#define FRONT_FADE\n"+preload("res://scripts/shop_window.gdshader").code
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://scripts/counter_glass.gdshader")
	var pane:=QuadMesh.new()
	pane.size=Vector2(3.2,1.69)
	pane.material=glass
	var box:=BoxMesh.new()
	for side in [-1.,1.]:
		var window:=MeshInstance3D.new()
		window.mesh=pane
		window.position=OFFSET+Vector3.RIGHT*side*2.6
		window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(window)
		var cover:=MeshInstance3D.new()
		cover.mesh=box
		cover.position=window.position
		cover.scale=Vector3(3.2,1.69,.045)
		cover.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var print:=ShaderMaterial.new()
		print.shader=shade
		print.render_priority=1
		Surface.rooms(print)
		Surface.glass(print)
		cover.material_override=print
		room.add_child(cover)
		veils.append(cover)
		var lamp:=OmniLight3D.new()
		lamp.omni_range=4.84
		lamp.light_specular=.29
		lamp.light_color=Color("ffede1")
		lamp.position=Vector3(1.43*side,2.08,.83)
		room.add_child(lamp)
		lamps.append(lamp)

func _reveal(city:Node3D,shop:Dictionary,opacity:float)->void:
	if pivot!=shop.door:
		_restore()
		pivot=shop.door
		original=pivot.material_override
		Values.override_material(pivot,frame)
		# The door animates during crossing shots that suspend weather
		# updates. Inherit every hinge transform, including interpolation.
		insert.reparent(pivot,false)
		insert.mesh=pivot.mesh
		Values.write(insert,"doorway_bay",Values.read(pivot,"doorway_bay"))
		insert.show()
	pane_finish.set_shader_parameter("reveal",opacity)
	_follow(city)

func _follow(city:Node3D)->void:
	if not pivot:return
	frame.set_shader_parameter("wet",city.wet)
	pane_finish.set_shader_parameter("wet",city.wet)

func _restore()->void:
	if not pivot:return
	Values.override_material(pivot,original)
	insert.hide()
	insert.reparent(room.get_parent(),false)
	pivot=null

func operate(city:Node3D,at:Vector2)->void:
	if not city.is_inside_tree() or not insert.is_inside_tree():return
	_close()
	_restore()
	occupied=at
	if at==NONE:return
	for site:Dictionary in city.shops_open:
		var p:Vector3=site.lot.position+OFFSET
		if Vector2(p.x,p.z).is_equal_approx(at):
			_reveal(city,site,1.)
			return

func _close()->void:
	if address==Vector3.INF:return
	for display in stocks:display.set_shader_parameter("preview_window",NONE)
	stocks.clear()
	_restore()
	address=Vector3.INF
	room.hide()
	walls.mesh=null

func _present(city:Node3D,shop:Dictionary,opacity:float)->void:
	if address!=shop.step:
		_close()
		address=shop.step
		var mesh:ArrayMesh=city.shopfronts.suite(shop.style,address)
		Finish.tune(wood,hash(address),Shop.PAINT[shop.style])
		Finish.contacts(wood,mesh.get_meta("footprints"))
		walls.mesh=mesh
		signs.show_menu(shop)
		room.transform=shop.lot.transform
		room.reset_physics_interpolation()
		var at:=room.position+OFFSET
		for i in 2:
			var stock:int=Shop.STOCK[shop.style]
			if i==0:stock=Shop.SECOND_BAY.get(stock,stock)
			var display:ShaderMaterial=city.shop_glass[stock]
			display.set_shader_parameter("preview_window",Vector2(at.x,at.z))
			stocks.append(display)
			var print:ShaderMaterial=veils[i].material_override
			print.set_shader_parameter("stock_layout",float(stock))
			print.set_shader_parameter("open_at_night",stock in Shop.LATE_DISPLAYS)
		if crew:crew.assign(room,shop,wood,true)
		room.show()
	var feed:float=city.window_spill.room_power(room.position)
	if voltage!=feed:
		voltage=feed
		wood.set_shader_parameter("mains",feed)
		signs.voltage(feed)
	if crew:crew.window_step(city,feed)
	_reveal(city,shop,opacity)
	for veil in veils:
		veil.visible=opacity<.999
		if veil.visible:
			var print:ShaderMaterial=veil.material_override
			print.set_shader_parameter("street_cover",1.-opacity)
			print.set_shader_parameter("wet",city.wet)
			print.set_shader_parameter("night",city.night)
	for lamp in lamps:lamp.light_energy=.97*opacity*feed

func update(city:Node3D,eye:Vector3)->void:
	var cache:Shop=city.shopfronts
	cache.collect()
	if occupied!=NONE:
		_follow(city)
		return
	# The nearest two addresses are 23 m apart. Their fade regions
	# never intersect. Prefetch another block out, even from behind.
	if eye.y>12.72:
		_close()
		return
	var found:Dictionary={}
	var show:=.0
	for site:Dictionary in city.shops_open:
		if not Shop.JOBS.has(site.style):continue
		var gap:Vector3=eye-site.lot.position-OFFSET
		var d2:=gap.length_squared()
		if d2>36.*36.:continue
		cache.warm(site.step)
		if gap.z<=.04 or d2>=11.4*11.4 or not cache.rooms.has(site.step):continue
		var d:=sqrt(d2)
		show=(1.-smoothstep(6.6,11.4,d))*smoothstep(.04,.29,gap.z/d)
		found=site
	if show>.001:_present(city,found,show)
	else:_close()
