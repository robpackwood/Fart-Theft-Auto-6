extends SceneTree

const Attention := preload("res://scripts/citizen_attention.gd")
const Art := preload("res://scripts/actor_art.gd")
const Tailor := preload("res://scripts/citizen_tailor.gd")
const Headwear := preload("res://scripts/citizen_headwear.gd")
var mistakes := 0
var stage := Stage.new()
var residents: Array[Node3D] = []
var art: Art

class Stage extends Node3D:
	signal rain_changed(wet:bool)
	var wet := false
	func wet_footstep_height(_point:Vector3) -> float:
		return .023

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool, label:String) -> void:
	if not ok:
		push_error("FAIL "+label)
		mistakes+=1
	else:
		print("OK ",label)

func _cut(body:MeshInstance3D) -> bool:
	var m := body.mesh as ArrayMesh
	if m.get_surface_count()!=1:return false
	var a := m.surface_get_arrays(0)
	var v:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var w:PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var ids:PackedInt32Array = a[Mesh.ARRAY_BONES]
	if w.size()!=4*v.size() || ids.size()!=w.size():return false
	var limit := body.skin.get_bind_count()
	for j in v.size():
		if not v[j].is_finite():return false
		var total := 0.
		for k in range(j*4,j*4+4):
			if ids[k]<0 || ids[k]>=limit || w[k]<0.:return false
			total+=w[k]
		if absf(total-1.)>.0001:return false
	var lods: Array = m.get("_surfaces")[0]["lods"]
	if lods.size()!=4 || lods[0]>=lods[2]:return false
	var tris := m.surface_get_array_index_len(0)/3
	var street:PackedByteArray = lods[1]
	var afar:PackedByteArray = lods[3]
	if street.size()/6>tris*.56 || afar.size()/6>tris*.27:return false
	for indices:PackedByteArray in [street,afar]:
		if indices.is_empty() || indices.size()%6!=0:return false
		for j in range(0,indices.size(),2):
			if indices.decode_u16(j)>=v.size():return false
	print("Detail levels ",body.get_meta("cut"),"   ",tris," / ",street.size()/6," / ",afar.size()/6)
	return true

func _check_rim(body:MeshInstance3D)->void:
	# Merge the split UV seam by position. Each of the forty palm edges
	# must meet a forearm triangle in the opposite direction at every LOD.
	var a:=body.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var detail:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var palm:={}
	var wrist:={}
	for i in vertices.size():
		var key:=roundi(detail[i].y)-3
		if key==Tailor.HAND_SKIN:palm[vertices[i]]=i
		if key==Tailor.BARE:wrist[vertices[i]]=i
	var remap:={}
	for p:Vector3 in palm:
		if wrist.has(p):
			remap[wrist[p]]=palm[p]
			remap[palm[p]]=palm[p]
	var lods:Array=body.mesh.get("_surfaces")[0]["lods"]
	var levels:Array=[a[Mesh.ARRAY_INDEX]]
	for blob:PackedByteArray in [lods[1],lods[3]]:
		var list:=PackedInt32Array()
		for k in range(0,blob.size(),2):list.append(blob.decode_u16(k))
		levels.append(list)
	var ok:=true
	for list:PackedInt32Array in levels:
		var edges:={}
		var joins:=0
		for j in range(0,list.size(),3):
			for k in 3:
				var x:=list[j+k]
				var y:=list[j+(k+1)%3]
				if not remap.has(x) or not remap.has(y):continue
				var key:=Vector2i(remap[x],remap[y])
				if edges.has(key):ok=false
				edges[key]=x==remap[x]
		# Simplification can introduce extra palm-only diagonals between
		# two boundary points. Count just the arm-to-palm pairs.
		for e:Vector2i in edges:
			var reverse:=Vector2i(e.y,e.x)
			if not edges.has(reverse):ok=false
			elif edges[e]!=edges[reverse]:joins+=1
		if joins!=4*Tailor.HAND.get_meta("rim").size():ok=false
	check(ok,"Both hand rims close on the Blender forearms at all three distances")

