extends "res://tests/footwork.gd"

# Exercise the final skeleton transforms, not just the controls used by IK.
const Wardrobe := preload("res://tests/wardrobe.gd")
const Art := preload("res://scripts/actor_art.gd")
const Performer := preload("res://scripts/performer.gd")

func _alignment(player:Hero)->float:
	var rig:=player.performer
	rig.sync()
	var worst:=.0
	for i in 2:
		var side:="Right" if i else "Left"
		var links:=[player.arms[i],player.elbows[i],player.wrists[i],player.legs[i],player.knees[i],player.feet[i]]
		var names:=["Arm","ForeArm","Hand","UpLeg","Leg","Foot"]
		for j in links.size():
			var joint:=rig.get_bone_global_pose(rig.find_bone(side+names[j]))
			var separation:float=links[j].global_position.distance_to(rig.global_transform*joint.origin)
			if not is_finite(separation):return INF
			worst=maxf(worst,separation)
	return worst

func _walk_fit(id:int)->void:
	const Stride=preload("res://scripts/stride.gd")
	var peak:=.0
	var pace:=1.47
	for hz in [30,60,120]:
		var dt:=1./float(hz)
		hero.cotton.reset()
		hero.fabric.reset()
		peak=.0
		for frame in range(hz*3):
			hero.stride=PI*pace*dt*frame/Stride.length_at(pace)
			hero.speed=pace/Stride.SPRINT if frame<2*hz else .0
			hero._pose(.0)
			hero.drape(dt)
			var offset:float=ObjectValues.read(hero.jersey, "chest_offset")
			peak=maxf(peak,absf(offset))
		print("Lead ",id," ",hz," Hz front panel peak mm ",peak*1000.)
		check((peak>.0007 and peak<=.005501) if id==2 else peak==0.,"Motion stays within the fitted shirt")
		check(absf(hero.cotton.chest_offset)<.00001,"The front panel settles after a stop")
	hero.cotton.reset()
	hero.fabric.reset()

func _shoulder_draw()->void:
	for hz in [30,60,120]:
		var dry:=preload("res://scripts/shirt_dynamics.gd").new()
		var damp:=preload("res://scripts/shirt_dynamics.gd").new()
		var dt:=1./float(hz)
		for i in hz/15:
			dry.solve(dt,Vector4.ZERO,Vector2.ZERO,Vector2.RIGHT,false,false)
			damp.solve(dt,Vector4.ZERO,Vector2.ZERO,Vector2.RIGHT,true,false)
		check(dry.draw>damp.draw+.04 && dry.draw<.9 && damp.draw>.1,"Shoulder pulls lag under wet cotton at %d Hz"%hz)
		var outgoing:=dry.draw
		for i in hz/2:
			dry.solve(dt,Vector4.ZERO,Vector2.ZERO,Vector2.DOWN,false,true)
			if i==0:check(dry.draw>0. && dry.draw<outgoing+.31,"Direction change carries the previous fold")
		check(dry.draw<-.93 && dry.draw>=-1.,"Opposite shoulder takes up tension")
		for i in hz:dry.solve(dt,Vector4.ZERO,Vector2.ZERO,Vector2.ZERO,false,true)
		check(absf(dry.draw)<.001,"Still cloth returns to the hanging pose")
		damp.solve(.3,Vector4.ZERO,Vector2.ZERO,Vector2.DOWN,true,false)
		check(damp.draw==.0 && damp.draw_speed==.0,"Long frames clear stored tension")

