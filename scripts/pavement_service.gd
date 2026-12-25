extends RefCounted

# Only lots with a continuous walking lane between the furniture and
# the curb. The wall on the left of each doorway shelters the table.
const LOTS:=[Vector2i(-2,1),Vector2i(1,-2),Vector2i(-5,2),Vector2i(-1,-2),
	Vector2i(2,1),Vector2i(2,-5),Vector2i(-3,3),Vector2i(1,-1),Vector2i(2,4),
	Vector2i(-1,14),Vector2i(-24,-16),Vector2i(21,16),Vector2i(-30,-8)]
const BISTRO:=preload("res://assets/detail/PavementBistro.res")
const STATION:=Vector3(-1.99,.144,5.173)
var tables:Array[MeshInstance3D]=[]
var orders:Array[ArrayMesh]=[]
const MENU:={3:preload("res://assets/detail/DanishPlate.res"),14:preload("res://assets/detail/DoubleSlider.res"),
	15:preload("res://assets/detail/StreetTaco.res"),16:preload("res://assets/detail/ChiliBowl.res"),
	18:preload("res://assets/detail/CornerSlice.res")}

var place_settings:Array[ShaderMaterial]=[]
var dish_finish:=ShaderMaterial.new()

func setup(city:Node3D)->void:
	dish_finish.shader=preload("res://scripts/tableware.gdshader")
	preload("res://scripts/surface_library.gd").timber(dish_finish)
	dish_finish.set_shader_parameter("grain",preload("res://assets/detail/quay_rust.res"))
	dish_finish.set_shader_parameter("plates",-1)
	for count in 3:
		var finish:ShaderMaterial=dish_finish.duplicate()
		finish.set_shader_parameter("plates",count)
		place_settings.append(finish)
	tables.resize(LOTS.size())
	orders.resize(LOTS.size())
	for site:Dictionary in city.shops_open:
		if site.style not in MENU:continue
		var lot:Node3D=site.lot
		var station:=LOTS.find(Vector2i(floori(lot.position.x/23.),floori(lot.position.z/23.)))
		if station<0:continue
		var table:=MeshInstance3D.new()
		table.name="WindowTable"
		table.position=STATION
		table.mesh=BISTRO
		table.material_override=place_settings[0]
		table.visibility_range_end=136.
		table.visibility_range_end_margin=12.
		lot.add_child(table)
		tables[station]=table
		orders[station]=MENU[site.style]
		# The cast pedestal bolts to the pavement. Keep collision present
		# even with no guests, and leave the full doorway unobstructed.
		city.obstacle(table,Vector3.ZERO,Vector2(1.75,.586))
		city.register_camera_prop(table,Vector3(0,.75,0),Vector3(.58,.058,.58))
		for side in [-1.,1.]:
			var seat:=Vector3(.612*side,.477,0.)
			city.register_camera_prop(table,seat,Vector3(.45,.07,.46))
			city.register_camera_prop(table,Vector3(side*.812,.711,.0),Vector3(.081,.411,.421))
			city.street_shadows.box(table.to_global(seat),Vector3(.423,.044,.418))
		city.street_shadows.box(table.to_global(Vector3.UP*.75),Vector3(.531,.04,.531))
		city._prop_shadow(table,Vector3.UP*.009,Vector2(1.93,.795))

# Sites sharing the same pair are more than twice the drawing range
# apart. Move them as a group to preserve opposite seats and cup grips.
const CREW:=[2,4,0,3,1,2,4,0,3,2,4,1,0]
const RANGE:=70.
const StreetOutfit:=preload("res://scripts/street_outfit.gd")
const Carry:=preload("res://scripts/street_carry.gd")
const CAST:=[0,1,2,3,4,5,7,8,9,13]
# Millimetres of hip lift for the ten cuts at the unpadded seat.
const FIT:=[26,-23,13,-10,26,18,-13,-3,-19,19]
const POSE:=[0,3,1,2,0,3,1,2,1,3]

