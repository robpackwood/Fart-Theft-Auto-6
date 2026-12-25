extends SceneTree
const Portrait := preload("res://scripts/portrait.gd")
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		failed=true
		push_error("FAIL "+label)
	else:
		print("OK ",label)

func measurements(anchor: Node3D) -> void:
	var shapes := {}
	var tones := {}
	var repeatable := true
	var matching := true
	var meshes := {}
	var beards:={}
	var mature:={}
	var grey:=0
	var young:=0
	var bounded:=true
	for id in range(120):
		var jacket := ShaderMaterial.new()
		jacket.shader=preload("res://scripts/clothing.gdshader")
		var walker := Portrait.new()
		walker.attach(anchor,jacket,id,-1)
		var passenger := Portrait.new()
		passenger.attach(anchor,null,id,-1)
		var label:String=Portrait.CAST[posmod(id,Portrait.CAST.size())]
		var fit:Vector2=walker.finish.get_shader_parameter("socket_offset")
		if fit!=Portrait.EYE_FIT[label]*.001:matching=false
		if label=="sailor" and walker.finish.get_shader_parameter("coiled")!=(id%2==0):matching=false
		var shape: Vector4 = walker.finish.get_shader_parameter("structure")
		shapes[shape]=true
		tones[walker.complexion]=true
		meshes[walker.mesh.resource_path]=true
		if walker.finish.get_shader_parameter("beard_shape")!=null:
			beards[walker.finish.get_shader_parameter("beard_shape")]=true
		var fit_years:float=walker.finish.get_shader_parameter("years_fit")
		var age:float=walker.finish.get_shader_parameter("age")
		if fit_years>.28:mature[label]=true
		if walker.finish.get_shader_parameter("silver")>.5:grey+=1
		if age<.35 and fit_years==.0:young+=1
		if fit_years<.0 or fit_years>1.-Portrait.Features.BASE[label]:bounded=false
		for key in ["years_fit","structure","features","nuance","skin_gain","resident_tone","mouth_height","socket_offset","brow_density","beard_shape","beard_length","recession","cut_lift","age","stubble","freckles","silver","dye","iris_tone","coiled"]:
			if passenger.finish.get_shader_parameter(key)!=walker.finish.get_shader_parameter(key):
				repeatable=false
		if walker.mesh!=passenger.mesh or walker.complexion!=passenger.complexion or (
			walker.complexion!=jacket.get_shader_parameter("complexion")):
			matching=false
		# Keep one reference to each base and atlas until the sample ends.
		if id>=24:walker.free()
		passenger.free()
	print("Later life changes ",mature.keys()," silver ",grey," younger ",young)
	check(mature.size()>=7 and bounded,"Old and young adult fits respect the original mesh proportions")
	check(grey>=10 and grey<44 and young>40,"Hair silvering and unchanged younger cuts both occur across the city")
	check(beards.size()==5,"All beard styles occur within the first 120 residents")
	check(shapes.size()==120 and tones.size()>40 and meshes.size()==11,"Individual faces reuse the eleven pedestrian base meshes")
	check(repeatable and matching,"A given person keeps the same complexion and proportions on foot or in a cabin")

func check_transport(shell:ArrayMesh, actor:String) -> void:
	var data:=shell.surface_get_arrays(0)
	var part:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var shade:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM1]
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var contact:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM0]
	var roots:=0
	var thin:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM2]
	var poses:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM3]
	if poses.size()!=4*part.size():
		check(false,actor+" missing expression normals")
		return
	var changes:=[0,0,0]
	var recessed:=0
	var raised:=0
	var count:=0
	var shadowed:=0
	var translucent:=0
	var clear:=0
	for i in part.size():
		if roundi(part[i].x)!=0:continue
		var cavity:=contact[4*i+3]
		if not (cavity>.0 and cavity<=1.001):
			check(false,actor+" invalid skin visibility")
			return
		if points[i].y>.145 and cavity<.91:roots+=1
		for channel in 3:
			var code:=poses[4*i+channel]
			if code<1. or code>16777215. or floorf(code)!=code:
				check(false,actor+" invalid expression normal")
				return
			if int(code)!=0x808080:changes[channel]+=1
		if poses[4*i+3]>.05:recessed+=1
		if poses[4*i+3]<-.05:raised+=1
		var a:=shade[4*i+3]
		var t:=thin[4*i+3]
		if not (a>=0. and a<=1. and t>=0. and t<=1.):
			check(false,actor+" invalid skin bake")
			return
		count+=1
		if a>.24:shadowed+=1
		if a<.01:clear+=1
		if t>.25:translucent+=1
	check(count>25000 and shadowed>500 and translucent>500 and clear>500,
		actor+" preserves the baked contact shadows and tissue thickness")
	check(changes.min()>100 and recessed>100 and raised>100,
		actor+" preserves blink, smile and jaw normals and signed skin curvature")

	check(roots>1000,actor+" hair filters the light reaching the scalp")
	check_neck(data,actor)

