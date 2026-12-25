extends RefCounted

const Service:=preload("res://scripts/vendor_service.gd")
const Cart:=preload("res://scripts/dog_cart.gd")
const KITCHEN:=preload("res://assets/detail/pushcart.res")
const PAINT:=[Color("ac3527"),Color("226681"),Color("236355"),Color("b17122"),Color("712f44")]
const PRICE:=4
const JUICE:=60
# Prepare the vendor outside the last visible pixel. At most six stands
# fit in a 78 m circle, including the tight cluster downtown.
const CLERK_DRAW:=68.
const CLERK_ASSIGN:=73.
const CLERK_RELEASE:=78.
const STANDS:=[
	["FRANK & BEANS","Hot dog"],["BUN INTENDED","Pork bun"],["HOLY GUAC","Nachos"],
	["KERNEL PANIC","Popcorn"],["SPUD SPLITTER","Baked potato"],["KNOT AGAIN","Pretzel"],
	["GIVE PEAS A CHANCE","Falafel"],["DEEP DISH DUTY","Pizza slice"],["CAUGHT WIND","Shrimp roll"],
	["ON A STICK","Kebab"],["WRAP SHEET","Gyro"],["EAR PRESSURE","Street corn"],
	["AFTERSHOCK","Jerk wings"],["SOME LIKE IT HOT","Samosa"],["THE BIG DIP","Churros"],
	["FOLD MY BEER","Pierogi"],["FULL STEAM","Dumplings"],["LET IT ROLL","Sushi"],
	["BREAKFAST BLAST","Egg muffin"],["CHICK PLEASE","Hummus"],["RING OF FIRE","Onion rings"],
	["THE CRUNCH LINE","Plantain chips"],["WAFFLE LOT","Waffle"],["BEAN MACHINE","Rice bowl"],
	["MELTDOWN","Grilled cheese"]
]
const CALLS:=[
	"Keep the receipt. You’ll be reliving this all afternoon.",
	"One with everything. Including consequences.",
	"No extras. I can see you brought your own gas.",
	"If you hear a toot before the first bite, that one’s mine.",
	"You want a bag with that? For the ride home.",
	"Hold the ketchup. You won’t be holding much else."
]
# Search either sidewalk at a junction for a cart, clerk and customer.
const CORNERS:=[
	Vector2i(-1,1),Vector2i(1,-1),Vector2i(-3,-2),Vector2i(2,2),Vector2i(3,-3),
	Vector2i(0,-4),Vector2i(-2,3),Vector2i(-4,1),Vector2i(4,0),Vector2i(0,4),
	Vector2i(7,5),Vector2i(-7,1),Vector2i(3,-9),Vector2i(-1,11),Vector2i(-1,17),
	Vector2i(-5,19),Vector2i(9,19),Vector2i(17,17),Vector2i(3,-19),Vector2i(-5,-21),
	Vector2i(-29,3),Vector2i(-31,-5),Vector2i(1,-13),Vector2i(11,-9),Vector2i(27,13)
]
var places:Array[Dictionary]=[]
var staff:Array[Node3D]=[]
var carton:MeshInstance3D
var counter:Dictionary={}
var shoulder:=.0
var remaining:=.0
var service_age:=.0
var served:=0
var answer:=""

func _clear(city:Node3D,point:Vector3,normal:Vector3)->bool:
	var across:=normal.cross(Vector3.UP)
	for along in [-1.07,-.561,.0,.41,.98,1.62]:
		var p:Vector3=point+normal*along
		if city.island.Relief.ground(p)>.005 or not city.clear_at(p,.48):return false
		if absf(along)<.72:
			for s in [-.618,.618]:
				if not city.clear_at(p+across*s,.329):return false
	for shop:Dictionary in city.shops_open:
		if shop.step.distance_squared_to(point)<12.:return false
	return true

