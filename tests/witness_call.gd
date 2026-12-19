extends SceneTree

const Witness:=preload("res://scripts/witness_call.gd")
const Patrol:=preload("res://scripts/pursuit.gd")
const Art:=preload("res://scripts/actor_art.gd")
var errors:=0
var stage:=Stage.new()
var art:Art

class Status:
	var person:Node3D
	func is_active(actor:Node3D)->bool:return person==actor

class Stage extends Node3D:
	signal rain_changed(wet:bool)
	const Relief:=preload("res://scripts/relief.gd")
	var wet:=false
	var people:Array[Node3D]=[]
	var player:=Node3D.new()
	var current_car:Node3D
	var heat:=.0
	var route_timer:=.0
	var arrest_timer:=.0
	var depot:={"posts":[]}
	var patrol_route:=PackedVector3Array()
	var injuries:=Status.new()
	var panic:=Status.new()
	var boxing:={"rival":null}
	var wedding:={"active":false}
	var dash:={"active":false}
	var immersion:={"active":false}
	var tax:={"active":false}
	var campaign:={"race":{"active":false}}
	var voice:Node3D
	var city:Node3D:
		get:return self
	var game_interface:Node3D:
		get:return self
	func _street_visible(_a:Vector3,_b:Vector3,_h:float)->bool:return true
	func wet_footstep_height(_at:Vector3)->float:return .023
	func _sign(_g:Node3D,_text:String,_p:Vector3,_size:int,_color:Color)->Label3D:
		var sign:=Label3D.new()
		add_child(sign)
		return sign
	func overheard(_who:String,_words:String,person:Node3D)->float:
		voice=person
		return 4.

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		push_error(label)
		errors+=1

func add_person(id:int)->Node3D:
	var person:=Node3D.new()
	stage.add_child(person)
	art.person(person,Color("ab5341"),id)
	person.get_meta("animation").pause()
	stage.people.append(person)
	return person

# Sample during the modifier pass, before Skeleton3D restores the base clip.
func inspect(take:Witness.Call,trace:Dictionary)->void:
	var rig:=take.get_skeleton()
	var hand:=rig.get_bone_global_pose(take.wrist)
	var free:=rig.get_bone_global_pose(rig.find_bone("LeftHand"))
	var head:=rig.get_bone_global_pose(take.head)*take.face.transform
	var speaker:=take.handset.transform*Vector3(0,.066,0)
	if trace.has("hand"):
		trace.step=maxf(trace.step,hand.origin.distance_to(trace.hand)/take.unit)
	trace.hand=hand.origin
	if take.lift>=.999:
		var ear:=head*Vector3(-(.103 if take.face.flowing else .092),.097,.003)
		trace.gap=maxf(trace.gap,speaker.distance_to(ear)/take.unit)
		trace.spare=minf(trace.spare,(head.origin.y-free.origin.y)/take.unit)
		trace.frames+=1

func film(person:Node3D,jogger:Node3D)->void:
	var player:AnimationPlayer=person.get_meta("animation")
	var clip:=player.assigned_animation
	Witness.pose(person,.0)
	var take:Witness.Call=person.get_meta(Witness.KEY)
	var trace:={"step":.0,"gap":.0,"spare":1.,"frames":0}
	take.modification_processed.connect(inspect.bind(take,trace))
	art.animate(jogger,.85)
	var run:AnimationPlayer=jogger.get_meta("animation")
	run.advance(.27)
	run.pause()
	Witness.pose(jogger,.0)
	var second:Witness.Call=jogger.get_meta(Witness.KEY)
	var running:={"step":.0,"gap":.0,"spare":1.,"frames":0}
	second.modification_processed.connect(inspect.bind(second,running))
	var mouth:=.0
	for frame in 210:
		var t:=frame/60.
		player.seek(3.24+t,true)
		Witness.pose(person,t)
		run.seek(fposmod(t,run.current_animation_length),true)
		var look:=Basis(Vector3.UP,sin(2.9*t)*.37)
		second.face.basis=second.face.listener.rest.basis*look
		Witness.pose(jogger,t)
		var shape:Vector4=take.face.finish.get_shader_parameter("speech")
		mouth=maxf(mouth,shape.x)
		await process_frame
	check(trace.frames>=142 and trace.gap<.002,"The receiver follows the ear during the full call")
	check(trace.step<.09 and trace.spare>.52,"No wrist jumps or second hand to the opposite ear")
	check(running.frames>=142 and running.gap<.002 and running.step<.15 and second.idle_weight==.0,
			"Look-around motion and running keep the receiver against the ear and the spare arm free")
	check(mouth>.1,"A muted caller forms the syllables")
	Witness.clear(jogger)
	Witness.pose(person,3.5)
	await process_frame
	check(not is_instance_valid(take) and not person.has_meta(Witness.KEY) and player.assigned_animation==clip,
			"Putting away the phone releases the prop and leaves the original clip playing")