func check_fringe(groom:ArrayMesh,actor:String)->void:
	var data:=groom.surface_get_arrays(0)
	var p:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var axes:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM0]
	var count:=0
	var sides:=Vector2i.ZERO
	var invalid:=0
	for i in p.size():
		if tags[i].x!=8. or axes[i*4+3]!=3.:continue
		var tangent:=Vector3(axes[i*4],axes[i*4+1],axes[i*4+2])
		if not p[i].is_finite() or not tangent.is_normalized():invalid+=1
		if count%14==0:
			if i+13>=p.size():
				invalid+=1
				break
			var width:=p[i].distance_to(p[i+1])
			var tip:=p[i+12].distance_to(p[i+13])
			if width>.00083 or width<.00021 or tip<=.0 or tip>.06*width:invalid+=1
			sides[int(p[i].x>.0)]+=1
		count+=1
	check(count>=7700 and count%14==0 and sides.x>120 and sides.y>120 and invalid==0,
		actor+" tapered strands with comb tangents at both temples")

func check_neck(data:Array,actor:String)->void:
	# Both sides of the neck should curve outwards between the shirt
	# and the jaw. Test the triangles in the actual packed surface.
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var speech:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM2]
	var checked:=Vector2i.ZERO
	var folds:=0
	for i in range(0,indices.size(),3):
		var a:=indices[i]
		if tags[a].x>.5 or points[a].y>.035 or points[a].y<-.071:continue
		var b:=indices[i+1]
		var c:=indices[i+2]
		var va:=points[a]
		var vb:=points[b]
		var vc:=points[c]
		for pose in 2:
			if pose:
				va+=Vector3(speech[a*4],speech[a*4+1],speech[a*4+2])
				vb+=Vector3(speech[b*4],speech[b*4+1],speech[b*4+2])
				vc+=Vector3(speech[c*4],speech[c*4+1],speech[c*4+2])
			var centre:=(va+vb+vc)/3.
			if absf(centre.x)<=.031 or absf(centre.z)>=.037 or centre.y<=-.043 or centre.y>=.012:continue
			checked[int(centre.x>.0)]+=1
			if (vc-va).cross(vb-va).x*signf(centre.x)<-1.e-8:folds+=1
	check(checked.x>200 and checked.y>200 and folds==0,
		actor+" continuous left and right neck surfaces at rest and in speech (%d folds)"%folds)

func check_strand_light(mesh:ArrayMesh,label:String)->void:
	var data:=mesh.surface_get_arrays(0)
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var light:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM1]
	var total:=0
	var dark:=0
	var exposed:=0
	var directed:=0
	var valid:=true
	for i in tags.size():
		if tags[i].x not in [3.,8.,9.]:continue
		var moment:=Vector3(light[4*i],light[4*i+1],light[4*i+2])
		var mean:=light[4*i+3]
		total+=1
		if mean<.25:dark+=1
		if mean>.60:exposed+=1
		if moment.length()>.08:directed+=1
		valid=valid and moment.is_finite() and mean>.08 and mean<=1. and moment.length()<=mean+.006
	check(valid and total>19000 and dark>.025*total and exposed>.025*total and directed>.25*total,
		"%s light transfer, %d shaded and %d exposed of %d samples (%d directional)"%[label,dark,exposed,total,directed])

