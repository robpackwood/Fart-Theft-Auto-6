extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")

# Vehicles already exist when the New Game menu chooses a lead. Exercise
# a single cached cabin through two changes without recreating the car.
const Driver:=preload("res://tests/test_driver.gd")
const Riders:=preload("res://scripts/rider_clothes.gd")
var g:Driver
var errors:=0

func _initialize():call_deferred("run")

func check(ok:bool,what:String)->void:
	if ok:
		print("OK ",what)
	else:
		errors+=1
		push_error("FAIL "+what)

func anatomy(shell:ArrayMesh)->void:
	var buffers:=shell.surface_get_arrays(0)
	var length:=shell.surface_get_array_len(0)
	check(length>65535 and shell.surface_get_array_index_len(0)>length*4,
		"Close-up surface keeps its dense indexed geometry")
	for field in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2]:
		check(buffers[field].size()==length*4,"Expression follows the complete skin surface")
	var labels:PackedVector2Array=buffers[Mesh.ARRAY_TEX_UV2]
	var fitted:PackedColorArray=buffers[Mesh.ARRAY_COLOR]
	var points:PackedVector3Array=buffers[Mesh.ARRAY_VERTEX]
	var right_panel:=shell.resource_path.ends_with("/singer.res")
	var samples:=0
	var registered:=fitted.size()==length
	for i in fitted.size():
		var p:=points[i]
		if roundi(labels[i].x)!=0 or p.z<.085 or absf(p.x)>.043 or p.y<.029 or p.y>.149:continue
		var uv:=fitted[i]
		var u:=uv.r+uv.b/255.
		var v:=uv.g+uv.a/255.
		if (u>.5)!=right_panel or v<.2 or v>.9:registered=false
		samples+=1
	check(registered and samples>1000,"Fitted face coordinates stay within the matching portrait")
	var motion:PackedFloat32Array=buffers[Mesh.ARRAY_CUSTOM2]
	var count:={}
	var locked:=true
	var moves:=true
	for i in labels.size():
		if roundi(labels[i].x)!=5:continue
		var id:=roundi(labels[i].y)
		count[id]=count.get(id,0)+1
		var y:=motion[i*4+1]
		if id==1 and absf(y)>.00001:locked=false
		if id in [2,4] and y>-.008:moves=false
	check(count.size()==4 and locked and moves and count.get(4,0)>80,
		"Upper incisors stay fixed while the lower arch and tongue move")

func cuffs(shell:ArrayMesh,tee:MeshInstance3D)->void:
	var a:=shell.surface_get_arrays(0)
	var style:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var skin:={}
	var hands:=0
	var left:=0
	var right:=0
	for k in points.size():
		if roundi(style[k].x)==Riders.SKIN:skin[points[k]]=is_equal_approx(style[k].y,1.)
	for k in points.size():
		if roundi(style[k].x)!=Riders.PALM:continue
		hands+=1
		if not skin.get(points[k],false):continue
		if points[k].x<0.:left+=1
		else:right+=1
	check(hands>2400 and left==40 and right==40,
		"Both wrist rings and the gripping hands share all vertices and steering weights")
	# Probe the whole width of the belt over the chest against the actual
	# fitted mesh, including its seated depth compression.
	# Work in centimetres so dense triangles and short test segments stay
	# above the intersection routine's parallelism tolerance.
	var cloth:PackedVector3Array=tee.transform.scaled(Vector3.ONE*100.)*tee.mesh.get_faces()
	var samples:=0
	var clear:=true
	for k in points.size():
		if style[k]!=Vector2(Riders.LEATHER,0.):continue
		var p:=points[k]*100.
		if p.y< -24. or p.y> -17.:continue
		samples+=1
		var hit:Variant=null
		for j in range(0,cloth.size(),3):
			hit=Geometry3D.segment_intersects_triangle(p+Vector3.FORWARD*4.,p+Vector3.BACK*4.,
				cloth[j],cloth[j+1],cloth[j+2])
			if hit!=null:break
		if hit==null or hit.z<p.z:clear=false
	check(samples>=8 and clear,"Belt lies over the shirt without clipping or floating off the chest")