class Party extends Node3D:
	var guests:Array[Node3D]=[]
	var faces:Array[MeshInstance3D]=[]
	var players:Array[AnimationPlayer]=[]
	var plates:Array[MeshInstance3D]=[]
	var drink:Carry
	var address:=-1
	var served:=-1
	var last_turn:=-1

	func prepare(art:RefCounted,pair:int,finish:ShaderMaterial)->void:
		hide()
		for chair in 2:
			var id:int=744+CAST[pair*2+chair]
			var side:=float(chair*2-1)
			var guest:=Node3D.new()
			guest.position=Vector3(.612*side,0,0)
			guest.rotation.y=side*(PI*.5+.133)
			add_child(guest)
			guest.set_meta("index",id)
			guest.set_meta("street_outfit",StreetOutfit.new(id))
			art.person(guest,Color("764630"),id)
			# Lap poses leave the right hand free to lift a cup. The
			# listener can lean in or sit back with folded arms.
			var model:Node3D=guest.get_meta("actor_model")
			model.position=Vector3.DOWN*.005
			var slot:=pair*2+chair
			art.residents.posture.sit(guest,POSE[slot],(.505+.001*FIT[slot])*model.scale.x/model.scale.y)
			art.pause_when_hidden(guest)
			guests.append(guest)
			faces.append(guest.get_meta("portrait"))
			players.append(guest.get_meta("animation"))
			faces[-1].set_process(false)
		drink=Carry.new()
		drink.attach(guests[0],Carry.COFFEE)
		for side in [-1.,1.]:
			var dish:=MeshInstance3D.new()
			dish.name="Order" if side<0. else "SecondOrder"
			dish.material_override=finish
			dish.position=Vector3(.121*side,.778,.027)
			dish.rotation.y=side*.233 if side<0. else PI+.401
			dish.visibility_range_end=29.
			dish.visibility_range_end_margin=2.
			add_child(dish)
			plates.append(dish)

	func clear()->void:
		if address<0:return
		hide()
		drink.rest()
		for face in faces:
			face.listener.reset(face)
			face.set_process(false)
		address=-1
		served=-1
		last_turn=-1

	func seat(at:int,count:int)->void:
		if served==count:return
		last_turn=-1
		served=count
		for i in 2:
			guests[i].visible=i<count
			plates[i].visible=i<count
			faces[i].listener.reset(faces[i])
		address=at
		visible=count>0
		if count==0:drink.rest()

	func act(delta:float,seconds:float,d2:float)->void:
		# Keep a real seated silhouette at a distance, without advancing
		# offscreen face or body poses. Never substitute a standing walker.
		for i in served:
			var animate:=d2<34.*34.
			if players[i].active!=animate:players[i].active=animate
			var close:=d2<24.*24.
			if faces[i].is_processing()!=close:faces[i].set_process(close)
		if d2>=34.*34.:return
		drink.phase=fposmod(.23*address+.17,1.)
		var t:=fposmod(seconds+drink.phase*13.,13.)
		if served==2:
			# Alternate the two halves of an ambient conversation.
			# Leave the drinker's mouth free during the sip.
			var speaker:=1 if t<2.9 else 0 if t>5.1 and t<8.1 else -1
			for i in 2:
				var listening:=t<9.8 and (i==1 or t>4.)
				faces[i].listener.partner=faces[1-i] if listening else null
			if speaker!=last_turn and speaker>=0 and d2<24.*24.:
				faces[speaker].listener.speak("You ordered the extra hot sauce?" if speaker else "I'm saving it for the ride home.",2.16)
			last_turn=speaker
		drink.follow(guests[0],players[0],delta,seconds)

var groups:Array[Party]=[]
var previous:=-1.
var stations:=PackedInt32Array()

func staff(city:Node3D,art:RefCounted)->void:
	for index in 5:
		var group:=Party.new()
		group.name="WindowGuests%d"%index
		city.add_child(group)
		group.prepare(art,index,dish_finish)
		groups.append(group)
	stations.resize(groups.size())

func covers(at:int,minutes:int,wet:bool)->int:
	if wet:return 0
	# The cafe fills early. Downtown lunch runs later at the restaurants.
	# A few pizza and burger tables even have an after-midnight shift.
	var stagger:=posmod(at*37,43)
	if at==0:
		if minutes<365 or minutes>=1115:return 0
		return 2 if minutes<580 or minutes>=685 and minutes<940 else 1
	var late:=at in [7,9,10,12]
	if late and minutes<72+stagger:return 1
	if minutes<535+stagger or minutes>1330+stagger and not late:return 0
	if minutes<649+stagger:return 1
	if minutes<859+stagger or minutes>=1070+stagger and minutes<1224+stagger:return 2
	return 1 if minutes>=998+stagger or at%3!=0 else 0

func attend(city:Node3D,camera:Camera3D,seconds:float)->void:
	if groups.is_empty():return
	var dt:=clampf(seconds-previous,0.,.15)
	previous=seconds
	stations.fill(-1)
	var eye:=camera.global_position
	for i in tables.size():
		if eye.distance_squared_to(tables[i].global_position)<RANGE*RANGE:stations[CREW[i]]=i
	for j in groups.size():
		var at:=stations[j]
		var group:=groups[j]
		if group.address!=at:
			if group.address>=0:tables[group.address].material_override=place_settings[0]
			group.clear()
		if at<0:continue
		var place:=tables[at].global_position
		var d2:=eye.distance_squared_to(place)
		if group.address<0:
			group.global_position=place
			for plate in group.plates:plate.mesh=orders[at]
		var count:=covers(at,int(city.clock_minutes),city.wet or city.window_spill.supply.y<.15)
		# Seat or clear a party out of shot. A rain change or the clock
		# crossing a shift must not remove a guest in a close-up.
		if group.served!=count:
			var seen:=d2<3.*3.
			if not seen and group.address>=0:
				for x in [-.78,.0,.78]:
					if camera.is_position_in_frustum(place+Vector3(x,1.,0.)):
						seen=true
						break
			if group.address<0 or not seen:
				group.seat(at,count)
				tables[at].material_override=place_settings[count]
		if group.visible:group.act(dt,seconds,d2)
