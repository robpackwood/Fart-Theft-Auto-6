extends "res://tests/footwork.gd"
# Snapshot the game's actual poses and socket attachments into the editable
# Blender scene. This is a development tool. Gameplay never reads the captures.
const WORK := "res://.build-tools/performers/"
const Wardrobe := preload("res://tests/wardrobe.gd")
const Art := preload("res://scripts/actor_art.gd")
var rig:Skeleton3D
var skin:Skin
var unit:float
var label:String
var parts:=[]
var actions:={}

func run():
	root.add_child(street)
	street.add_child(actor)
	actor.add_child(hero)
	hero.set_process(false)
	seed(123)
	for id in [1,2]:
		hero.choose_lead(id)
		hero.face.set_process(false)
		begin("player_man" if id==1 else "player_woman",hero.performer,hero.performer.surface)
		for action in ["Walk","Run"]:
			var walk:bool=action=="Walk"
			var count:=32 if walk else 16
			hero.speed=(1.35 if walk else 6.1)/Stride.SPRINT
			for k in count+1:
				hero.stride=k*TAU/count
				hero.clock=0.
				hero._pose(.0)
				hero.performer.sync()
				frame(action,Basis.IDENTITY)
		portrait(hero.face)
		accessory(hero.jersey,"Spine2","Cotton")
		for i in 2:
			var side:="Left" if i==0 else "Right"
			accessory(hero.palms[i],side+"Hand","Skin")
			accessory(hero.feet[i].get_child(0),side+"Foot","Leather")
			accessory(hero.ankle_cuffs[i],side+"Leg","Leather")
			# Sleeves and watches share the arm pivot in Godot. The shader
			# bends the wrist trim with the elbow. Preserve that split.
			accessory(hero.sleeves[i],side+"Arm","Sleeve")
		save_take()
	var stage:=Wardrobe.Stage.new()
	root.add_child(stage)
	var art:=Art.new(stage)
	for id in [5,1]:
		var resident:=Node3D.new()
		stage.add_child(resident)
		art.person(resident,Color("d47939"),id,"Central Gas City")
		var body:MeshInstance3D=resident.find_children("*","MeshInstance3D",true,false)[0]
		var skeleton:Skeleton3D=resident.find_children("*","Skeleton3D",true,false)[0]
		begin("resident_woman" if body.get_meta("cut").y else "resident_man",skeleton,body)
		var player:AnimationPlayer=resident.get_meta("animation")
		for action in ["Walk","Run"]:
			var walk:bool=action=="Walk"
			var count:=32 if walk else 16
			player.stop()
			player.play(Art.Pose.WALK if walk else Art.Pose.SPRINT)
			player.advance(.0)
			for k in count+1:
				player.seek(player.current_animation_length*k/count,true)
				frame(action,Basis(Vector3.UP,PI*.5))
		var face:MeshInstance3D=resident.find_child("Portrait",true,false)
		face.get_parent().on_skeleton_update()
		portrait(face)
		var a:=body.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var detail:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
		var types:=PackedInt32Array()
		for i in points.size():
			points[i]*=unit
			types.append(roundi(detail[i].y)-3)
		blob("coat",points.to_byte_array())
		blob("panels",types.to_byte_array())
		blob("threads",a[Mesh.ARRAY_INDEX].to_byte_array())
		blob("binds",a[Mesh.ARRAY_BONES].to_byte_array())
		blob("blendweights",a[Mesh.ARRAY_WEIGHTS].to_byte_array())
		save_take()
	street.queue_free()
	stage.queue_free()
	await process_frame
	await process_frame
	quit()

func begin(key:String,skeleton:Skeleton3D,body:MeshInstance3D):
	label=key
	rig=skeleton
	skin=body.skin
	unit=rig.global_basis.x.length()
	actions={}
	parts=[]

func frame(action:String,turn:Basis):
	if not actions.has(action):actions[action]=[]
	var pose:=[]
	for i in skin.get_bind_count():
		var t:=rig.get_bone_global_pose(rig.find_bone(skin.get_bind_name(i)))
		var axes:=turn*t.basis.orthonormalized()
		var at:=turn*t.origin*unit
		pose.append([axes.x.x,axes.y.x,axes.z.x,at.x,axes.x.y,axes.y.y,axes.z.y,at.y,axes.x.z,axes.y.z,axes.z.z,at.z])
	actions[action].append(pose)

func portrait(face:MeshInstance3D):
	accessory(face,"Head","Skin")
	accessory(face.get_node("Groom"),"Head","Hair")

func accessory(part:MeshInstance3D,bone:StringName,material:String):
	if not part.mesh:return
	var bind:=Transform3D.IDENTITY
	for i in skin.get_bind_count():
		if skin.get_bind_name(i)==bone:bind=skin.get_bind_pose(i).affine_inverse()
	var socket:=rig.global_transform*rig.get_bone_global_pose(rig.find_bone(bone))
	var to_bind:=(bind*socket.affine_inverse()*part.global_transform).scaled(Vector3.ONE*unit)
	var mesh:=part.mesh
	for surface in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(surface)
		var v:PackedVector3Array=to_bind*a[Mesh.ARRAY_VERTEX]
		var f:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		if f.is_empty():
			for i in v.size():f.append(i)
		var prefix:="socket"+str(parts.size())
		blob(prefix+".verts",v.to_byte_array())
		blob(prefix+".faces",f.to_byte_array())
		if bone=="Head":
			blob(prefix+".detail",a[Mesh.ARRAY_TEX_UV2].to_byte_array())
		if material=="Sleeve":
			blob(prefix+".panels",a[Mesh.ARRAY_TEX_UV].to_byte_array())
		parts.append([prefix,bone,material,to_bind.basis.determinant()>0.])

func blob(key:String,data:PackedByteArray):
	var file:=FileAccess.open(WORK+label+"."+key,FileAccess.WRITE)
	file.store_buffer(data)

func save_take():
	blob("take",JSON.stringify({"parts":parts,"actions":actions}).to_utf8_buffer())
	print("Recorded ",label," ",parts.size()," attachments")
