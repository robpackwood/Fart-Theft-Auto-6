extends RefCounted

# A glance has a limited field and a short hold. The eyes reach the
# subject first and keep tracking as the head catches up. Keep this
# separate from the protagonist's photo poses and in-car gaze.
static var subject := Vector3.INF
static var now := -1.
var rest:Transform3D
var hat:Node3D
var hat_fit:=Basis.IDENTITY
var phase := 0.
var rotation := Vector2.ZERO
var weight := 0.
var time := -1.
var started := -1.
var beats := PackedVector4Array()
var duration := 0.
var active := false
var performing := false
var partner:Node3D
var previous := Vector3.INF
var passing := Vector3.INF
var look_until := -1.

# Short glances use simulation time. Never interrupt a conversation.
func glance(point: Vector3, seconds: float) -> void:
	passing = point
	look_until = now + seconds

func checking() -> bool:
	return now < look_until and not active and not is_instance_valid(partner)

func _init(face:Node3D, cap:Node3D, id:int) -> void:
	rest=face.transform
	hat=cap
	if hat:hat_fit=rest.basis.inverse()*hat.basis
	phase=fposmod(.77+float(id)*.618034,1.)

func reset(face:MeshInstance3D) -> void:
	if active:face.material_override.set_shader_parameter("speech",Vector4.ZERO)
	active=false
	performing=false
	partner=null
	look_until=-1.
	beats.clear()
	rotation=Vector2.ZERO
	weight=0.
	previous=Vector3.INF
	time=-1.
	face.transform=rest
	if hat:hat.basis=rest.basis*hat_fit

# Recorded takes use the audio clock. This also works in a shop, where
# the street clock is frozen while the player talks to the clerk.
func perform(face:MeshInstance3D, pose:Vector4, live:bool) -> void:
	if not performing and live:beats.clear()
	performing=live
	active=live
	face.material_override.set_shader_parameter("speech",pose)

func target()->Vector3:
	if is_instance_valid(partner):return partner.global_position+Vector3.UP*.105
	if checking():return passing
	return subject

# A caption can also play silently, including when voices are muted.
func speak(words:String, seconds:float) -> void:
	if performing:return
	beats.clear()
	if words.is_empty():return
	beats.append(Vector4.ZERO)
	var phrase:=words.to_lower()
	var vowel:=false
	for i in phrase.length():
		var c:=phrase[i]
		var next:=Vector4(.105,.04,.09,.04)
		var voiced:=c in "aeiouy"
		if c in ".,!?:;…":
			next=Vector4.ZERO
			if c in "!?":beats[beats.size()-1].w=.93
			beats.append(Vector4(.045,.01,.02,.12))
		elif c in "bmp ":
			next=Vector4.ZERO
		elif voiced:
			match c:
				"a":next=Vector4(.55,.04,.25,.36)
				"e","i","y":next=Vector4(.23,.01,.76,.18)
				"o":next=Vector4(.4,.93,.0,.45)
				"u":next=Vector4(.21,.94,.0,.2)
			if not vowel && c==words[i]:
				next.x*=1.18
				next.w*=1.36
			if not vowel:beats.append(next*.93)
		elif c in "wqr":
			next=Vector4(.125,.67,.0,.14)
		elif c in "fv":
			next=Vector4(.062,.0,.38,.12)
		elif c in "sh":
			next=Vector4(.109,.075,.42,.05)
		beats.append(next)
		vowel=voiced
	beats.append(Vector4.ZERO)
	started=now
	duration=minf(seconds,maxf(.52,float(beats.size())*.065))
	active=true

func line_pose(at:float) -> Vector4:
	if beats.size()<2 || at<started || at>=started+duration:return Vector4.ZERO
	var t:=(at-started)/duration*(beats.size()-1)
	var i:=mini(beats.size()-2,floori(t))
	var a:=beats[maxi(0,i-1)]
	var b:=beats[i]
	var c:=beats[i+1]
	var d:=beats[mini(i+2,beats.size()-1)]
	return (.16*a+.68*b+.16*c).lerp(.16*b+.68*c+.16*d,t-i)

func watch(face:MeshInstance3D, delta:float, alarm:float) -> float:
	if time==now:return weight
	time=now
	if active and not performing:
		face.material_override.set_shader_parameter("speech",line_pose(now))
		if now>=started+duration:
			beats.clear()
			active=false
	var p:=face.global_position
	var aim:=target()
	var gap:=aim.distance_squared_to(p)
	var scanning:=checking()
	var reach:=400. if scanning else 64.
	if gap>reach && rotation==Vector2.ZERO && weight==0.:
		previous=p
		return .0
	if previous.is_finite() && previous.distance_squared_to(p)>4.:
		reset(face)
	previous=p
	var target:=Vector2.ZERO
	var attention:=0.
	if gap<reach:
		var frame:=face.get_parent_node_3d().global_basis*rest.basis
		var eye:=frame.orthonormalized().transposed()*(aim-p)-Vector3(0,.111,.086)
		var look:=eye.normalized()
		var turn:=atan2(look.x,look.z)
		var distance:=sqrt(gap)
		var catch:=smoothstep(-.125,.54,look.z)*(1.-smoothstep(4.1,7.96,distance))
		var pause:=smoothstep(-.44,.31,sin(now*1.52+phase*TAU))
		attention=catch*(1. if active or is_instance_valid(partner) else (.18+.82*pause))
		if scanning:attention=smoothstep(-.44,.17,look.z)*(1.-smoothstep(14.,20.,distance))
		var curiosity:=(.52+.231*phase+.21*float(active))*(1.-.63*alarm)
		target.x=(clampf(turn*.77,-.94,.94) if scanning else clampf(turn*curiosity,-.62,.62))*attention
		target.y=clampf(-look.y*.62,-.25,.24)*attention
	weight=lerpf(weight,attention,1.-exp(-delta*17.))
	rotation=rotation.lerp(target,1.-exp(-delta*6.7))
	if rotation.length_squared()<.000001:rotation=Vector2.ZERO
	if weight<.00075:weight=0.
	var heading:=Basis(Vector3.UP,rotation.x)*Basis(Vector3.RIGHT,rotation.y)
	face.basis=rest.basis*heading
	if hat:hat.basis=face.basis*hat_fit
	return weight
