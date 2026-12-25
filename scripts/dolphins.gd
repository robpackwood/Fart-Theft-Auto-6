extends Node3D
const Form:=preload("res://scripts/bottlenose.gd")
const Course:=preload("res://scripts/power_course.gd")
var pod:Array[Form]=[]
var wakes:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var course:Course
var age:=-1.
var optics:=PackedVector4Array()
var previous:=PackedFloat32Array()
var motion:=PackedFloat32Array()
const Breach:=preload("res://scripts/breach.gd")
var paths:Array[Breach]=[]
var last:=Vector2.ZERO
var pace:=Vector2.ZERO
var answered:=false

func build(track:Course)->void:
	course=track
	optics.resize(15)
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://scripts/bottlenose.gdshader")
	skin.set_shader_parameter("surface",preload("res://assets/missions/Dermis.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		skin.set_shader_parameter("pigment",load("res://assets/detail/countershade.res"))
	for i in 3:
		var body:=Form.new()
		body.scale=Vector3.ONE*[.864,.901,1.176][i]
		add_child(body)
		body.fit(skin,i)
		pod.append(body)
		paths.append(Breach.new())
		previous.append(-1.)
		motion.append(.0)
	clear()

func clear()->void:
	hide()
	course.water.sea.material.set_shader_parameter("pod_present",false)
	age=-1.
	answered=false
	wakes.fill(Vector4.ZERO)
	course.water.sea.material.set_shader_parameter("pod_trails",wakes)
	for i in 3:
		pod[i].hide()
		previous[i]=-1.
		motion[i]=.0
		paths[i].started=false

func update(dt:float,p:Vector2,speed:float,host:Node)->void:
	var s:=course.along(p)
	var target:=Vector2(s,course.lateral(p))
	if age<.0:
		if s<143. or s>185. or not host.line("bottle"):return
		age=.0
		pace=Vector2(speed,.0)
		last=target-pace*dt
		show()
	if not visible:return
	if dt>.0:pace=pace.lerp((target-last)/dt,1.-exp(-dt*4.23))
	last=target
	age+=dt
	if age>15.72 or s>course.distance-21.:
		hide()
		course.water.sea.material.set_shader_parameter("pod_present",false)
		wakes.fill(Vector4.ZERO)
		course.water.sea.material.set_shader_parameter("pod_trails",wakes)
		return
	if age>4.42 and not answered:answered=host.line("bottle2")
	for i in 3:
		# Enter from astern, jump abreast, and swing away from the lane.
		# The returning pair brings a much bigger chaperone into view.
		var begin:float=[.79,1.957,6.18][i]
		var span:float=[9.353,3.79,7.94][i]
		var t:=age-begin
		var body:=pod[i]
		if t<.0 or t>span:
			body.hide()
			optics[i*5]=Vector4.ZERO
			wakes[i]=Vector4.ZERO
			continue
		var path:=paths[i]
		path.step(i,t,dt,span,target,pace,course)
		var pos:=path.position
		var phase:=path.phase
		var lift:=path.lift
		body.show()
		body.position=course.point(pos,path.y)
		body.rotation=Vector3(path.pitch,-path.heading.angle()-PI*.5,path.roll)
		var effort:=(.74+.24*cos(t*2.35+i))*(1.-.87*smoothstep(-.28,.46,lift))
		motion[i]+=dt*(5.76+minf(5.,path.velocity.length()*.73))*(.61+.49*effort)
		body.stroke(motion[i],effort,path.roll,path.pitch)
		record(optics,i,body,smoothstep(.0,.32,t)*(1.-smoothstep(span-.52,span,t)))
		# Follow the actual vent at takeoff and the beak at re-entry.
		var contact:=body.to_global(Form.VENT if phase<0. else Form.NOSE)
		var point:=Vector2(contact.x,contact.z)
		var y:=course.water.height(point)
		var above:=contact.y-y
		var foam:=course.water.foam
		if previous[i]<.0 and above>=.0 and phase<.0:
			foam.emit(point,path.heading,course.water.clock,.781*body.scale.x,.98,foam.BREACH)
			course.spray.emit_at(course.water.clock,course.point(point,y),-path.heading,.75)
			course.spray.emit_at(course.water.clock,contact,Vector2.ZERO,.49)
			host.sound("whistle"+str(i%2),-17.5,.937 if i!=2 else .787)
		if previous[i]>.0 and above<=.0 and phase>=.0 and phase<1.:
			foam.emit(point,path.heading,course.water.clock,1.154*body.scale.x,1.,foam.DIVE)
			course.spray.emit_at(course.water.clock,course.point(point,y),path.heading,1.514)
			host.sound("whitecap",-16.71 if i==2 else -19.,.92 if i==2 else 1.09)
		previous[i]=above
		var strength:=(1.-smoothstep(.08,.99,absf(lift)))*smoothstep(0.,.45,t)*(1.-smoothstep(span-.44,span,t))
		foam.track(i+1,pos,course.water.clock,strength)
		wakes[i]=Vector4(pos.x,pos.y,strength,body.scale.x)
	course.water.sea.material.set_shader_parameter("pod_present",true)
	course.water.sea.material.set_shader_parameter("pod_pose",optics)
	course.water.sea.material.set_shader_parameter("pod_trails",wakes)

static func record(buffer:PackedVector4Array,index:int,body:Form,fade:float)->void:
	var offset:=index*5
	var location:=body.global_position
	var frame:=body.global_basis.inverse().transposed()
	var joint:=body.get_bone_global_pose(3).origin-Vector3(.0,.015,.735)
	var fin:=body.get_bone_global_pose(4)
	var stock:=fin.origin-Vector3(.0,.04,1.092)
	var tip:=fin*(Vector3.BACK*.358)-Vector3(.0,.04,1.45)
	buffer[offset]=Vector4(location.x,location.y,location.z,fade)
	buffer[offset+1]=Vector4(frame.x.x,frame.x.y,frame.x.z,joint.y)
	buffer[offset+2]=Vector4(frame.y.x,frame.y.y,frame.y.z,stock.y)
	buffer[offset+3]=Vector4(frame.z.x,frame.z.y,frame.z.z,tip.y)
	buffer[offset+4]=Vector4(joint.z,stock.z,tip.z,.0)
