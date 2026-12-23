extends SceneTree

const Cotton := preload("res://scripts/shirt_dynamics.gd")
const Pose := preload("res://scripts/captured_pose.gd")
var failures:=0

func verify(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		push_error(label)

func check_roots(mesh:ArrayMesh,region:int)->void:
	var a:=mesh.surface_get_arrays(0)
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var labels:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var fibres:PackedFloat32Array=a[Mesh.ARRAY_CUSTOM0]
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var roots:=0
	var tips:=0
	var attached:=true
	for i in points.size():
		if roundi(labels[i].x)!=region or fibres[i*4+3]!=2.: continue
		var axis:=Vector3(fibres[i*4],fibres[i*4+1],fibres[i*4+2])
		attached=attached and axis.is_normalized() and points[i].z>.024
		if uv[i].y==0.:
			roots+=1
			attached=attached and points[i].y>.122 and points[i].y<.21
		if uv[i].y==1.: tips+=1
	verify(roots>=900 and roots==tips and attached,mesh.resource_path+" has complete forehead strands")

func _initialize()->void:
	check_roots(preload("res://assets/portraits/finger_groom.res"),9)
	check_roots(preload("res://assets/portraits/singer_groom.res"),8)
	for hz:int in [30,60,120]:
		for slim in [false,true]:
			for wet in [false,true]:
				var cloth:=Cotton.new()
				var peak:=.0
				var limited:=true
				for i in hz*2:
					var phase:=float(i)/hz
					var input:=Vector4(.021*sin(phase*16.),.0,-.022,.011)
					var lift:=Vector2(smoothstep(.0,.51,phase),.0)
					if phase>1.:
						input=Vector4.ZERO
						lift=Vector2.ZERO
					cloth.solve(1./hz,input,lift,Vector2.ZERO,wet,slim)
					for j in 16:
						limited=limited and cloth.offsets[j]>=cloth.contact[j]-.000001 and cloth.offsets[j]<=.01401
						peak=maxf(peak,cloth.offsets[j])
				verify(peak>.005 and limited,"Cloth contact and motion envelope")
				verify(absf(Array(cloth.offsets).max())<.00005 and absf(Array(cloth.offsets).min())<.00005,"Cloth settles")
				cloth.solve(.28,Vector4.ONE,Vector2.ONE,Vector2.ONE,wet,slim)
				verify(Array(cloth.offsets).max()==.0 and Array(cloth.offsets).min()==.0,"Long frame reset")
	for clip:PackedVector3Array in [Pose.greet,Pose.passing,Pose.phone]:
		for joint in 2:
			var a:=Pose.direction(clip,.0,joint)
			var arc:=.0
			for i in 120:
				var b:=Pose.direction(clip,float(i+1)/120.,joint)
				arc+=a.angle_to(b)
				verify(b.is_normalized() and a.angle_to(b)<.24,"Continuous arm direction")
				a=b
			verify(arc>.04,"Moving arm channel")
	for jog in [.0,.5,1.]:
		var start:=Pose.gait(.0,jog,.55)
		var end:=Pose.gait(TAU-.00001,jog,.55)
		var base:=Pose.gait(.0,jog,.0)
		var movement:=.0
		for i in Pose.STRIDE:
			movement+=start[i].distance_to(base[i])
			verify(start[i].distance_to(end[i])<.0001,"Looped alternate gait")
		verify(movement>.01,"New stride contribution")
	var relief:=preload("res://assets/detail/relief.res")
	verify(relief.get_width()==1024 and relief.get_height()==1024,"Registered relief resolution")
	if not failures:print("PASS cast")
	quit(mini(1,failures))