func gameplay(person:Node3D,other:Node3D)->void:
	var p:=Patrol.new()
	other.position=Vector3(10,0,0)
	p.incident(stage,1.25,person.position,"TEST")
	var take:Witness.Call=person.get_meta(Witness.KEY)
	p._calls(stage,.49)
	check(p.calling.visible and p.reports==0 and stage.heat==.0 and take.lift>.9,"The lift runs during the original pending call")
	p._calls(stage,.06)
	check(not p.calling.visible and stage.voice==person and p.reports==1 and stage.heat==1.25,
			"Dispatch receives the same report on schedule")
	var speech:=Vector4(.35,.6,.2,.3)
	take.face.listener.perform(take.face,speech,true)
	p._calls(stage,3.5)
	check(take.active and take.lift==1. and take.face.finish.get_shader_parameter("speech")==speech,
			"The recorded performance owns the mouth and keeps the receiver up")
	p._calls(stage,1.25)
	check(not take.active and take.face.listener.performing,"Ending a gesture cannot stop the audio performance")
	take.face.listener.perform(take.face,Vector4.ZERO,false)
	p.incident(stage,1.15,person.position,"TEST")
	p._calls(stage,.28)
	Witness.clear(person)
	p._calls(stage,.31)
	check(stage.voice==null and p.reports==2 and not person.has_meta(Witness.KEY),"Recycling leaves dispatch intact without giving a new occupant the old line")
	p.witnesses.dial(person)
	p.witnesses.dial(person)
	p.witnesses.dial(other)
	take=person.get_meta(Witness.KEY)
	var second:Witness.Call=other.get_meta(Witness.KEY)
	check(p.witnesses.calls.size()==2 and take.handset.mesh==second.handset.mesh and take.handset.mesh.get_surface_count()==1,
			"Redial reuses a gesture and simultaneous callers share a single-surface mesh")
	p._calls(stage,.31)
	p.witnesses.interrupt(person)
	stage.injuries.person=other
	p._calls(stage,.05)
	check(not second.active and take.lift>.32 and take.lift<.75,"Injury cancels immediately while a superseded call lowers gracefully")
	p._calls(stage,.4)
	check(p.witnesses.calls.is_empty() and not take.active,"Both temporary modifiers are retired")
	p.witnesses.dial(person)
	stage.panic.person=person
	p._calls(stage,.08)
	check(not person.has_meta(Witness.KEY),"Panic takes priority")
	stage.panic.person=null
	p.witnesses.dial(person)
	person.position+=Vector3(18,0,1)
	p._calls(stage,.08)
	check(not person.has_meta(Witness.KEY),"A teleport cannot carry a phone to a new street")
	p.incident(stage,.36,person.position,"TEST")
	person.queue_free()
	await process_frame
	p._calls(stage,.551)
	check(p.witnesses.calls.is_empty() and stage.voice==null and p.reports==3,"A freed witness cannot retain a modifier")
	p.witnesses.dial(other)
	p.reset(stage)
	check(not other.has_meta(Witness.KEY) and p.witnesses.calls.is_empty(),"Reset releases all props")

func run()->void:
	root.add_child(stage)
	stage.add_child(stage.player)
	art=Art.new(stage)
	var woman:=add_person(25)
	var man:=add_person(0)
	await film(woman,man)
	await gameplay(woman,man)
	if errors==0:print("PASS witness_call")
	quit(int(errors>0))
