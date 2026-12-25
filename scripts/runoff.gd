extends RefCounted

# One catchment for each road block, all under the same weather front.
# Arrival rate, depth against the curb, discharge and tracer clock.
var levels:=Vector4.ZERO
var drains:=PackedVector3Array()
var water:MultiMeshInstance3D
var material:ShaderMaterial
var last:=Vector3.INF
var applied:=Vector4.INF
const SIZE:=Vector2(1.2,12.)
const MID:=Vector3(-.15,-.010,3.6)
const RADIUS:=26.
const MAX_NEAR:=6

static func outlet(depth:float)->float:
	# Side runoff at low water, then rapidly increasing flow as the
	# water crosses the lip of the 15 mm inlet.
	return depth*.381+.619*pow(maxf(.0,(depth-.675)/.325),1.5)

func settle(rain:float,clearing:bool)->void:
	var low:=.0
	var high:=1.
	for i in 20:
		var depth:=(low+high)*.5
		if outlet(depth)<rain:low=depth
		else:high=depth
	var head:=.79 if clearing else (.0 if rain<=.0 else high)
	levels=Vector4(.44 if clearing else rain,head,outlet(head),.0)

func advance(rain:float,dt:float,hold:=false)->void:
	if rain<=.0 and levels.y==.0 and levels.x==.0:return
	if hold:
		levels.w=fposmod(levels.w+dt*sqrt(levels.z),256.)
	else:
		var remaining:=dt
		while remaining>.0:
			var step:=minf(.04,remaining)
			remaining-=step
			# Water still crossing the street can raise the curb level
			# briefly after the last falling drops.
			var mid_in:=lerpf(levels.x,rain,1.-exp(-step*.155))
			var mid_level:=clampf(levels.y+.1085*(levels.x-levels.z)*step,.0,1.)
			var mid_out:=outlet(mid_level)
			levels.x=lerpf(levels.x,rain,1.-exp(-step*.31))
			levels.y=clampf(levels.y+.217*(mid_in-mid_out)*step,.0,1.)
			levels.z=outlet(levels.y)
			levels.w=fposmod(levels.w+step*sqrt(mid_out),256.)
		if rain<=.0 and levels.y<.003 and levels.x<.001:levels=Vector4.ZERO

func register(source:Vector3)->void:
	drains.append(Vector3(source.x,.0,source.z)+MID)

func build(city:Node3D)->void:
	material=ShaderMaterial.new()
	material.shader=preload("res://scripts/gutter.gdshader")
	material.set_shader_parameter("bed",preload("res://assets/detail/gutter.res"))
	var surface:=PlaneMesh.new()
	surface.size=SIZE
	surface.subdivide_width=39
	surface.subdivide_depth=255
	var patches:=MultiMesh.new()
	patches.transform_format=MultiMesh.TRANSFORM_3D
	patches.mesh=surface
	patches.instance_count=MAX_NEAR
	patches.visible_instance_count=0
	water=MultiMeshInstance3D.new()
	water.name="Gutters"
	water.multimesh=patches
	water.material_override=material
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	water.extra_cull_margin=.06
	water.hide()
	city.add_child(water)

func apply(city:Node3D)->void:
	if not water or applied==levels:return
	applied=levels
	var active:=levels.y>.032
	if water.visible!=active:
		water.visible=active
		last=Vector3.INF
	if active:
		material.set_shader_parameter("flow",levels)
	city.storm_grate.set_shader_parameter("flowing",levels.y)

func track(eye:Vector3)->void:
	if not water or not water.visible or eye.distance_squared_to(last)<1.:return
	last=eye
	var drew:=0
	for center in drains:
		if center.distance_squared_to(eye)>=RADIUS*RADIUS:continue
		water.multimesh.set_instance_transform(drew,Transform3D(Basis.IDENTITY,center))
		drew+=1
	water.multimesh.visible_instance_count=drew