func check_part(mesh:ArrayMesh,fine:bool)->void:
	var data:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var comb:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM0]
	var occupied:={}
	var banks:=Vector2i.ZERO
	var valid:=true
	for i in points.size():
		if tags[i].x!=(9. if fine else 3.) or comb[4*i+3]!=.9375:continue
		var axis:=Vector3(comb[4*i],comb[4*i+1],comb[4*i+2])
		var d:=(points[i]-Vector3(0.,.127,.007))/Vector3(.079,.106,.105)
		if not d.is_finite() or not axis.is_normalized() or d.y<.16:valid=false
		var a:=atan2(-d.x,d.y)
		var u:=atan2(d.z,Vector2(d.x,d.y).length())
		if u>-.56 and u<.44 and a>.23 and a<.78:
			occupied[Vector2i(int((a-.23)*16.),int((u+.56)*18.))]=true
			banks[int(axis.x>.0)]+=1
	print("Side comb ",fine," bins ",occupied.size()," directions ",banks)
	check(valid and occupied.size()>130 and mini(banks.x,banks.y)>650,"Both banks of the part cover the upper temple on "+("fine strands" if fine else "the main head"))

func check_brows(head:ArrayMesh,label:String)->void:
	var data:=head.surface_get_arrays(0)
	var p:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var tag:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var lift:PackedFloat32Array=data[Mesh.ARRAY_CUSTOM2]
	var roots:=Vector2i.ZERO
	var animated:=Vector2i.ZERO
	var valid:=true
	for i in p.size()-7:
		if tag[i].x!=2. or uv[i]!=Vector2.ZERO:continue
		var side:=int(p[i].x>0.)
		roots[side]+=1
		var width:=p[i+1].distance_to(p[i])
		var tip:=p[i+7].distance_to(p[i+6])
		valid=valid and width<.00023 and width>.000056 and tip<width*.14
		valid=valid and p[i].y>.115 and p[i].y<.141 and tag[i+7]==tag[i]
		if lift[i*4+1]>.0005: animated[side]+=1
	check(valid and roots.x+roots.y==789 and absi(roots.x-roots.y)==1,
		label+" has paired, tapered brows with submillimetre roots")
	check(animated.x>300 and animated.y>300,label+" lifts the brow with the forehead "+str(animated))