func _spot(city:Node3D,crossing:Vector2i,index:int)->Dictionary:
	var middle:=Vector3(crossing.x*23.,0,crossing.y*23.)
	for turn in 4:
		var theta:float=posmod(turn+index,4)*PI*.5
		var out:=Vector3.RIGHT.rotated(Vector3.UP,theta).round()
		var side:=out.cross(Vector3.UP)
		for k in [-1.,1.]:
			for length_m in [7.29,9.669,14.669]:
				var point:Vector3=middle+side*5.42*k+out*length_m
				if maxf(absf(point.x),absf(point.z))>115.:
					var site:=Vector2(point.x,point.z)
					# A curved avenue can cross what looks like a grid sidewalk.
					# Leave the whole carriageway clear, including the customer.
					if city.island.inland(site)<77. or city.island.Avenues.distance_to_road(site)<6.6:continue
				if not _clear(city,point,out):continue
				return {"at":point,"out":out,"side":k,"step":point+out*1.528,"title":STANDS[index][0],"item":STANDS[index][1],"person":null,"evacuate":.0}
	return {}

func build(g:Node3D)->void:
	var city:Node3D=g.city
	var part:=Cart.new()
	var model:ArrayMesh=KITCHEN.get_meta("Pushcart")
	var meals:Dictionary=KITCHEN.get_meta("specials")
	var finishes:Array[ShaderMaterial]=[]
	for color:Color in PAINT:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scripts/pushcart.gdshader")
		mat.set_shader_parameter("pigment",color)
		mat.set_shader_parameter("brushed",preload("res://assets/detail/brightwork.res"))
		mat.set_shader_parameter("canvas",preload("res://assets/materials/rough_linen_diff.jpg"))
		finishes.append(mat)
	var root:=Node3D.new()
	root.name="DogsOnTheGo"
	city.add_child(root)
	for index in CORNERS.size():
		var place:=_spot(city,CORNERS[index],index)
		if place.is_empty():continue
		var out:Vector3=place.out
		var prop:=MeshInstance3D.new()
		prop.name="QuickBite"+str(index)
		prop.mesh=model
		prop.material_override=finishes[index%finishes.size()]
		prop.visibility_range_end=176.
		prop.position=place.at
		prop.position.y=.139 if maxf(absf(prop.position.x),absf(prop.position.z))<=115. else .036
		prop.rotation.y=atan2(out.x,out.z)
		root.add_child(prop)
		place.cart=prop
		place.id=places.size()
		place.body=city.street_objects.register(prop,&"dog_cart",&"metal",66.,.32,Vector3(1.736,2.98,.995))
		city.obstacle(prop,Vector3.ZERO,Vector2(1.558,.824),place.body)
		city.register_camera_prop(prop,Vector3.UP*.623,Vector3(1.62,1.243,.887),place.body)
		part._sign(prop,place.title,Vector3(.0,1.963,.323),.193,1.211,Cart.CHALK)
		part._sign(prop,place.item.to_upper(),Vector3(0,.791,.437),.184,1.,Cart.MUSTARD)
		part._sign(prop,"$%d    •    +%d GAS"%[PRICE,JUICE],Vector3(0,.589,.437),.124,1.,Cart.CHALK)
		for label:Label3D in prop.get_children():city.lettering.mount(label,55.)
		# Keep the food on the cart when a vehicle hits it. Key the
		# display by menu name so reordering corners never swaps meals.
		var dish:=MeshInstance3D.new()
		dish.name="Special"
		dish.mesh=meals[place.item]
		dish.material_override=prop.material_override
		dish.visibility_range_end=61.
		prop.add_child(dish)
		places.append(place)

func _clerk(g:Node3D)->Node3D:
	for person in staff:
		if not person.visible:return person
	if staff.size()>=6:return null
	var person:=Node3D.new()
	person.name="DogVendor"+str(staff.size())
	g.add_child(person)
	var dye:Color=[Color("d4c8ad"),Color("c9c5b7"),Color("abb9b8")][staff.size()%3]
	var variant:=Service.variant(staff.size())
	g.art.person(person,dye,variant,"Street kitchen")
	if not carton:
		carton=preload("res://scripts/takeout.gd").new().carton(false)
		Service.new().fit(person,staff.size(),carton)
	else:
		Service.new().fit(person,staff.size(),carton.duplicate())
	g.art.contact_shadow(person,Vector2(.46,.43))
	g.art.street_performer(person,variant,CLERK_DRAW)
	staff.append(person)
	return person

