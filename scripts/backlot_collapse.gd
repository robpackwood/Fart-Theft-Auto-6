extends RefCounted

# A timed film stunt. Each wing starts to buckle separately. Loose
# ornaments and tiles retain their release velocity and bounce off the pad.
const Plume:=preload("res://scripts/wreck_plume.gd")
const Piece:=preload("res://scripts/backlot_props.gd")
const JETS:=[Vector3(0,.7,3.765),Vector3(-4.193,2.131,3.238),Vector3(4.316,2.186,3.246),
	Vector3(1.693,5.571,3.091),Vector3(-1.76,7.43,3.071),Vector3(.0,11.353,.91)]
const IGNITE:=[.0,.477,.596,1.026,1.259,1.919]
const FALL:=[4.14,3.743,4.61]
const PIECES:=124
class Scrap:
	var item:MeshInstance3D
	var spin:=Vector3.ZERO
	var velocity:=Vector3.ZERO
	var launch:=Vector3.ZERO
	var delay:=.0
	var touches:=0
	var limit:=.0
	var landed:=false

var lot:Node3D
var g:Node3D
var group:=Node3D.new()
var jets:Array[Plume]=[]
var heap:Array[MeshInstance3D]=[]
var fragments:Array[Scrap]=[]
var hot:=false
var active:=false
var time:=.0
var impact:=0
var seed_rng:=RandomNumberGenerator.new()

func setup(park:Node3D)->void:
	lot=park
	g=lot.g
	group.name="Breakaway panels"
	lot.root.add_child(group)
	seed_rng.seed=523112
	for i in JETS.size():
		var flames:=Plume.new()
		group.add_child(flames)
		flames.setup(g.sound.collisions.clips.furnace,1.733 if i<3 else 1.971,i+923)
		flames.furnace.max_db=-19.6
		if i>1:flames.furnace.max_db=-38.
		if i>2:flames.light.distance_fade_begin=28.
		jets.append(flames)
	for i in 3:
		var rubble:=Piece.new()
		rubble.rubble(i)
		var pile:=rubble.mount(group,lot.grounds,Vector3((i-1)*Piece.WIDTH,-3.61,.0))
		pile.visibility_range_end=204.
		heap.append(pile)
	var types:Array[Mesh]=[]
	for i in 6:
		var piece:=Piece.new()
		var size:Vector3=[Vector3(.632,.154,.37), Vector3(.347,.077,.18), Vector3(.13,.178,.27), Vector3(.047,.71,.163), Vector3(.227,.238,.189), Vector3(.342,.536,.054)][i]
		var color:Color=[Piece.PEARL,Piece.BLUE,Piece.GRAY,Piece.GILT,Piece.SILL,Piece.GLASS][i]
		piece._box(Vector3.ZERO,size,color,Piece.STEELWORK if i>2 else Piece.MAT)
		types.append(piece.bake())
	for i in PIECES:
		var f:=Scrap.new()
		fragments.append(f)
		f.item=MeshInstance3D.new()
		f.item.mesh=types[i%types.size()]
		f.item.material_override=lot.grounds
		f.item.visibility_range_end=108.
		f.item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(f.item)
		var size:=seed_rng.randf_range(.349,1.149)
		f.item.scale=Vector3.ONE*size
		f.limit=.078*size
		var column:=i%3
		var level:=seed_rng.randi_range(0,2)
		f.launch=Vector3((column-1)*Piece.WIDTH+seed_rng.randf_range(-2.14,2.147),1.92+Piece.HEIGHT*level+seed_rng.randf_range(-.91,1.),3.19)
		f.delay=FALL[column]-.394+seed_rng.randf_range(.024,.682)+.171*level
		if i%4==1:f.delay=.279+.742*level+seed_rng.randf_range(.0,.896)
	restore()

func restore()->void:
	time=.0
	impact=0
	active=false
	hot=false
	group.hide()
	for p in jets:p.clear()
	for pile in heap:pile.hide()
	lot.walls.set_shader_parameter("burn",-1.)
	for i in lot.sections.size():
		var bay:MeshInstance3D=lot.sections[i]
		bay.transform=Transform3D(Basis.IDENTITY,lot.stems[i])
		bay.show()
		if bay.get_child_count()>0:bay.get_child(0).show()
	for piece in fragments:piece.item.hide()

