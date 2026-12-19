extends Node3D

# Detached parts use the same street and curb heights as the runner.
# Keep them in world coordinates so braking and steering leave them behind.
const Relief:=preload("res://scripts/relief.gd")
class Piece:
	var model: Node3D
	var velocity: Vector3
	var angular: Vector3
	var radius: float
	var bounce: float
	var drag: float
	var age := 0.0
	var contacts := 0
	var scale: Vector3

var active: Array[Piece] = []

func toss(source: Node3D, launch_velocity: Vector3, spin: Vector3, radius: float, bounce: float, drag: float) -> void:
	var item := Piece.new()
	item.model = source.duplicate(0)
	add_child(item.model)
	item.model.global_transform = source.global_transform
	item.model.position.y+=Relief.ground(item.model.position)
	item.model.show()
	item.scale = item.model.scale
	item.radius = radius
	item.velocity = launch_velocity
	item.angular = spin
	item.bounce = bounce
	item.drag = drag
	active.append(item)
	source.hide()

func clear() -> void:
	for item in active:
		item.model.queue_free()
	active.clear()

func advance(dt: float, city: Node3D, breeze: Vector3) -> void:
	for i in range(active.size()-1,-1,-1):
		var item := active[i]
		item.age += dt
		if item.age >= 4.25:
			item.model.queue_free()
			active.remove_at(i)
			continue
		var slices := maxi(1,ceili(dt*90.0))
		for s in slices:
			_integrate(item,dt/slices,city,breeze)
		item.model.scale = item.scale*(1.0-0.99*smoothstep(3.8,4.25,item.age))

func _integrate(item: Piece, h: float, city: Node3D, breeze: Vector3) -> void:
	var p := item.model.position
	item.velocity += Vector3.DOWN*9.81*h
	item.velocity = item.velocity.lerp(breeze,1.0-exp(-h*item.drag))
	var d := item.velocity*h
	var flat: Vector3 = city.slide(Vector3(p.x,0,p.z),Vector3(d.x,0,d.z),item.radius)
	if absf(flat.x-p.x-d.x) > 0.0002:
		item.velocity.x *= -0.45
	if absf(flat.z-p.z-d.z) > 0.0002:
		item.velocity.z *= -0.45
	var floor_y := Relief.ground(flat)+maxf(0.028,city.wet_footstep_height(flat))+item.radius
	flat.y = p.y+d.y
	if flat.y <= floor_y and item.velocity.y < 0.0:
		flat.y = floor_y
		if item.velocity.y < -0.55:
			item.contacts += 1
			item.velocity.y *= -item.bounce
			item.velocity.x *= 0.76
			item.velocity.z *= 0.76
			item.angular *= 0.57
		else:
			item.velocity.y = 0.0
			item.velocity = item.velocity.move_toward(Vector3.ZERO, h*(5.4 if city.wet else 8.1))
			item.angular *= exp(-h*8.0)
	item.model.position = flat
	item.model.rotation += item.angular*h