func _check_hands(body:MeshInstance3D)->void:
	var arrays:=body.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var ids:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var detail:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var arms:={}
	var hands:={}
	var tips:=0
	var mapped:=0
	for i in vertices.size():
		var id:=roundi(ids[i].y)-3
		if id==Tailor.BARE:arms[vertices[i]]=i
		if id!=Tailor.HAND_SKIN:continue
		hands[vertices[i]]=i
		if i<detail.size() and detail[i].a>.95 and detail[i].b>.18:mapped+=1
		if weights[4*i+1]>.62 and str(body.skin.get_bind_name(joints[4*i+1])).ends_with("HandIndex1"):tips+=1
	var paired:=0
	for vertex:Vector3 in arms:
		if not hands.has(vertex):continue
		var arm:int=4*arms[vertex]
		var hand:int=4*hands[vertex]
		if joints.slice(arm,arm+4)==joints.slice(hand,hand+4) and weights.slice(arm,arm+4)==weights.slice(hand,hand+4):paired+=1
	check(paired==2*Tailor.HAND.get_meta("rim").size(),"Both exposed wrists share geometry and bone weights across the join")
	check(tips>40 and mapped>1200,"Relaxed palms carry their painted detail and articulate the fingers")

func _check_footwear(garments:Dictionary)->void:
	# Compare bind-space contact points, before the shoe is lifted by
	# the stride. Both insteps and soles must survive the cheaper draws.
	var silhouettes:={}
	var grounded:=true
	var skinning:=true
	var detailed:=true
	var lods_ok:=true
	for cut:int in garments:
		var mesh:ArrayMesh=garments[cut]
		var arrays:=mesh.surface_get_arrays(0)
		var rest:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var parts:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var levels:Array=mesh.get("_surfaces")[0]["lods"]
		var height:=.0
		var laces:=0
		for foot:float in [-1.,1.]:
			var floor_y:=1.
			var toe:=-1.
			var heel:=1.
			var roll:=false
			for i in parts.size():
				if rest[i].x*foot<.02:continue
				match roundi(parts[i].y)-3:
					Tailor.OUTSOLE:
						floor_y=minf(floor_y,parts[i].x)
						toe=maxf(toe,rest[i].y)
						heel=minf(heel,rest[i].y)
						if rest[i].y>.16 and weights[4*i+1]>.8:roll=true
					Tailor.UPPER:
						height=maxf(height,parts[i].x)
					Tailor.LACE:
						laces+=1
			grounded=grounded and absf(floor_y-.001)<.0002 and toe>.187 and heel<-.095
			skinning=skinning and roll
		detailed=detailed and ((laces==0)==(cut==Tailor.Cut.BEACH))
		silhouettes[roundi(height*1000.)]=true
		for stream:PackedByteArray in [levels[1],levels[3]]:
			var upper:=false
			var sole:=false
			for i in range(0,stream.size(),6):
				var feature:=roundi(parts[stream.decode_u16(i)].y)-3
				if feature==Tailor.UPPER:upper=true
				if feature==Tailor.OUTSOLE:sole=true
				if feature in [Tailor.LACE,Tailor.EYELET]:lods_ok=false
			lods_ok=lods_ok and upper and sole
	check(grounded and skinning,"Every sole rests on the same plane and rolls with the toe bone")
	check(detailed and silhouettes.size()>=5,"Distinct high tops, boots and low shoes with slip-ons at the beach")
	check(lods_ok,"Both distance levels preserve soles and uppers while omitting raised laces and eyelets")