func broadcast()->void:
	var ui=g.wedding.ui
	var tour=g.wedding.tour
	for id in [0,1,2]:
		g.campaign.logbook.avatar=id
		for code in [0,1,2,3]:
			ui.show_call(code,"Testing the microphone",tour.FACES,tour.NAMES[code])
			var picture:AtlasTexture=ui.pic.texture
			if code<2:
				check(picture.atlas==tour.FACES,"Radio hosts keep their cast")
			else:
				check(picture.atlas==preload("res://assets/portraits/callers.res") and
						picture.region.get_center()==Vector2(256+512*(code-2),256+512*(maxi(id,1)-1)),
						"Player portrait matches this career and line")
		ui.show_call(2,"Over to you")
		check(ui.pic.texture.atlas==ui.FACES,"A separate cast keeps its own portrait")
		ui.clear_call()
	g.campaign.logbook.avatar=0

func run():
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	broadcast()
	var wardrobe=g.stores.wardrobe
	var hero=wardrobe.hero
	var car:Node3D=g.cars[0]
	var cab=car.get_node("Cockpit")
	var eyes:={}
	var arms:={}
	var headwear:={}
	for id in [1,2,1]:
		var woman:bool=id==2
		wardrobe.cast_lead(id)
		if woman:
			check(g.wallet.get_item("shades")==0 and wardrobe.shades.visible and wardrobe.shades.mesh!=null,
				"Heartbreaker wears her aviators with an empty saved slot")
			var frames:Mesh=wardrobe.shades.mesh
			for choice in [0,2]:
				wardrobe.wear("shades",choice)
				check(wardrobe.shades.visible and wardrobe.shades.mesh==frames,"Fittings keep the same aviators")
			wardrobe.wear()
			check(wardrobe.stock_for_lead().all(func(row:Array)->bool:return row[0]!="shades"),
				"Shops and the closet skip incompatible glasses")
		else:
			check(wardrobe.stock_for_lead().size()==wardrobe.STOCK.size() and not wardrobe.shades.visible,
				"Switching back preserves the other lead's glasses options")
		g.current_car=car
		cab._process(1.)
		var label:="singer" if woman else "finger"
		var tone:Texture2D=preload("res://assets/portraits/duo.png") if woman else preload("res://assets/portraits/finger_tone.res")
		check(hero.face.finish.get_shader_parameter("duo")==tone and
			hero.face.finish.get_shader_parameter("lead_id")==id,
			label+" uses the matching facial pigment map and sculpt")
		var detail:Texture2D=preload("res://assets/portraits/sunwarm.res") if woman else preload("res://assets/portraits/duo.png")
		check(hero.face.finish.get_shader_parameter("complexion_detail")==detail and
			cab.head.material_override.get_shader_parameter("complexion_detail")==detail,
			label+" restores the correct skin detail on foot and in the driver's seat")
		var field:=preload("res://assets/portraits/complexion_field.res")
		for surface:ShaderMaterial in [hero.face.finish,hero.performer.surface.material_override,hero.fingers,cab.driver.material_override]:
			check(surface.get_shader_parameter("complexion_field")==field,label+" has skin detail on the face, body, hands and driver")
		var complexion:Color=hero.face.complexion
		check(hero.face.finish.get_shader_parameter("performer_skin")==complexion and
			hero.performer.surface.material_override.get_shader_parameter("complexion")==complexion and
			hero.fingers.get_shader_parameter("complexion")==complexion and ObjectValues.read(cab.driver, "complexion")==complexion,
			label+" uses one skin tone across poses and costume changes")
		var fitted:Texture2D=hero.face.finish.get_shader_parameter("player_skin")
		check(fitted!=null and fitted.get_size()==Vector2(1536,1024) and
			cab.head.material_override.get_shader_parameter("player_skin")==fitted,
			label+" shares the projected skin atlas with the seated avatar")
		var iris:Color=hero.face.finish.get_shader_parameter("iris_tone")
		var expected_iris:=Color("543927") if woman else Color("203d5d")
		var seated_iris:Color=cab.head.material_override.get_shader_parameter("iris_tone")
		check(iris.is_equal_approx(expected_iris) and seated_iris.is_equal_approx(expected_iris),
			label+" keeps the correct eye colour after switching leads")
		var print_name:="hearts" if woman else "finger"
		var groom:MeshInstance3D=cab.head.get_node("Groom")
		check(cab.head.mesh==hero.face.mesh and cab.head.mesh.resource_path.ends_with("/"+label+".res")
			and groom.mesh==hero.face.get_node("Groom").mesh and cab.head.visible and cab.driver.visible,
			label+" retains the chosen face and groom on entry")
		check(is_equal_approx(cab.head.lod_bias,hero.face.lod_bias) and cab.head.lod_bias>1.45,
			label+" preserves the close-up detail setting when entering the car")
		check(cab.head.scale.is_equal_approx(hero.face.scale*.965),
			label+" keeps the chosen head proportions after switching drivers")
		check((cab.shades!=null and cab.shades.visible)==woman and
			(not woman or cab.shades.mesh==wardrobe.shades.mesh),"Seated eyewear follows the current owner")
		check(cab.tee.visible and cab.tee.mesh==hero.jacket.mesh and
			cab.tee.material_override.get_shader_parameter("screen_print").resource_path.ends_with("/"+print_name+".res"),
			"Same signature shirt and print on foot and in the car")
		hero.speak(Vector4(.59,.22,.01,.04),1.)
		check(cab.head.material_override==hero.face.finish and groom.material_override==hero.face.finish and
			hero.face.finish.get_shader_parameter("speech").x>.5,"Seated speech is driven by the live voice")
		hero.speak(Vector4.ZERO,1.)
		if woman:
			var yaw:float=car.get_meta("yaw_rate",.0)
			car.set_meta("yaw_rate",.92)
			for tick in 24:cab._process(1./60.)
			var ends:Vector3=hero.face.finish.get_shader_parameter("loose_ends")
			check(ends.x<-.003 and ends.length()<.018,"Driver hair responds to lateral loading in the cabin")
			car.set_meta("yaw_rate",yaw)
			for tick in 120:cab._process(1./60.)
			ends=hero.face.finish.get_shader_parameter("loose_ends")
			check(absf(ends.x)<.0001,"Driver hair settles once the car straightens")
		if arms.has(id):
			check(arms[id]==cab.driver.mesh and eyes[id]==cab.head.mesh,"Reusing an existing car also reuses its seated pose")
		else:
			arms[id]=cab.driver.mesh
			eyes[id]=cab.head.mesh
			anatomy(cab.head.mesh)
			cuffs(cab.driver.mesh,cab.tee)
		g.wallet.equip("hat",1,0,"Cap")
		g.wallet.equip("shirt",2,0,"Silent But Deadly")
		cab._process(.05)
		check(cab.hat!=null and cab.hat.visible and cab.hat.mesh==wardrobe.hat.mesh and
			cab.tee.material_override.get_shader_parameter("shirt")==2.,"Change outfit without re-entering the car")
		var crown:=maxf(cab.head.mesh.get_aabb().end.y,groom.mesh.get_aabb().end.y)
		for style in [1,2,3]:
			if style!=1:
				g.wallet.equip("hat",style,0,"Fitting")
				cab._process(.05)
			var hat:MeshInstance3D=cab.hat
			var key:=Vector2i(id,style)
			var shape:AABB=hat.transform*hat.mesh.get_aabb()
			var clearance:=shape.end.y-crown
			var limit:=.09 if style==2 else .048 # The beanie includes a pom.
			var matched:bool=hat.visible and hat.mesh==wardrobe.hat.mesh and hero.face.finish.get_shader_parameter("cap") and hat.transform.is_equal_approx(wardrobe.hat.transform)
			if woman:
				var glasses:AABB=cab.shades.transform*cab.shades.mesh.get_aabb()
				matched=matched and glasses.end.y+.002<shape.position.y and hat.mesh!=headwear[Vector2i(1,style)]
			if headwear.has(key):matched=matched and headwear[key]==hat.mesh
			else:headwear[key]=hat.mesh
			check(matched and clearance>.01 and clearance<limit,"%s hat %d keeps its fit and clearance on foot and in the car"%[label,style])
		g.wallet.equip("hat",0,0,"No hat")
		g.wallet.equip("shirt",0,0,"Original outfit")
		cab._process(.05)
		check(not cab.hat.visible and not hero.face.finish.get_shader_parameter("cap") and
			cab.head.get_child_count()<=3,"Accessories are hidden and reused")
		g.current_car=null
		cab._process(1.)
		check(not cab.head.visible and not cab.driver.visible,"Empty seat on exit")
	check(eyes.size()==2 and eyes[1]!=eyes[2] and arms[1]!=arms[2],"Both leads have distinct heads and arm proportions")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.36).timeout
	if errors==0:print("PASS principals")
	quit(mini(1,errors))
