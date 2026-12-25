extends Node3D
const Form:=preload("res://scripts/bottlenose.gd")
const Course:=preload("res://scripts/power_course.gd")
var pod:Array[Form]=[]
var wakes:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var course:Course
var age:=-1.
var previous:=PackedFloat32Array()
var motion:=PackedFloat32Array()
var answered:=false

func build(track:Course)->void:
	course=track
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
		previous.append(-1.)
		motion.append(.0)
	clear()

func clear()->void:
	hide()
	age=-1.
	answered=false
	wakes.fill(Vector4.ZERO)
	course.water.sea.material.set_shader_parameter("pod_trails",wakes)
	for i in 3:
		pod[i].hide()
		previous[i]=-1.
		motion[i]=.0

func update(dt:float,p:Vector2,speed:float,host:Node)->void:
	var s:=course.along(p)
	if age<.0:
		if s<143. or s>185. or not host.line("bottle"):return
		age=.0
		show()
	if not visible:return
	age+=dt
	if age>15.72 or s>course.distance-21.:
		hide()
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
			wakes[i]=Vector4.ZERO
			continue
		var sign_x:float=1. if not i else -1.
		var boost:=smoothstep(.0,1.73,t)
		var exit_t:=smoothstep(span-1.76,span,t)
		var side:=sign_x*(1.767+.421*sin(2.47*t)+3.19*exit_t)
		var lead:float=-3.01+5.89*boost+1.442*sin(t*1.852+i)+5.19*exit_t
		var lateral:float=course.lateral(p)+side
		if absf(lateral)>13.35:lateral*=.941
		var pos:=course.at(s+lead,lateral)
		# A ballistic breach, easing back into a shallow glide below the
		# surface. Pitch is continuous across the underwater cycle boundary.
		var phase:=fposmod(t+.0625,3.275)-1.6375
		var apex:=1.37 if i==2 else 1.11
		var half_air:=sqrt(2.*apex/9.81)
		var submerged:=maxf(.0,absf(phase)-half_air)
		var lift:=apex-4.905*minf(phase*phase,half_air*half_air)
		lift-=9.81*half_air*submerged*exp(-3.7*submerged)+.69*smoothstep(.0,1.06,submerged)
		var surface:=course.water.height(pos)
		var angle:=atan2(-9.81*phase*exp(-5.2*submerged),maxf(4.78,speed+1.34))
		angle*=1.-smoothstep(1.18,1.63,absf(phase))
		var bank:=sign_x*(.145*sin(t*2.1)+.22*exit_t)
		body.show()
		body.position=course.point(pos,surface+lift)
		body.rotation=Vector3(angle,-course.axis.angle()-PI*.5-sign_x*(.155*cos(2.47*t)+exit_t*.47),bank)
		var effort:=(.74+.24*cos(t*2.35+i))*(1.-.87*smoothstep(-.28,.46,lift))
		motion[i]+=dt*(5.76+minf(5.,speed*.73))*(.61+.49*effort)
		body.stroke(motion[i],effort,bank,angle)
		# Follow the actual vent at takeoff and the beak at re-entry.
		var contact:=body.to_global(Form.VENT if phase<0. else Form.NOSE)
		var point:=Vector2(contact.x,contact.z)
		var y:=course.water.height(point)
		var above:=contact.y-y
		var foam:=course.water.foam
		if previous[i]<.0 and above>=.0 and phase<.0:
			foam.emit(point,course.axis,course.water.clock,.781*body.scale.x,.98,foam.BREACH)
			course.spray.emit_at(course.water.clock,course.point(point,y),-course.axis,.75)
			course.spray.emit_at(course.water.clock,contact,Vector2.ZERO,.49)
			host.sound("whistle"+str(i%2),-17.5,.937 if i!=2 else .787)
		if previous[i]>.0 and above<=.0 and phase>=.0 and phase<1.:
			foam.emit(point,course.axis,course.water.clock,1.154*body.scale.x,1.,foam.DIVE)
			course.spray.emit_at(course.water.clock,course.point(point,y),course.axis,1.514)
			host.sound("whitecap",-16.71 if i==2 else -19.,.92 if i==2 else 1.09)
		previous[i]=above
		var strength:=(1.-smoothstep(.08,.99,absf(lift)))*smoothstep(0.,.45,t)*(1.-smoothstep(span-.44,span,t))
		foam.track(i+1,pos,course.water.clock,strength)
		wakes[i]=Vector4(pos.x,pos.y,strength,body.scale.x)
	course.water.sea.material.set_shader_parameter("pod_trails",wakes)