func _check_headwear(officer:Node3D,garments:Dictionary) -> void:
	var worker:=add_person(8,"Freight District")
	var workwear:MeshInstance3D=worker.get_meta("outfit_mesh")
	var cut:Vector3i=workwear.get_meta("cut")
	check(cut.z==Tailor.Cut.FREIGHT && _cut(workwear),"Freight crews keep their own protective gear and boots")
	garments[cut.z]=workwear.mesh
	var fits:=true
	var lods_ok:=true
	var shapes:={}
	for person:Node3D in [residents[0],residents[6],residents[4],residents[10],officer,worker]:
		var portrait:MeshInstance3D=person.get_meta("portrait")
		var cap:MeshInstance3D=portrait.listener.hat
		if not cap:
			fits=false
			continue
		var mesh:=cap.mesh as ArrayMesh
		shapes[mesh]=true
		fits=fits && mesh.get_surface_count()==1 && cap.material_override==person.get_meta("clothing")
		fits=fits && cap.position.is_equal_approx(portrait.position)
		fits=fits && cap.basis.is_equal_approx(portrait.basis*portrait.listener.hat_fit)
		var a:=mesh.surface_get_arrays(0)
		var cuts:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var radial:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			fits=fits && vertices[i].is_finite() && absf(radial[i].y)<1.5
		var levels:Array=mesh.get("_surfaces")[0]["lods"]
		if levels.size()!=4:
			lods_ok=false
			continue
		var previous:=mesh.surface_get_array_index_len(0)*2
		for indices:PackedByteArray in [levels[1],levels[3]]:
			var visible:={}
			lods_ok=lods_ok && indices.size()>0 && indices.size()<previous && indices.size()%6==0
			previous=indices.size()
			for j in range(0,indices.size(),2):
				var vertex:=indices.decode_u16(j)
				if vertex>=vertices.size():
					lods_ok=false
					continue
				visible[roundi(cuts[vertex].x)]=true
			lods_ok=lods_ok && visible.has(Headwear.CROWN)
			if person==officer:
				lods_ok=lods_ok && visible.has(Headwear.VISOR) && visible.has(Headwear.EMBLEM)
	check(fits && shapes.size()==5,"Headwear shares each cut and follows the portrait using the resident's material")
	check(lods_ok,"Two lighter hat levels preserve each crown and the police crest and peak")

func _patterns() -> void:
	var safe:=true
	var shapes:={}
	for form in 10:
		var offset:PackedVector3Array=Tailor.FORMS.get_meta("Form%d"%form)
		if offset.size()!=36*24:
			safe=false
			continue
		shapes[hash(offset)]=true
		var shift:=.0
		for i in offset.size():
			if not offset[i].is_finite() or offset[i].length()>.055:safe=false
			if (i<3*36 or i>=18*36) and offset[i].length()>.00001:safe=false
			shift=maxf(shift,offset[i].length())
		if shift<.003:safe=false
	check(safe and shapes.size()==10,"Ten different cloth solves keep the neck, shoulders and hem pinned")
	for fit in 2:
		var limits:=[]
		for build in [-2,2]:
			var skin:Skin=preload("res://scripts/performer.gd").RESIDENTS[fit].get_meta("armature")
			var suit:=Tailor.new()
			suit.make(art.residents.original,skin,build,fit==1,Tailor.Cut.FLANNEL)
			var front:=.0
			for i in suit.cuts.size():
				if roundi(suit.cuts[i].y)-3!=Tailor.TOP or absf(suit.cuts[i].x-1.04)>.055:continue
				front=maxf(front,suit.rest[i].y)
			limits.append(front)
		print("Wardrobe front depth ",fit," ",limits)
		check(limits[1]-limits[0]>.087 and limits[1]<.256,"Different builds fill the shirt below the chest")

func _check_hems(garments:Dictionary,skin:Skin) -> void:
	var drape:=true
	for cut:int in garments:
		var mesh:ArrayMesh=garments[cut]
		var arrays:=mesh.surface_get_arrays(0)
		var rest:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var parts:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var sides:={}
		for i in parts.size():
			var detail:=roundi(parts[i].y)-3
			if detail!=Tailor.TOP && detail!=Tailor.WEBBING:continue
			if parts[i].x>.927:continue
			for j in range(i*4,i*4+4):
				if weights[j]<.07:continue
				var bone:=str(skin.get_bind_name(joints[j]))
				if not bone.ends_with("UpLeg"):continue
				if cut==Tailor.Cut.DUTY || rest[i].y<.0:drape=false
				sides[bone]=true
		if cut!=Tailor.Cut.DUTY && sides.size()!=2:drape=false
	check(drape,"Lower fronts lift with a stride while coat backs and duty belts stay anchored")