func _staff(g:Node3D,place:Dictionary,distance2:float,dt:float)->void:
	var clerk:Node3D=place.person
	var out:Vector3=place.out
	if clerk and (distance2>CLERK_RELEASE*CLERK_RELEASE or place.evacuate>1.51):
		clerk.get_meta("service").leave()
		clerk.hide()
		place.person=null
		clerk=null
	if place.body.displaced:
		if g.destination_map.destination==place.step and g.destination_map.destination_name==place.title:
			g.destination_map._set_pin("",Vector3.INF)
		if clerk:
			if place.evacuate<=.0:clerk.get_meta("service").leave()
			place.evacuate+=dt
			var away:=out.cross(Vector3.UP)
			clerk.rotation.y=atan2(-away.x,-away.z)
			var step:=away*dt*4.2
			if g.city.clear_at(clerk.position+step,.27):clerk.position+=step
			g.art.animate(clerk,.93)
		return
	if distance2>CLERK_ASSIGN*CLERK_ASSIGN:return
	if not clerk:
		clerk=_clerk(g)
		if not clerk:return
		place.person=clerk
		place.evacuate=.0
		clerk.position=place.cart.position-out*.831+out.cross(Vector3.UP)*.18
		# Downtown actors already rise with the sidewalk in art.animate().
		# Only the island counters need their raised base carried explicitly.
		if g.city.wet_footstep_height(clerk.position)>.023:clerk.position.y=0.
		clerk.rotation.y=atan2(-out.x,-out.z)
		g.art.animate(clerk,0.)
		clerk.show()
	clerk.get_meta("service").work(place.cart,distance2<24.*24.,dt)

func update(g:Node3D,dt:float)->void:
	remaining=maxf(.0,remaining-dt)
	service_age=maxf(.0,service_age-dt)
	counter={}
	if not g.campaign.live:return
	var p:Vector3=g.current_car.position if g.current_car else g.player.position
	# Stream to the lens, including when the driver looks back. After a
	# teleport the previous frame's camera has not caught up yet.
	var eye:Vector3=g.camera.global_position
	if eye.distance_squared_to(p)>32.*32.:eye=p
	for place in places:
		var off:Vector3=p-place.at
		var d:=off.length_squared()
		var view_distance:=eye.distance_squared_to(place.at)
		if view_distance>CLERK_RELEASE*CLERK_RELEASE and not place.person:continue
		_staff(g,place,view_distance,dt)
		if g.current_car or d>5.575 or place.body.displaced or off.dot(place.out)<-.465:continue
		if g.jump_time<=.0 and not g.lunch.active and not g.campaign.race.active:counter=place
	# Frame the counter from the street side of the sidewalk, but only
	# when looking directly towards it with the default walking camera.
	var looking:=.0
	if not counter.is_empty():
		var aim:=Vector3.BACK.rotated(Vector3.UP,g.view_yaw)
		looking=smoothstep(.61,.96,aim.dot(counter.out))*float(counter.side)
	shoulder=lerpf(shoulder,looking,1.-exp(-dt*9.87))

func prompt(pad:bool)->String:
	if remaining>.0:return answer
	if counter.is_empty():return ""
	return ("%s    •    %s   %s   $%d    /    +%d gas"%[counter.title,"[X]" if pad else "[Q]",counter.item,PRICE,JUICE])

func order(g:Node3D)->bool:
	if counter.is_empty() or g.current_car or not g.campaign.live:return false
	if counter.body.displaced or g.player.position.distance_squared_to(counter.at)>5.6:return false
	if service_age>.0:return true
	remaining=2.36
	service_age=.51
	var paid:=false
	if g.gas>=99.99:
		g.sound.cue(false)
		answer="Full tank. Come back when you’re running on fumes."
	elif not g.wallet.order(PRICE,0,counter.item):
		g.sound.cue(false)
		answer="That costs $%d. Take a job on your phone."%PRICE if g.wallet.error=="" else "Couldn’t save. No charge."
	else:
		g.gas=minf(100.,g.gas+JUICE)
		g.sound.refill()
		answer=CALLS[(counter.id+served)%CALLS.size()]
		served+=1
		paid=true
		g.update_hud()
	if counter.person:counter.person.get_meta("service").reply(answer,remaining,paid)
	return true
