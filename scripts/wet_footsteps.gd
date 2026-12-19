extends Node3D

const Relief:=preload("res://scripts/relief.gd")
const WindowFX := preload("res://scripts/effect_window.gd")
const Stride := preload("res://scripts/stride.gd")
const CAPACITY := 64
var prints: WindowFX

func _ready() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(.68,.68)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://scripts/foot_ripple.gdshader")
	prints = WindowFX.new(self,"WetFootprints",mesh,CAPACITY,finish,.82)

func advance(dt: float, wet: bool) -> void:
	if prints.size() > 0:
		if wet:
			prints.advance(dt)
		else:
			prints.clear()

func step(actor: Node3D, before: Vector3, city: Node3D) -> void:
	if not city.wet:
		if actor.has_meta("wet_step"):
			actor.remove_meta("wet_step")
		return
	var motion := actor.position - before
	var travel := motion.length()
	if travel < 0.001:
		return
	var accumulated: float = float(actor.get_meta("wet_step", 0.0)) + travel
	if accumulated < 0.69:
		actor.set_meta("wet_step", accumulated)
		return
	actor.set_meta("wet_step", 0.0)
	var heading := motion.normalized()
	var side: float = actor.get_meta("ripple_side", 1.0)
	actor.set_meta("ripple_side", -side)
	_print_at(actor.position + Vector3.UP.cross(heading) * side * 0.12,heading,side,city,1.0)

func contact(actor: Node3D, city: Node3D, left: bool, impact: float, speed: float, phase: float) -> void:
	if not city.wet:
		return
	var heading := -actor.basis.z
	var side := -1.0 if left else 1.0
	if impact > 0.0:
		for foot: float in [-1.0,1.0]:
			_print_at(actor.position+actor.basis.x*foot*0.14,heading,foot,city,1.44)
	else:
		# Account for the part of the last simulation tick after touchdown.
		var length := Stride.length_at(speed)
		var forward := Stride.reach_at(length)-length*fposmod(phase,PI)/PI
		var width := .132-.014*smoothstep(0.,.62,speed/Stride.SPRINT)
		_print_at(actor.position+actor.basis.x*side*width+heading*(forward+.052),heading,side,city,1.0)

func _print_at(point: Vector3, heading: Vector3, side: float, city: Node3D, size: float) -> void:
	var surface_height: float = city.wet_footstep_height(point)
	if surface_height < 0.0 or not city.clear_at(point, 0.0):
		return
	var at := Vector3(point.x,Relief.ground(point)+surface_height+.003,point.z)
	var axis := Relief.tangent(atan2(heading.x,heading.z),Relief.gradient(Vector2(point.x,point.z)))
	var pose := Transform3D(axis*Basis.from_scale(Vector3(size,1.,size)),at)
	prints.emit(pose,Vector3(side,0.,0.))