func add_person(id:int, location: String) -> Node3D:
	var person:=Node3D.new()
	stage.add_child(person)
	person.rotation.y=PI
	art.person(person,Color("d47939"),id,location)
	art.residents.prepare_swimwear(person)
	residents.append(person)
	person.hide()
	return person

func _strides() -> void:
	# Measure both feet in scene space through the flat part of stance.
	# The world travel should cancel the shoe's local motion.
	var drift := 0.
	var floor_error := 0.
	var lengths:={}
	var loops := 0.
	for person in residents.slice(0,5):
		var rig:Skeleton3D=person.find_children("*","Skeleton3D",true,false)[0]
		var anim:AnimationPlayer=person.get_meta("animation")
		var pace := [Art.Gait.WALK, Art.Gait.RUN, Art.Gait.SPRINT]
		var actions := [Art.Pose.WALK, Art.Pose.RUN, Art.Pose.SPRINT]
		for a in actions.size():
			anim.stop()
			anim.play(actions[a])
			anim.advance(0.)
			var duration:=anim.current_animation_length
			var speed:float=pace[a]
			if a==0:lengths[snappedf(duration,.001)]=true
			var contact:=Art.Gait.Stride.contact_span(speed*duration*.5)*duration*.5
			for i in 2:
				var foot:=rig.find_bone("LeftFoot" if i==0 else "RightFoot")
				var anchor:=Vector3.ZERO
				for j in 14:
					var t:=duration*.5*i+contact*(.27+.022*j)
					anim.seek(t,true)
					var world:=rig.global_transform*rig.get_bone_global_pose(foot).origin
					floor_error=maxf(floor_error,absf(world.y-.061*rig.global_basis.y.length()/22.))
					world.z+=t*speed
					if j==0:anchor=world
					drift=maxf(drift,anchor.distance_to(world))
				anim.seek(0.,true)
				var first:=rig.get_bone_global_pose(foot)
				anim.seek(duration,true)
				var last:=rig.get_bone_global_pose(foot)
				loops=maxf(loops,first.origin.distance_to(last.origin)*22.)
		anim.stop()
		art.animate(person,0.)
		anim.advance(0.)
	print("Loaded mid-stance drift ",drift*1000.," mm. Vertical error ",floor_error*1000.," mm")
	check(lengths.size()==4 && loops<.0001,"Four cadences and seamless walk, run and sprint loops")
	check(drift<.003 && floor_error<.003,"Both feet stay planted during weight transfer")
	var actor:=residents[0]
	var player:AnimationPlayer=actor.get_meta("animation")
	art.animate(actor,.42,1.03)
	player.advance(.35)
	var phase:=player.current_animation_position/player.current_animation_length
	art.animate(actor,.92,4.6)
	check(player.current_animation==Art.Pose.SPRINT && absf(phase-player.current_animation_position/player.current_animation_length)<.0001,"Accelerating into a sprint preserves stride phase")
	art.animate(actor,.42,-1.1)
	check(player.speed_scale<0.,"Retreating plays the gait in reverse")
	art.animate(actor,0.)
	check(player.speed_scale==1.,"Stopping returns to natural breathing")