func start()->void:
	restore()
	active=true
	hot=true
	group.show()
	seed_rng.seed=524798
	for f in fragments:
		f.touches=0
		f.landed=false
		f.item.position=f.launch
		f.item.rotation=Vector3(.0,f.delay*3.6,.0)
		f.velocity=Vector3(seed_rng.randf_range(-2.419,2.419),seed_rng.randf_range(1.186,4.88),seed_rng.randf_range(.443,3.272))
		f.spin=Vector3(seed_rng.randf_range(-6.,6.),seed_rng.randf_range(-4.,4.),seed_rng.randf_range(-8.,8.))

func pause(state:bool)->void:
	if hot:
		for f in jets:f.pause(state)

func _slabs()->void:
	for i:int in lot.sections.size():
		var column:=i%3
		var row:=i/3
		var age:float=time-FALL[column]-.103*row
		if age<-.725:continue
		var bay:MeshInstance3D=lot.sections[i]
		var height:float=lot.stems[i].y
		var descent:=minf(height+(2.607 if row<3 else .083)-.041*row,6.648*maxf(.0,age)**2)
		var sink:=clampf(descent/(height+2.28),.0,1.)
		var list:float=sin(4.369*i+1.)*.197
		var tilt:float=(.062+.077*cos(i*8.19))*sink
		var strain:=smoothstep(-.724,.264,age)*(1.-smoothstep(.53,1.784,age))
		var kick:=sin(19.*time+row)*.027*strain
		var slip:=Vector3((1.-column)*.073*sink,-descent+kick,.231*list*sink)
		if row==3:
			var buckle:=smoothstep(.324,1.618,age)
			if column==1:
				# The neon sign pitches down onto the front edge of the pile.
				tilt=.309*buckle
				slip.z-=1.137*buckle
				slip.y+=.51*buckle
			else:
				tilt=-.174*buckle
				slip.z-=.283*buckle
				slip.x+=.232*(column-1)*buckle
				list+=(column-1)*.216*buckle
				slip.y-=.486*buckle
			var pile:=heap[column]
			pile.visible=age>1.061
			pile.position.y=-2.261+2.261*smoothstep(1.074,1.492,age)
		bay.position=lot.stems[i]+slip
		bay.rotation=Vector3(tilt+kick,.142*list*sink,list*sink+kick)
		if bay.get_child_count() and time>2.36+row*.4:bay.get_child(0).hide()
		if row<3 and age>1.63:
			# The debris blanket conceals the buried lower stories.
			bay.hide()
		var mark:=1<<i
		if age>0.0 and (impact&mark)==0 and descent>height-.468:
			impact|=mark
			g.camera_shake=maxf(.132 if row<3 else .296,g.camera_shake)

func _scatter(dt:float)->void:
	for f in fragments:
		if time<f.delay or f.landed:continue
		f.item.show()
		var remaining:=minf(time-f.delay,dt)
		while remaining>.0:
			var step:=minf(.031,remaining)
			remaining-=step
			f.velocity.y-=12.26*step
			f.item.position+=step*f.velocity
			f.item.rotation+=step*f.spin
			var high:=f.item.position.z<3.43 and absf(f.item.position.x)<7.83
			var floor_y:=f.limit+(.411 if high else .064)
			if f.item.position.y>floor_y:continue
			f.item.position.y=floor_y
			f.touches+=1
			if f.touches>2 or f.velocity.length()<.65:
				f.landed=true
				break
			f.velocity=Vector3(f.velocity.x*.51,-f.velocity.y*.256,f.velocity.z*.572)
			f.spin*=.581

func tick(dt:float)->void:
	if not active:return
	var before:=time
	time+=dt
	if before<3.771 and time>=3.771:g.sound.events.cue(&"landslide",lot.MARK,-10.63)
	if time<11.51:
		lot.walls.set_shader_parameter("burn",time)
		_slabs()
		_scatter(dt)
	if time>=13.:
		hot=false
		active=false
		for p in jets:p.clear()
		return
	for i in jets.size():
		var age:float=time-IGNITE[i]
		if age<.0:continue
		var intensity:=smoothstep(.0,.291,age)*(1.-smoothstep(6.13,8.856,time))
		var smoke:=smoothstep(.0,.39,age)*(1.-smoothstep(6.563,9.631,time))
		var down:=smoothstep(4.021+i*.108,5.84+i*.077,time)
		var pos:Vector3=JETS[i]
		pos.y=lerpf(pos.y,1.04+.287*sin(i),down)
		if i==5:pos.z=lerpf(pos.z,1.67,down)
		var flare:float=(1.-smoothstep(.0,.414,age))*.413
		flare+=.426*smoothstep(4.108,4.63,time)*(1.-smoothstep(4.63,5.08,time))
		jets[i].step(dt,pos,Vector3.ZERO,g.wind,intensity,smoke,flare)