func _initialize() -> void:
	for name in ["finger","singer","finger_groom","singer_groom"]:
		check_strand_light(load("res://assets/portraits/"+name+".res"),name)
	check_part(preload("res://assets/portraits/finger.res"),false)
	check_part(preload("res://assets/portraits/finger_groom.res"),true)
	check_brows(preload("res://assets/portraits/finger.res"),"finger")
	check_brows(preload("res://assets/portraits/singer.res"),"singer")
	check_transport(preload("res://assets/portraits/finger.res"),"finger")
	var actors := {}
	var styles := {}
	var anchor := Node3D.new()
	for id in range(-1,Portrait.CAST.size()):
		var actor := "lead" if id == -1 else String(Portrait.CAST[id])
		if actors.has(actor):
			continue
		actors[actor]=true
		var face := Portrait.new()
		face.attach(anchor,null,id,-1)
		var shell := face.mesh as ArrayMesh
		check_transport(shell,actor)
		var fine := face.get_node("Groom") as MeshInstance3D
		styles[shell.get_meta("hair")]=true
		check(shell.resource_path.ends_with("/"+actor+".res") and shell.get_aabb().size.y<.5
			and shell.get_aabb().size.y>.26 and shell.get_surface_count()==1,actor+" scale and binding")
		check(fine.material_override==face.finish and fine.visibility_range_end<7.0
			and fine.mesh.surface_get_array_len(0)>500,actor+" close hair and culling")
		var maps_ok := true
		for slot in ["skin_map","skin_normal","skin_specular","complexion_detail","irises","enamel","epidermis","fibers","whiskers"]:
			var map := face.finish.get_shader_parameter(slot) as Texture2D
			var h := 2048 if slot.begins_with("skin") or slot=="complexion_detail" else (1024 if slot in ["fibers","epidermis","whiskers"] else 128)
			maps_ok = maps_ok and map!=null and map.get_height()>=h
		check(maps_ok,actor+" material maps")
		var arr := shell.surface_get_arrays(0)
		var count := shell.surface_get_array_len(0)
		var expressive := true
		for slot in 3:
			var offsets:PackedFloat32Array=arr[Mesh.ARRAY_CUSTOM0+slot]
			var active := false
			if offsets.size()==count*4:
				for i in range(1,offsets.size(),4):
					if absf(offsets[i])>.00045:
						active=true
						break
			expressive=expressive and active
		check(expressive,actor+" blink, smile and jaw shapes")
		var style:String=shell.get_meta("hair")
		if actor in ["clerk","sailor","mayor","reporter","coach","baker"]:
			check_fringe(fine.mesh,actor)
		if style in ["short02","short03","short04","afro01","ponytail01"]:
			var features: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
			var roots := 0
			var interior := 0
			for data in features:
				if roundi(data.x)==3:
					if data.y<.0001:roots+=1
					if data.y>.012:interior+=1
			var hairs: PackedVector2Array = fine.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			var tips := 0
			for data in hairs:
				if roundi(data.x)==8:tips+=1
			var band:=0
			var shaded:=0
			for f in features:
				if roundi(f.x)==10:band+=1
				if roundi(f.x)==0 and f.y>.025:shaded+=1
			check(roots>40 and interior>200 and tips>1000 and shaded>140,
				actor+" follows the fitted hairline with a shell and tapered strands")
			if style in ["short02","short03"]:
				check(face.finish.get_shader_parameter("bangs")==true,actor+" animated fringe")
			if style=="ponytail01":
				check(band>100 and face.finish.get_shader_parameter("tied")==true,actor+" swept tie and band")
			if actor in ["dancer","driver"]:
				var curls:Texture2D=face.finish.get_shader_parameter("ringlets")
				check(curls!=null and curls.get_width()==512 and face.finish.get_shader_parameter("coiled")==true,
					actor+" keeps the small curved fibres when the close groom retires")
		if style=="long01":
			var parts:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
			var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			var combed:PackedFloat32Array=arr[Mesh.ARRAY_CUSTOM0]
			var swept:=0
			var trailing:=0
			var wisps:=0
			for k in parts.size():
				if roundi(parts[k].x)!=3:continue
				var tangent:=Vector3(combed[4*k],combed[4*k+1],combed[4*k+2])
				if absf(tangent.length()-1.)<.001:swept+=1
				if points[k].y<-.117 and points[k].z<-.112:trailing+=1
			var hair:PackedVector2Array=fine.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			for region in hair:
				if roundi(region.x)==8:wisps+=1
			check(swept>8500 and trailing>100 and wisps>2000,"Long cut follows the part and sweeps behind both shoulders")
		if style=="short04":
			check(face.finish.get_shader_parameter("fade_cut")==true,actor+" tapers into scalp")
		check(face.flowing==(style in ["long01","ponytail01"]),actor+" hair movement follows cut")
		if face.flowing:
			var original:=Portrait.breeze
			var pose:=Transform3D.IDENTITY
			Portrait.breeze=Vector3.RIGHT
			for i in 80:face.comb_motion(pose,1./60.)
			var wind:Vector3=face.finish.get_shader_parameter("trailing")
			check(wind.x>.014 and wind.length()<.02,actor+" breeze moves hair a few millimetres at a time")
			Portrait.breeze=Vector3.ZERO
			for i in 30:
				pose.origin.x+=.06
				face.comb_motion(pose,1./60.)
			check(face.bend.x<-.020 and face.bend.length()<=.03001,actor+" hair trails a moving head within its limit")
			for i in 95:face.comb_motion(pose,1./60.)
			check(face.bend.length()<.0001,actor+" hair comes to rest")
			pose.origin.x+=8.
			face.comb_motion(pose,1./60.)
			check(face.bend.length()<.0001,actor+" hair stays still through a teleport")
			Portrait.breeze=original
		face.free()
	measurements(anchor)
	anchor.free()
	check(actors.size()==12 and styles.size()==7,"full cast and hair variety")
	if not failed:
		print("PASS portraits")
	quit(1 if failed else 0)