func _attention() -> void:
	var p:=residents[0]
	var portrait:MeshInstance3D=p.get_meta("portrait")
	var listener:Attention=portrait.listener
	Attention.now=1.
	Attention.subject=portrait.to_global(Vector3(1.,.1,.92))
	listener.speak("BOO! You broke the wind.",2.1)
	var maximum:=Vector4.ZERO
	var start:=portrait.global_basis.z.normalized()
	for i in 120:
		Attention.now+=1./60.
		listener.watch(portrait,1./60.,.0)
		var pose:Vector4=portrait.material_override.get_shader_parameter("speech")
		maximum=Vector4(maxf(maximum.x,pose.x),maxf(maximum.y,pose.y),maxf(maximum.z,pose.z),maxf(maximum.w,pose.w))
	var heading:=portrait.global_basis.z.normalized()
	print("Speech range ",maximum,"  turn ",start.angle_to(heading))
	check(maximum.x>.2 && maximum.y>.55 && maximum.z>.42 && maximum.w>.23,"Open, rounded, wide and stressed sounds move the speaker")
	check(start.angle_to(heading)>.01 && start.angle_to(heading)<.65 && listener.hat.global_basis.z.normalized().dot(heading)>.9999,"A short glance stays within reach and carries the cap")
	Attention.subject=portrait.to_global(Vector3(0.,.1,-2.))
	for i in 120:
		Attention.now+=1./60.
		listener.watch(portrait,1./60.,0.)
	check(not listener.active && listener.rotation==Vector2.ZERO && portrait.material_override.get_shader_parameter("speech")==Vector4.ZERO,"Speaker releases the last syllable and ignores people behind")
	listener.speak("Beans!",1.8)
	listener.reset(portrait)
	check(not listener.active && listener.beats.is_empty() && portrait.transform==listener.rest,"Returning to the pool stops unfinished dialogue")
	Attention.subject=Vector3.INF
	Attention.now=-1.

func run() -> void:
	root.add_child(stage)
	art=Art.new(stage)
	var garments:={}
	var fits:=true
	for i in 12:
		var person:=add_person(i,"North Gas City" if i==7 else "Central Gas City")
		var piece:MeshInstance3D=person.get_meta("outfit_mesh")
		var key:Vector3i=piece.get_meta("cut")
		if not garments.has(key.z):
			garments[key.z]=piece.mesh
			fits = _cut(piece) && fits
	_patterns()
	_strides()
	_attention()
	check(garments.size()==7 && fits,"Seven street patterns with normalized skinning and two lighter levels each")
	var first:MeshInstance3D=residents[2].get_meta("outfit_mesh")
	_check_hands(first)
	_check_rim(first)
	_check_rim(residents[1].get_meta("outfit_mesh"))
	var duplicate_person:=add_person(2,"Central Gas City")
	var copy:MeshInstance3D=duplicate_person.get_meta("outfit_mesh")
	check(copy.mesh==first.mesh && copy.skin==first.skin,"Matching cuts share their mesh and bone bindings")
	var officer:=add_person(2,"Air Police")
	var uniform:MeshInstance3D=officer.get_meta("outfit_mesh")
	var cut:Vector3i=uniform.get_meta("cut")
	check(cut.z==Tailor.Cut.DUTY && uniform.mesh!=first.mesh && _cut(uniform),"Police tailoring keeps the flannel placket clear of the badge")
	_check_hands(uniform)
	_check_headwear(officer,garments)
	garments[cut.z]=uniform.mesh
	var initial:=art.residents.builds.size()
	var stable:=true
	for person in residents:
		var piece:MeshInstance3D = person.get_meta("outfit_mesh")
		var jacket:ShaderMaterial = person.get_meta("clothing")
		var anim:AnimationPlayer = person.get_meta("animation")
		art.animate(person,.46)
		anim.advance(.34)
		var time:=anim.current_animation_position
		var old:=piece.mesh
		var type:int=jacket.get_shader_parameter("pattern")
		art.residents.seaside(person,true)
		var beach:=piece.mesh
		stable=stable && beach!=old && jacket.get_shader_parameter("pattern")==Tailor.Cut.BEACH
		if piece==first:
			check(_cut(piece),"Beach legs and arms retain valid skinning")
			garments[Tailor.Cut.BEACH]=beach
		for j in 48:
			var shore:=j%2==0
			art.residents.seaside(person,shore)
			stable=stable && piece.mesh==(beach if shore else old) && piece.get_active_material(0)==jacket
		stable=stable && time==anim.current_animation_position && jacket.get_shader_parameter("pattern")==type
	check(stable && art.residents.builds.size()==initial,"Shore changes reuse garments and preserve gait, material and outfit")
	_check_footwear(garments)
	_check_hems(garments,first.skin)
	if DisplayServer.get_name()!="headless":await render(first)
	stage.queue_free()
	await process_frame
	await process_frame
	if mistakes==0:print("PASS wardrobe")
	quit(1 if mistakes else 0)

