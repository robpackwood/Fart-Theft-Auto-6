extends "res://scripts/character_mesh.gd"

# Positive Y points toward the knuckles. Fit the same leather shell to the
# player's wrist joints and the residents' skinned hand bind poses.
const IVORY:=Color("fff1cc")
const BLACK:=Color("19182d")
const GOLD:=Color("ffd174")
const LINER:=Color("25172a")
const Tailor:=preload("res://scripts/citizen_tailor.gd")

func make(color:Color)->ArrayMesh:
	var dark:=color.darkened(.25)
	shape([[-.053,.033,.033,0],[-.051,.049,.045,0],[-.043,.056,.053,0],
		[.012,.055,.049,0],[.024,.051,.044,0],[.026,.034,.029,0]],BLACK,0)
	shape([[-.042,.056,.053,0],[-.039,.058,.055,0],[.004,.057,.052,0],
		[.006,.056,.05,0]],IVORY,1)
	for h:float in [-.036,-.028]:
		shape([[h,.0585,.0553,0],[h+.004,.0585,.0554,0]],color,1)
	# Round the striking surface over the fingers and gather the palm.
	shape([[.009,.047,.044,.001],[.019,.059,.055,.006],[.041,.073,.056,.013],
		[.057,.079,.065,.015],[.091,.084,.076,.009],[.108,.083,.075,.007],
		[.128,.078,.067,.006],[.143,.064,.054,.005],[.152,.042,.034,.004],
		[.156,.022,.017,.003],[.157,.001,.001,.003]],color,2)
	oval(Vector3(.0,.064,-.037),Vector3(.065,.046,.034),dark,0.,.0,2,22)
	oval(Vector3(.0,.055,-.062),Vector3(.046,.033,.014),LINER,0.,.0,3,18)
	curve([Vector3(.03,.018,-.018),Vector3(.068,.045,-.027),
		Vector3(.069,.07,-.044),Vector3(.046,.087,-.063),Vector3(.021,.088,-.066)],
		[.018,.029,.034,.032,.009],color,0.,2,16)
	curve([Vector3(-.078,.069,-.013),Vector3(-.061,.091,-.05),Vector3(.0,.103,-.069),
		Vector3(.053,.098,-.053),Vector3(.081,.09,-.005)],[.002,.003,.003,.003,.002],IVORY,0.,0,7)
	for k in 3:
		var y:=.042+k*.013
		var z:float=[.067,.079,.083][k]
		sweep([Vector3(-.025,y,z-.005),Vector3(.0,y+.006,z),Vector3(.025,y,z-.005)],
			[.002,.003,.002],GOLD,0.,1,7)
	var mesh:=bake()
	var leather:=ShaderMaterial.new()
	leather.shader=preload("res://scripts/club_leather.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		leather.set_shader_parameter("mitt",load("res://assets/detail/mitt.res"))
	leather.set_shader_parameter("grain",preload("res://scripts/material_grain.gd").grain())
	mesh.surface_set_material(0,leather)
	return mesh

static func _mount(parent:Node3D,shell:ArrayMesh,pose:Transform3D)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name="Glove"
	piece.mesh=shell
	parent.add_child(piece)
	piece.transform=pose
	return piece

static func dress_visitor(person:Node3D,base:Mesh,shell:ArrayMesh)->void:
	var model:Node3D=person.get_meta("actor_model")
	var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var body:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
	var cut:Vector3i=body.get_meta("cut")
	body.mesh=Tailor.new().make(base,body.skin,cut.x,cut.y==1,cut.z,true)
	var unit:=1.76/base.get_aabb().size.y
	for i in body.skin.get_bind_count():
		var bone:=body.skin.get_bind_name(i)
		if bone!=&"LeftHand" and bone!=&"RightHand":continue
		var anchor:=BoneAttachment3D.new()
		anchor.bone_name=bone
		rig.add_child(anchor)
		anchor.on_skeleton_update()
		var side:float=-1. if bone==&"LeftHand" else 1.
		var bind:=body.skin.get_bind_pose(i).basis
		var orientation:=Basis(Vector3.RIGHT,Vector3.BACK*side,Vector3.DOWN)
		var pose:=Transform3D((bind*orientation).scaled(Vector3.ONE/unit),Vector3.ZERO)
		_mount(anchor,shell,pose)

static func dress_player(hero:Node3D,shell:ArrayMesh)->Array[MeshInstance3D]:
	var pair:Array[MeshInstance3D]=[]
	for j in 2:
		var side:=1. if j==0 else -1.
		var orientation:=Basis(Vector3.RIGHT*side,Vector3.DOWN,Vector3.FORWARD)
		pair.append(_mount(hero.wrists[j],shell,Transform3D(orientation,Vector3.ZERO)))
	return pair