func _motion_tests()->void:
	const Tracks=preload("res://scripts/captured_pose.gd")
	const Fabric=preload("res://scripts/fabric_motion.gd")
	for track:PackedVector3Array in [Tracks.walk,Tracks.run,Tracks.idle]:
		var first:=Tracks.sample(track,.0)
		var last:=Tracks.sample(track,-.00001)
		var mid:=Tracks.sample(track,.5*TAU)
		var jump:=.0
		var excursion:=.0
		for j in Tracks.STRIDE:
			jump=maxf(jump,first[j].distance_to(last[j]))
			excursion=maxf(excursion,first[j].distance_to(mid[j]))
		check(jump<.0001 and excursion>.001,"Captured pose changes and wraps continuously")
	var dry:=Fabric.new()
	var wet:=Fabric.new()
	var anchor:=Transform3D.IDENTITY
	var peak:=.0
	var delta:=.0
	for hz:int in [30,60,120]:
		dry.reset()
		wet.reset()
		for k in 2*hz:
			var t:=k/float(hz)
			anchor.origin.x=minf(.5,t)*3.
			anchor.basis=Basis(Vector3.UP,minf(.5,t))
			var drag:=dry.step(anchor,1./hz,.0)
			var damp:=wet.step(anchor,1./hz,1.)
			peak=maxf(peak,drag.length())
			delta=maxf(delta,drag.distance_to(damp))
		check(dry.hem.length()<.0001 and absf(dry.twist)<.0001,"Hem settles at %d Hz"%hz)
		anchor.origin.z+=4.
		check(dry.step(anchor,1./hz,.0)==Vector4.ZERO,"Warp resets fabric velocity")
	check(peak>.005 and peak<.031 and delta>.002,"Hem displacement is bounded and sensitive to wetness")

func _denim(body:ArrayMesh)->void:
	var a:=body.surface_get_arrays(0)
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var uv2:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var bones:PackedInt32Array=a[Mesh.ARRAY_BONES]
	var pieces:={}
	var legs:={}
	var hips:=false
	var valid:=true
	for i in points.size():
		var part:=roundi(uv[i].x)
		if part==80:continue
		var p:=points[i]
		valid=valid and part>=81 and part<=85 and p.y>.71 and p.y<.93
		valid=valid and ((part==81)==(p.z>.0)) and uv2[i].clamp(Vector2.ZERO,Vector2.ONE)==uv2[i]
		var total:=.0
		for j in 4:
			var w:=weights[4*i+j]
			var joint:=bones[4*i+j]
			total+=w
			if w<.0001:continue
			valid=valid and joint in [0,1,31,36]
			if part!=81:continue
			if joint==0 and w>.5:hips=true
			if joint>=31:
				valid=valid and ((joint==31)==(p.x<.0))
				if w>.5:legs[joint]=true
		valid=valid and absf(total-1.)<.0001
		pieces[part]=true
	check(body.get_surface_count()==1 and pieces.size()==5 and valid,
		"Both pockets, coin pocket, fly and rivets share one weighted surface")
	check(legs.size()==2 and hips,"Patches flex between the waist and both thighs")

