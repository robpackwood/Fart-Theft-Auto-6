extends RefCounted
# Opening shot, local to the street stage. The heels of the palms approach
# one another while the two sets of fingertips peel away on different arcs.
const Actor:=preload("res://scripts/cartoon_hero.gd")
const Ovation:=preload("res://docs/portraits/ovation.gd")

static func duet(stage:Node3D, hero:Actor, turn:=.41, angle:=.272, spread:=-.14, tilt:=.131, offset:=-.011, height:=1.618, gap:=.051):
	var man:=hero.lead_id==1
	var side:=1. if man else -1.
	var inside:=0 if man else 1
	var free:=1-inside
	var root:=hero.get_parent() as Node3D
	root.position=Vector3(side*(.452 if man else .458),.0,.048 if man else -.029)
	root.rotation.y=side*(.312 if man else .284)
	hero.clock=.41 if man else 2.79
	hero._pose(.0)
	hero.face.set_process(false)
	hero.face.finish.set_shader_parameter("pose_time",1.57 if man else 1.46)
	hero.face.finish.set_shader_parameter("effort",Vector4(.0,.0,.442 if man else .324,.0))
	hero.body.rotation=Vector3(-.091 if man else -.053,side*.018,side*(.168 if man else .198))
	hero.head.rotation=Vector3(.154 if man else .121,side*turn-root.rotation.y-hero.body.rotation.y, -.122 if man else .111)
	hero._waist()
	hero.grip=-1.
	hero.clench(.272 if man else .168)
	hero.arms[free].rotation=Vector3(-.51 if man else -.325,.0,side*(.482 if man else .322))
	hero.elbows[free].rotation=Vector3(.56 if man else .49,-side*.184,-side*.138)
	hero.wrists[free].rotation=Vector3(.122,side*.216,-side*.039)
	hero._bend(hero.sleeves[free],hero.elbows[free])
	hero.arms[inside].position.y=Actor.SHOULDER+.034
	hero.arms[inside].position.z=-.035
	var plane:=Basis(Vector3.UP,angle)
	var contact:=Vector3(.0,height,-.226)+plane*Vector3(gap*side,0.,offset*side)
	Ovation._lift(hero,inside,stage.to_global(contact),stage.global_basis*Vector3(.145*side,-.792,-.815))
	var raised:=Basis(Vector3.BACK,PI-spread*side)
	var fan:=Basis(Vector3.RIGHT,tilt*side)
	hero.wrists[inside].global_basis=stage.global_basis*plane*fan*raised
	hero.palms[inside].set_instance_shader_parameter("grip",.0)
	hero.palms[inside].set_instance_shader_parameter("high_five",1.)
