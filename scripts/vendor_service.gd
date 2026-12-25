extends "res://scripts/citizen_rig.gd".Take

# The six vendors and their aprons move between counters. Only engage
# the arm solve when the high-detail resident and counter are both near.
const APRONS:=preload("res://assets/detail/vendor_aprons.res")
const DYE:=[Color("34465b"),Color("604639"),Color("31493f"),Color("582c30"),Color("32425a"),Color("363a42")]
var counter:Node3D
var face:MeshInstance3D
var duty:=.0
var served:=.0
var hand_at:=Vector3.INF
var package:MeshInstance3D

static func variant(slot:int)->int:
	return APRONS.get_meta("staff")[slot]

func fit(person:Node3D,slot:int,box:MeshInstance3D)->void:
	package=box
	package.hide()
	package.scale=Vector3.ONE*.45
	person.add_child(package)
	name="CounterService"
	face=person.get_meta("portrait")
	var shirt:MeshInstance3D=face.outfit
	var rig:Skeleton3D=shirt.get_node(shirt.skeleton)
	var bib:=MeshInstance3D.new()
	bib.name="Apron"
	bib.mesh=APRONS.get_meta("Bib%d"%variant(slot))
	bib.skin=shirt.skin
	bib.skeleton=shirt.skeleton
	bib.transform=shirt.transform
	bib.extra_cull_margin=shirt.extra_cull_margin
	var cloth:=ShaderMaterial.new()
	cloth.shader=preload("res://scripts/vendor_apron.gdshader")
	cloth.set_shader_parameter("twill",preload("res://assets/materials/denim_fabric_diff.jpg"))
	cloth.set_shader_parameter("dye",DYE[slot])
	bib.material_override=cloth
	shirt.get_parent().add_child(bib)
	rig.add_child(self)
	person.set_meta("service",self)
	active=false

func leave()->void:
	package.hide()
	active=false
	counter=null
	served=.0
	duty=.0
	influence=.0
	hand_at=Vector3.INF
	face.listener.reset(face)

func reply(words:String,duration:float,paid:bool)->void:
	face.listener.speak(words,duration)
	if paid:
		influence=1.
		served=1.21

func work(cart:Node3D,nearby:bool,dt:float)->void:
	if counter!=cart:
		leave()
		counter=cart
		age=fposmod(cart.position.x*.537+cart.position.z*.317,5.6)
	served=maxf(.0,served-dt)
	if served<=.09:package.hide()
	if not nearby:
		package.hide()
		active=false
		influence=.0
		return
	age=fposmod(age+dt,5.6)
	active=true
	influence=minf(1.,influence+dt*4.6)
	# Periodically check the grill. The reply interrupts this glance.
	duty=smoothstep(.34,.82,age)*(1.-smoothstep(2.22,2.74,age))
	if duty>.75 and served<=.0 and not face.listener.active:
		face.listener.glance(cart.to_global(Vector3(-.114,1.34,.0)),.12)

func _process_modification_with_delta(_delta:float)->void:
	if not is_instance_valid(counter):return
	var rig:=get_skeleton()
	var lift:=smoothstep(.065,.295,served)*(1.-smoothstep(.861,1.116,served))
	var present:=smoothstep(.143,.397,served)*(1.-smoothstep(.76,1.056,served))
	var holding:=smoothstep(.0,.09,served)*(1.-smoothstep(1.113,1.21,served))
	var prep:=duty*(1.-holding)
	var nod:=present*sin((1.21-served)*TAU*1.42)
	_aim(rig,"Spine","Spine1",Vector3(.021*sin(age*1.12),1.,.065+.094*prep+.05*present))
	_aim(rig,"Head","HeadTop_End",Vector3(-.038*present,1.,.119+.18*prep+.087*nod))
	# Lift from the far edge of the worktop, then indicate the meal.
	# The elbow remains outside the rib cage across different arm lengths.
	var target:=Vector3(-.439,1.169,-.564)
	target=target.lerp(Vector3(-.417+.04*sin(5.*age),1.329+.018*cos(age*6.),-.408),prep)
	# Lift the carton behind the worktop before reaching over the grill.
	target=target.lerp(Vector3(-.447,.935,-.688),holding)
	target.y=lerpf(target.y,1.541+.012*nod,lift)
	target.x=lerpf(target.x,-.481,present)
	target.z=lerpf(target.z,-.354,present)
	var goal:=rig.to_local(counter.to_global(target))
	var shoulder:=rig.get_bone_global_pose(rig.find_bone("RightArm")).origin
	var elbow:=rig.get_bone_global_pose(rig.find_bone("RightForeArm")).origin
	var wrist:=rig.get_bone_global_pose(rig.find_bone("RightHand")).origin
	var upper:=elbow.distance_to(shoulder)
	var lower:=wrist.distance_to(elbow)
	var extent:=clampf(shoulder.distance_to(goal),absf(upper-lower)+upper*.09,(upper+lower)*.965)
	var axis:=shoulder.direction_to(goal)
	var along:=(upper*upper+extent*extent-lower*lower)/(2.*extent)
	var out:=Vector3(-.46,-1.,-.33).slide(axis).normalized()
	var bend:=out*sqrt(maxf(.0,upper*upper-along*along))+axis*along
	_aim(rig,"RightArm","RightForeArm",bend)
	_aim(rig,"RightForeArm","RightHand",axis*extent-bend)
	_aim(rig,"RightHand","RightHandIndex1",Vector3(.71-.189*holding,-.22+.109*holding,1.))
	package.visible=served>.09 and served<1.114
	if package.visible:
		var grip:=rig.get_bone_global_pose(rig.find_bone("RightHandIndex1")).origin
		package.global_position=rig.to_global(grip)+counter.global_basis*Vector3(.009,-.111,.016)
		package.rotation=Vector3(.093*sin(9.*served)*lift,-.231,.054*nod)
	hand_at=counter.to_local(rig.to_global(rig.get_bone_global_pose(rig.find_bone("RightHand")).origin))