func run():
	_motion_tests()
	_shoulder_draw()
	_denim(Performer.MAN)
	_denim(Performer.WOMAN)
	root.add_child(street)
	street.add_child(actor)
	actor.add_child(hero)
	hero.set_process(false)
	var rig:=hero.performer
	var worst:=.0
	for id in [0,1,2,1]:
		hero.choose_lead(id)
		var body:ArrayMesh=Performer.WOMAN if id==2 else Performer.MAN
		check(rig.get_bone_count()==41 && rig.surface.mesh==body && rig.surface.skin==body.get_meta("armature"),"Lead %d wears the right Blender skin"%id)
		check(rig.surface.is_visible_in_tree() && not hero.jacket.visible && not hero.trousers[0].visible,"One visible body")
		for speed:float in [0.,.17,.61,1.]:
			hero.speed=speed
			for phase in 48:
				hero.stride=TAU*phase/48.
				hero._pose(0.)
				worst=maxf(worst,_alignment(hero))
		if id>0:
			check(hero.face.finish.get_shader_parameter("cast_relief")==preload("res://assets/detail/relief.res"),
				"Projected microrelief follows the selected head")
			var floor_wrist:=INF
			var top_wrist:=-INF
			for passing in [true,false]:
				hero.passing_by=passing
				hero.speed=.12 if passing else .0
				for tick in 101:
					hero.greeting=tick/60.
					hero._pose(.0)
					var height:float=hero.wrists[1].global_position.y
					floor_wrist=minf(height,floor_wrist)
					top_wrist=maxf(height,top_wrist)
					worst=maxf(worst,_alignment(hero))
			check(top_wrist-floor_wrist>.31,"Greeting lifts the wrist without breaking the arm chain")
			hero.greeting=2.
		hero.ride_pose(.016,.1,.13,.02,.0)
		if id>0:
			hero.drape(.016)
			check(hero.jersey.visible && hero.sleeves[0].visible && hero.sleeves[1].visible,"Independent cotton panels")
			var lift:Vector2=ObjectValues.read(hero.jersey, "knee_lift")
			check(lift.x>.98 and lift.y>.98,"Both thighs push up the seated hem")
			var hem:Vector4=ObjectValues.read(hero.jersey, "binding_a")
			check(hem.x>.003 and hem.x<.0071,"Rising thighs press the front cloth ring outward")
			var rest:Basis=hero.arms[0].basis
			hero.arms[0].rotate_x(.29)
			hero.drape(1./60.)
			var left:Vector4=ObjectValues.read(hero.sleeves[0], "hem_drag")
			var right:Vector4=ObjectValues.read(hero.sleeves[1], "hem_drag")
			check(left.length()>.00001 and left.length()<.031 and right.length()<.00001,
				"Each cuff follows its own arm and stays within the spring limit")
			hero.arms[0].basis=rest
			hero.drape(.2)
			check(ObjectValues.read(hero.sleeves[0], "hem_drag")==Vector4.ZERO,
				"Long frame resets the cuff springs")
		worst=maxf(worst,_alignment(hero))
		if id>0:_walk_fit(id)
	print("Maximum joint error ",worst*1000.," mm")
	check(worst<.0001,"Limb joints match the posed rig through the stride and seated pose")
	var stage:=Wardrobe.Stage.new()
	root.add_child(stage)
	var art:=Art.new(stage)
	for id in [5,1]:
		var person:=Node3D.new()
		stage.add_child(person)
		art.person(person,Color.RED,id)
		var mesh:MeshInstance3D=person.find_children("*","MeshInstance3D",true,false)[0]
		var base:ArrayMesh=Performer.RESIDENTS[int(id==1)]
		var src:=base.surface_get_arrays(0)
		var dst:=mesh.mesh.surface_get_arrays(0)
		var count:=base.surface_get_array_len(0)
		var independent:=true
		for i in count:
			var p:Vector3=src[Mesh.ARRAY_VERTEX][i]
			if absf(p.z)<.34 or p.y<1.1:continue
			for k in 4:
				if src[Mesh.ARRAY_WEIGHTS][i*4+k]<.0001:continue
				var slot:int=src[Mesh.ARRAY_BONES][i*4+k]
				if slot not in ([8,9,10] if p.z<0. else [20,21,22]):independent=false
		check(independent,"Both exposed arms move independently from the spine")
		check(mesh.skin==base.get_meta("armature") && dst[Mesh.ARRAY_BONES].slice(0,count*4)==src[Mesh.ARRAY_BONES],"Outfit retains original bone indices")
		check(dst[Mesh.ARRAY_INDEX].slice(0,base.surface_get_array_index_len(0))==src[Mesh.ARRAY_INDEX],"Outfit contains the whole body")
		var anim:AnimationPlayer=person.get_meta("animation")
		anim.stop()
		anim.play(Art.Pose.RUN)
		anim.advance(0.)
		var skeleton:Skeleton3D=person.find_children("*","Skeleton3D",true,false)[0]
		var knee:=skeleton.find_bone("LeftLeg")
		var start:=skeleton.get_bone_global_pose(knee).origin
		anim.seek(.5*anim.current_animation_length,true)
		check(start.distance_to(skeleton.get_bone_global_pose(knee).origin)>.004,"Run clip bends the resident leg")
	street.queue_free()
	stage.queue_free()
	await process_frame
	await process_frame
	if not failed:print("PASS performers")
	quit(failed)