func _pressure(body:MeshInstance3D)->void:
	var field:Texture2DArray=body.get_active_material(0).get_shader_parameter("fold_field")
	if field==null or field.get_layers()!=3:
		check(false,"Sleeve, knee and jacket have three pressure maps")
		return
	var balanced:=true
	var layers:={}
	for i in field.get_layers():
		var panel:=field.get_layer_data(i)
		if panel.get_mipmap_count()<8:balanced=false
		var mean:=Vector2.ZERO
		var slope:=.0
		var count:=0
		for x in range(0,panel.get_width(),7):
			for y in range(0,panel.get_height(),7):
				var c:=panel.get_pixel(x,y)
				var n:=Vector2(c.r-.5,c.g-.5)
				if n.length()>.481:balanced=false
				mean+=n
				slope+=n.length()
				count+=1
		print("Lapped cloth ",i," slope ",slope/count," residual ",mean/count)
		if (mean/count).length()>.026 or slope/count<.045 or slope/count>.28:balanced=false
		layers[hash(panel.get_data())]=true
	check(balanced and layers.size()==3,"Three independently filtered folds have bounded slopes and keep the distant fabric flat")

func render(body:MeshInstance3D) -> void:
	_pressure(body)
	root.mode=Window.MODE_WINDOWED
	root.use_occlusion_culling=false
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.mesh_lod_threshold=1.
	var lens:=Camera3D.new()
	lens.fov=60.
	lens.cull_mask=8
	lens.environment=Environment.new()
	lens.environment.background_mode=Environment.BG_COLOR
	lens.environment.background_color=Color.BLACK
	lens.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color=Color.WHITE
	stage.add_child(lens)
	lens.make_current()
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-38,-27,0)
	stage.add_child(sun)
	body.layers=8
	residents[2].show()
	var anim:AnimationPlayer=residents[2].get_meta("animation")
	anim.pause()
	var levels:={}
	for distance:float in [1.,1.5,2.,2.75,4.,6.,9.,13.,18.,24.,36.,48.]:
		lens.position=Vector3(0,1.,distance)
		for i in 3:await RenderingServer.frame_post_draw
		if distance==1.5:
			# A failed Metal pipeline can still submit every triangle.
			# Only the skinned body is on layer 8, against a black clear.
			var shot:=root.get_texture().get_image()
			shot.resize(80,45,Image.INTERPOLATE_BILINEAR)
			var lit:=0
			var dyed:=0
			for y in 45:
				for x in 80:
					var c:=shot.get_pixel(x,y)
					if c.v>.14:lit+=1
					if c.r>c.b+.047 and c.r>c.g+.015:dyed+=1
			print("Lit and dyed pixels ",[lit,dyed])
			check(lit>100 and dyed>25,"The clothing shader draws the dyed garment in colour")
		var count:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("Body at ",distance,"m: ",count," triangles")
		levels[count]=true
	check(levels.size()==3 && not levels.has(0),"All three detail levels draw on an animated character")
	body.layers=1
	var portrait:MeshInstance3D=residents[0].get_meta("portrait")
	var cap:MeshInstance3D=portrait.listener.hat
	cap.layers=8
	residents[0].show()
	levels.clear()
	for distance:float in [1.,2.,3.,4.,6.,8.,10.,14.,24.,48.]:
		lens.position=Vector3(0,1.63,distance)
		for i in 3:await RenderingServer.frame_post_draw
		var count:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("Hat at ",distance,"m: ",count," triangles")
		levels[count]=true
	check(levels.size()==3 && not levels.has(0),"Headwear switches detail while attached to the animated head")
