extends RefCounted

const Axle:=preload("res://scripts/vehicle_suspension.gd")
const Depths:=preload("res://scripts/spoke_depths.gd")
const EXPOSURE:=1./165.
const LIMIT:=24
var batch:=MultiMesh.new()
var count:=0
var film:=ShaderMaterial.new()

func mount(parent:Node3D)->void:
	# One bounded batch in front of visible rim faces. The exposed
	# rubber outside the bead and the fixed knuckle remain sharp.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		for n:int in [i,i+1]:
			var angle:=TAU*n/48.
			st.add_vertex(Vector3(.128,.283*cos(angle),.283*sin(angle)))
		st.add_vertex(Vector3(.128,.0,.0))
	st.index()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=st.commit()
	batch.instance_count=LIMIT
	batch.visible_instance_count=0
	var layer:=MultiMeshInstance3D.new()
	layer.name="SpokeExposure"
	film.shader=preload("res://scripts/spoke_shutter.gdshader")
	film.render_priority=-73
	layer.multimesh=batch
	layer.material_override=film
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(layer)

func record(eye:Vector3,car:Node3D,axle:Axle)->void:
	if not is_instance_valid(car) or not car.visible or car.has_meta("rolling"):return
	if eye.distance_squared_to(car.global_position)>21.*21.:return
	var depth:Vector3=Depths.DEPTH[axle.design]
	for i in axle.wheels.size():
		if count>=LIMIT:return
		var aperture:=minf(.715,axle.angular_rate[i]*EXPOSURE)
		if aperture<.031:continue
		var hub:=axle.wheels[i]
		var tire:=axle.tires[i]
		var scale_m:=Vector3(1.56,1.,1.) if axle.design==10 else tire.scale
		scale_m.x*=signf(hub.position.x)
		var plane:=hub.global_transform.translated_local(tire.position).scaled_local(scale_m)
		var to_eye:=eye-plane.origin
		if to_eye.length_squared()>18.*18. or to_eye.normalized().dot(plane.basis.x.normalized())<.294:continue
		batch.set_instance_transform(count,plane)
		batch.set_instance_custom_data(count,Color(aperture,depth.x,depth.y,depth.z))
		count+=1

func project(camera:Camera3D,effects:Node3D)->void:
	count=0
	var eye:=camera.global_position
	if effects.active_car and effects.suspension:record(eye,effects.active_car,effects.suspension)
	for car:Node3D in effects.nearby:
		var ride:RefCounted=effects.nearby[car]
		if ride.idle<.14:record(eye,car,ride.axle)
	batch.visible_instance_count=count
