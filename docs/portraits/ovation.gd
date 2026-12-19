extends RefCounted
# Pose the actual, fully dressed characters for the city title still.
# Coordinates are relative to a shared stage facing -Z, in metres.
const Actor:=preload("res://scripts/cartoon_hero.gd")
const Handshake:=Vector3(0.,1.653,-.132)

static func celebrate(stage:Node3D, hero:Actor, contact:=1., clock:=.0)->void:
	var left:=hero.lead_id==1
	var arm:=0 if left else 1
	var outside:=1-arm
	var side:=1. if left else -1.
	var root:=hero.get_parent() as Node3D
	var reach:=smoothstep(.0,1.,contact)
	root.position=Vector3(side*(.474-.012*reach),.0,.03 if left else -.013)
	root.rotation.y=side*(.32 if left else .42)
	hero.clock=(.41 if left else 2.95)+clock
	hero._pose(.0)
	hero.face.set_process(false)
	hero.face.finish.set_shader_parameter("pose_time",(1.62 if left else 1.14)+clock)
	hero.face.finish.set_shader_parameter("effort",Vector4(0.,0.,.677+.191*reach,0.))
	hero.face.finish.set_shader_parameter("attention",Vector2(-side*.0046,.0012))
	hero.body.rotation=Vector3(-.015,side*.048,side*(.027+.078*reach))
	hero.head.rotation=Vector3(.122,side*(.24+.13*reach),side*(.093 if left else -.169))
	hero._waist()
	hero.clench(.952 if left else .167)
	if left:
		var cheer:=Vector3(.709-.074*reach,1.148+.31*reach,-.204)
		_lift(hero,outside,stage.to_global(cheer),stage.global_basis*Vector3(.65,-1.,.211))
		hero.wrists[outside].rotation=Vector3(.05,.22,-.147)
	else:
		var rest:=Vector3(-.584,1.074,-.161)
		_lift(hero,outside,stage.to_global(rest),stage.global_basis*Vector3(-.855,.115,.363))
		hero.wrists[outside].global_basis=stage.global_basis*Basis.from_euler(Vector3(.136,-1.33,.787))
	hero.arms[arm].position.y=Actor.SHOULDER+.017*reach
	hero.arms[arm].position.z=-.038*reach
	var contact_plane:=Basis(Vector3.UP,-.514)
	var impact:=Handshake+contact_plane*Vector3(side*(.0171 if left else .0157),.0,side*.008)
	var wind_up:=Vector3(side*.394,1.48,-.439)
	var goal:=wind_up.lerp(impact,reach)
	goal.y+=.069*sin(reach*PI)
	var world:=stage.to_global(goal)
	_lift(hero,arm,world,stage.global_basis*Vector3(.53*side,-.949,-.851))
	var palm:=contact_plane*Basis(Vector3.BACK,PI+.24*side*(1.-reach))
	hero.wrists[arm].global_basis=stage.global_basis*palm
	hero.palms[arm].set_instance_shader_parameter("grip",.0)
	hero.palms[arm].set_instance_shader_parameter("high_five",reach)

static func _lift(hero:Actor,i:int,where:Vector3,pole:Vector3)->void:
	# Use the wrist joint, not the centre of a clenched fist, as end effector.
	var local:=hero.body.to_local(where)-hero.arms[i].position
	var along:=local.normalized()
	var a:=hero.elbows[i].position.length()
	var b:=hero.wrists[i].position.length()
	var d:=clampf(local.length(),absf(a-b)+.002,a+b-.0001)
	var advance:=(d*d+a*a-b*b)/(2.*d)
	var radius:=sqrt(maxf(.0,a*a-advance*advance))
	var hinge:=(hero.body.global_basis.inverse()*pole).slide(along).normalized()
	var mid:=advance*along+radius*hinge
	var upper:=mid.normalized()
	var fore:=(d*along-mid).normalized()
	var axis:=upper.cross(fore).normalized()
	hero.arms[i].basis=Basis(axis,-upper,axis.cross(-upper))
	hero.elbows[i].rotation=Vector3(upper.angle_to(fore),.0,.0)
	hero._bend(hero.sleeves[i],hero.elbows[i])

# A handful of warm, tapering dashes radiate around the joined palms.
# Keep them in the plane just behind the knuckles to allow for parallax.
static func applause(stage:Node3D)->Node3D:
	var spark:=MeshInstance3D.new()
	stage.add_child(spark)
	spark.position=Vector3(-.018,1.736,-.015)
	spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=StandardMaterial3D.new()
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	var strip:=ImmediateMesh.new()
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	for ray in [Vector3(4,.091,.211),Vector3(26,.08,.159),Vector3(47,.083,.202),Vector3(69,.108,.154),
			Vector3(112,.106,.175),Vector3(137,.088,.209),Vector3(155,.085,.15),Vector3(176,.081,.203)]:
		var along:=Vector3.RIGHT.rotated(Vector3.BACK,deg_to_rad(ray.x))
		var across:=Vector3(-along.y,along.x,0.)*(.009 if ray.z>.19 else .006)
		strip.surface_set_color(Color("ffeba2"))
		strip.surface_add_vertex(along*ray.y)
		strip.surface_set_color(Color("ffc033"))
		strip.surface_add_vertex(along*ray.z-across)
		strip.surface_add_vertex(along*ray.z+across)
	strip.surface_end()
	spark.mesh=strip
	return spark
