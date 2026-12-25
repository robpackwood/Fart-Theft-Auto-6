extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# Normal displacements from the fitted Blender surface, in metres. The two
# rings sit just above the binding and below the print. The belt is pinned,
# while the rising thigh pushes the front panel ahead of it. The low-resolution
# control cage runs only on the active player, never on individual vertices.
const AXES := [Vector2(0,-1),Vector2(.707107,-.707107),Vector2.RIGHT,
	Vector2(.707107,.707107),Vector2.DOWN,Vector2(-.707107,.707107),
	Vector2.LEFT,Vector2(-.707107,-.707107)]
const NAMES := [&"binding_a",&"binding_b",&"panel_a",&"panel_b"]
var offsets := PackedFloat32Array()
var velocity := PackedFloat32Array()
var previous := PackedFloat32Array()
var contact := PackedFloat32Array()

# Shoulder tension travels down the side seam after a change in arm
# direction. A signed blend keeps the two opposing reaches exclusive.
var draw := 0.
var draw_speed := 0.

# Vertical inertia at the rib cage. The garment transmits a small fraction
# of the real change of speed at each footfall, including uneven ground.
const MAX_TRAVEL := .0055
var chest_height := INF
var chest_speed := 0.
var chest_offset := 0.
var chest_rate := 0.

func _init() -> void:
	for data in [offsets,velocity,previous,contact]: data.resize(16)

func reset() -> void:
	offsets.fill(0.)
	velocity.fill(0.)
	contact.fill(0.)
	draw=0.
	draw_speed=0.
	chest_height=INF
	chest_speed=0.
	chest_offset=0.
	chest_rate=0.

func settle_chest(dt:float,height:float,pace:float,wet:bool)->void:
	if not is_finite(chest_height) or dt<=.00001 or dt>.16 or absf(height-chest_height)>.18:
		chest_height=height
		chest_speed=0.
		chest_rate=0.
		chest_offset=0.
		return
	var speed:=(height-chest_height)/dt
	var accel:=clampf((speed-chest_speed)/dt,-13.,13.)
	chest_speed=speed
	chest_height=height
	var load:=-accel*.48*smoothstep(.02,.16,pace)
	var n:=ceili(dt*120.)
	var h:=dt/n
	var damping:=32. if wet else 24.
	for tick in n:
		chest_rate+=(load-623.*chest_offset-damping*chest_rate)*h
		var next:=chest_offset+chest_rate*h
		chest_offset=clampf(next,-MAX_TRAVEL,MAX_TRAVEL)
		if chest_offset!=next:chest_rate=0.

func publish(mesh: MeshInstance3D) -> void:
	ObjectValues.write(mesh, &"shoulder_draw",draw)
	ObjectValues.write(mesh, &"chest_offset",chest_offset)
	for k in 4:
		var j := k*4
		ObjectValues.write(mesh, NAMES[k],
			Vector4(offsets[j],offsets[j+1],offsets[j+2],offsets[j+3]))

func solve(dt: float, movement: Vector4, knee: Vector2, pull: Vector2, wet: bool, slim: bool) -> void:
	if dt<=.00001 or dt>.16:
		reset()
		return
	var n:=ceili(dt*120.)
	var h:=dt/n
	var decay:=exp(-h*(24. if wet else 16.))
	var inertia:=Vector2(movement.x,movement.z)
	for i in 8:
		var dir: Vector2 = AXES[i]
		var side:=smoothstep(-.6,.6,dir.x)
		var lift:=lerpf(knee.x,knee.y,side)*maxf(.0,-dir.y)
		# The collision envelope is the fitted hip surface less its sewn
		# ease. Keep the doubled binding within one mm of its rest fit.
		contact[i]=-.0008+lift*(.005 if slim else .006)
		contact[i+8]=(-.0031 if slim else -.004)+lift*.007
		var load:=dir.dot(inertia)+.17*movement.w*dir.x
		var tension:=lerpf(pull.x,pull.y,side)*absf(dir.x)
		# The double seam bears on the jeans. Transfer the pull to the
		# panel above it, especially when the fabric is heavy with water.
		previous[i]=(.094 if wet else .152)*load+.0012*tension
		previous[i+8]=.77*load+.003*tension
	var target:=clampf((pull.x-pull.y)*1.49+.25*(knee.y-knee.x)+movement.w*9.,-1.,1.)
	for tick in n:
		draw_speed=(draw_speed+(target-draw)*h*(458. if wet else 557.))*decay
		draw+=draw_speed*h
		if absf(draw)>1.:
			draw=signf(draw)
			draw_speed=.0
		for j in 16:
			var rate:=(velocity[j]+(previous[j]-offsets[j])*(540. if j<8 else 361.)*h)*decay
			velocity[j]=rate
			offsets[j]+=rate*h
		# Enforce shear around the circumference and between rows. Pair
		# corrections are equal and opposite before the contact projection.
		for iteration in 2:
			for j in 16:
				var k:=j-7 if (j&7)==7 else j+1
				var delta:=offsets[k]-offsets[j]
				var adjust:=(delta-clampf(delta,-.0045,.0045))*.5
				offsets[j]+=adjust
				offsets[k]-=adjust
				if j<8:
					delta=offsets[j+8]-offsets[j]
					adjust=(delta-clampf(delta,-.006,.006))*.5
					offsets[j]+=adjust
					offsets[j+8]-=adjust
			for j in 16:
				var projected:=clampf(offsets[j],contact[j],.0055 if j<8 else .014)
				if projected!=offsets[j]:
					velocity[j]=.0
					offsets[j]=projected
