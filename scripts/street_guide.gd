extends RefCounted

# Use the same reach, sight and door checks as the actions themselves.
# The tag follows a world point. No interaction nodes on the actor pool.
const Press := preload("res://scripts/press.gd")
const HONK_TIME := 1.45
var tag: Control
var key: Label
var action: Label
var plate: Polygon2D
var arrow: Polygon2D
var subject: Node3D
var rival := false
var refresh := 0.0
var held := 0.0
var horn_car: Node3D
var pointer: Vector3
var approach := ""
var warned := -10.0
var push := -10.0

func setup(g: Node3D) -> void:
	tag = Press.card(g.game_interface.gameplay, Rect2(0,0,200,34))
	tag.name = "StreetAction"
	Press.strip(tag, Rect2(0,0,200,34), Color("0b1229f5"), 7)
	plate = Press.strip(tag, Rect2(0,0,50,34), Press.MINT, 7)
	arrow = Press.shape(tag, PackedVector2Array([Vector2(92,34), Vector2(108,34), Vector2(100,43)]), Press.MINT)
	key = Press.text(tag, "", Rect2(3,0,43,34), 19, Press.INK, false, HORIZONTAL_ALIGNMENT_CENTER)
	action = Press.text(tag, "", Rect2(48,0,142,34), 18, Press.PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	tag.hide()

func in_free_roam(g: Node3D) -> bool:
	return g.mission == 10 and not (g.wedding.active or g.tax.active or g.dash.active or g.immersion.active)

func open_road(g: Node3D) -> bool:
	return in_free_roam(g) and g.replay_delivery < 0 and not (g.fragile_air.delivery_car or g.air_miles.fare_car
		or g.inspection_time > 0.0 or g.city.transit.remaining > 0.0 or g.city.slalom.remaining > 0.0)

func horn(g: Node3D) -> void:
	# Only arm on a deliberate press in this car. Entering with a held
	# stick, resuming another job, or holding through an arrest is safe.
	if open_road(g) and g.heat < 4.5:
		held = 0.0
		horn_car = g.current_car

func cancel() -> void:
	horn_car = null
	held = 0.0
	subject = null
	tag.hide()

func _taunt(g: Node3D, dt: float) -> void:
	if horn_car != g.current_car or not g.pressed(KEY_H,JOY_BUTTON_LEFT_STICK) or not open_road(g) or g.heat >= 4.5:
		cancel()
		return
	held += minf(dt,0.1)
	if held < HONK_TIME:
		return
	cancel()
	var level := 1 if g.heat < 1.0 else 2 if g.heat < 2.55 else 3
	var raise_to: float = [1.65, 2.85, 4.82][level-1]
	g.pursuit.report(g, raise_to - g.heat)
	g.pursuit.next_car = 0.0
	g.sound._riff(&"sousaphone",true)
	g.message(["NOISE COMPLAINT    •    Police chase started!","DOUBLE TROUBLE    •    Two patrols!","FULL BLAST    •    Three patrols!"][level-1], 2.4)
	push = g.game_time

func missed(g: Node3D) -> void:
	if g.game_time - warned < 4.0 or g.message_time > 0.0:
		return
	if g.wedding.active or g.tax.active:
		g.message("For street fights, choose FREE ROAM on the title screen.", 2.5)
	elif not g.current_car and g.jump_time <= 0.0:
		approach = "Walk up to someone and face them. Tap %s when FIGHT appears." % ("R2" if g.using_pad else "X")
		g.message(approach,2.5)
	warned = g.game_time

func tick(g: Node3D, dt: float) -> void:
	if horn_car:
		_taunt(g,dt)
	if not approach.is_empty():
		if g.banner.text != approach:
			approach = ""
		elif g.boxing.rival or g.current_car or (subject and rival):
			g.message_time = 0.0
			g.banner.hide()
			approach = ""
	if not in_free_roam(g) or g.current_car or g.jump_time > 0.0 or g.boxing.rival or g.boxing.tired > 0.0:
		subject = null
		refresh = 0.0
		return
	refresh -= dt
	if refresh <= 0.0:
		refresh = 0.075
		subject = null if g.pranks.enabled else g.boxing._find(g)
		rival = subject != null
		if not subject:
			subject = g.nearby_car()
			if subject:g.boarding.door.predict(subject,g.player.position)
	if subject and (not subject.visible or subject.position.distance_squared_to(g.player.position) > (g.boxing.REACH*g.boxing.REACH if rival else 16.0)):
		subject = null
		refresh = 0.0

func project(g: Node3D) -> void:
	if not subject or g.boxing.card.visible or g.campaign.alibi.active or g.midway.fight.active or g.backlot.job.active:
		tag.hide()
		return
	if not rival and not g.stores.nearby.is_empty() and not g.stores.facing_vehicle(subject):
		tag.hide()
		return
	pointer = subject.position + Vector3.UP * (2.03 if rival else 2.34)
	if g.camera.is_position_behind(pointer):
		tag.hide()
		return
	var at: Vector2 = g.camera.unproject_position(pointer)
	tag.visible = Rect2(109,115,1062,472).has_point(at) and not (g.banner.visible and at.y < g.banner.position.y + g.banner.size.y + 47.0)
	if not tag.visible:
		return
	tag.position = (at - Vector2(100,43)).round()
	key.text = ("R2" if g.using_pad else "X") if rival else ("△" if g.using_pad else "E")
	action.text = "FIGHT" if rival else "GET IN" if subject == g.player_car or subject.has_meta("stolen") else "STEAL   +   CHASE" if (subject in g.traffic or subject.get_meta("occupied",false) or subject.has_meta("patrol")) else "STEAL"
	plate.color = Press.MANGO if rival else Press.MINT
	arrow.color = plate.color

func caption(g: Node3D) -> String:
	var pad: bool = g.using_pad
	var horn_key := "L3" if pad else "H"
	var fart := "R1" if pad else "F"
	if g.current_car and g.current_car.has_meta("burning"):
		if g.campaign.race.active:return "ENGINE FIRE    •    Restarting at the last gate"
		return "ENGINE FIRE    •    Get out and run at least 5 yd"
	if not g.current_car and g.wrecks.near_fire:
		return "ENGINE FIRE    •    Sprint [%s] away from the wreck" % ("L3" if pad else "Shift")
	if g.lunch.at_door():
		return "THE DUTCH OVEN    •    [%s] Lunch Rush    /    [%s] Eat" % ["L1" if pad else "G", "□" if pad else "Q"]
	if held > 0.18:
		return "HOLD %s    /    %s    %.1f s" % [horn_key, "ADD A PATROL" if g.heat >= 1.0 else "START POLICE CHASE", HONK_TIME - held]
	if g.boxing.rival:
		if g.gas < 8.0:
			return "STREET FIGHT    •    Out of gas!  Swing [%s] or guard [%s]" % ["R2" if pad else "X", "L2" if pad else "Z"]
		if g.boxing.streak >= 2 and g.boxing.combo > 0.0 and g.fart_cooldown <= 0.0 and g.jump_time <= 0.0:
			return "STREET FIGHT    •    Fart now!  [%s]" % fart
		return "STREET FIGHT    •    Land two hits, then fart [%s]" % fart
	if g.pranks.enabled and not g.pursuit.active:
		return "PRANK GEAR    /    "+("LT   Focus     RT   Fire     D-pad   Change" if pad else "Z   Focus     X   Fire     J   Change")
	if g.current_car and g.rear_view:
		return "LOOKING BACK    •    Release %s to face forward" % ("R3" if pad else "T")
	if g.pursuit.active:
		if not g.current_car and g.pursuit.foot_target(g) and g.gas>=8.:return "OFFICER CLOSE    •    [%s] Fart    /    [%s] Sprint away"%[fart,"L3" if pad else "Shift"]
		if g.current_car and g.pursuit.age < 2.4 and g.pursuit.search < 0.36:
			return "POLICE CHASE    •    Drive!   Hold %s to look back" % ("R3" if pad else "T")
		if g.pursuit.dust_time > 0.0:
			return "CROP DUSTED!    •    Turn a corner and get away!"
		if g.pursuit.search >= 0.36:
			return "STAY OUTSIDE    •    Wait for the last burrito to go" if g.pursuit.outside else "SEARCHING    •    Leave the red circle to cool off faster"
		if g.current_car:
			if g.gas>=8. and open_road(g) and (g.pursuit.dusted==0 and g.pursuit.age<7. or fmod(g.pursuit.age,9.)<3.):
				return "POLICE CHASE    •    Fart [%s] to slow a car behind you" % fart
			if g.game_time - push < 1.8 or g.heat >= 4.5 or not open_road(g):
				return "POLICE CHASE    •    Turn corners to break their view"
			return "POLICE CHASE    •    Turn to hide   /   Hold %s for more cops" % horn_key
		return "POLICE CHASE    •    Sprint [%s] or steal a car [%s]" % ["L3" if pad else "Shift", "△" if pad else "E"]
	if g.current_car and open_road(g):
		if g.current_car.has_meta("patrol"):return "AIR POLICE    •    Tap %s for siren   /   Hold for a chase"%horn_key
		return "FREE ROAM    •    Tap %s to honk   /   Hold for a police chase" % horn_key
	if not g.current_car and open_road(g) and not g.destination_map.has_pin() and not g.boxing.card.visible:
		var top := "FREE ROAM      [%s] Map      [%s] Phone      [%s] Fart" % ["↑" if pad else "M", "Back" if pad else "Tab", fart]
		if rival and subject:
			return top + "\nTap %s to fight    •    Hold %s to guard" % ["R2" if pad else "X", "L2" if pad else "Z"]
		if g.boxing.wins == 0:
			return top + "\nFace a nearby pedestrian and tap %s to fight" % ("R2" if pad else "X")
		if g.pursuit.escapes == 0:
			return top + "\nTake an occupied traffic car [%s] to start a chase" % ("△" if pad else "E")
		return top
	return "FREE ROAM    •    %d noses offended" % g.npc_ids.size()
