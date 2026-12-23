extends "res://production/street.gd"

# Staged in disposable profiles. Missions, movement and effects use the
# shipping simulation. No story outcomes or result cards in these takes.
func run()->void:
	if not setup():return
	g.player.show()
	g.camera.near=.038
	g.stores.wardrobe.cast_lead(2 if "her" in args else 1)
	if "dash" in args:await sports()
	elif "altar" in args:await altar()
	elif "vows" in args:await vows()
	elif "stunt" in args:await set_piece()
	elif "tank" in args:await pier()
	elif "fair" in args:await fairground()
	elif "cops" in args:await pursuit()
	print("PASS action ",args," ",t)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit()

func advance()->void:
	g._process(1./RATE)
	g.game_interface.hide()
	g.banner.hide()
	g.camera.reset_physics_interpolation()

func job(id:String)->void:
	var c=g.campaign
	c.live=true
	c.logbook.start()
	c.logbook.done={"buns":1,"copies":1}
	c.resume_streets()
	c.join(id)
	for i in 4:advance()

func sports()->void:
	var d=g.dash
	d.begin()
	var jumped:=-1
	for i in 405:
		if d.finished:break
		g.keys=[KEY_W]
		var gate:int=d.index
		if gate<7:
			var off:float=d.LANES[gate]-g.player.position.x
			if absf(off)>.13:g.keys.append(KEY_D if off>0. else KEY_A)
			if jumped!=gate and d.DISTANCES[gate]-d.distance<=4.6:
				d.buffer=.14
				jumped=gate
				print("JUMP ",i," ",gate)
		advance()
		d.board.hide()
		var p:Vector3=g.player.position
		var focus:=Vector3(p.x,1.33+g.jump_height*.44,p.z)
		if i<57:photo(focus+Vector3(-1.43,.34,5.27),focus+Vector3.FORWARD*1.18,43.)
		elif i<109:photo(focus+Vector3(5.56,-.45,-1.79),focus,40.)
		elif i<169:photo(focus+Vector3(.71,.05,-5.64),focus,34.)
		elif i<219:photo(focus+Vector3(-6.21,.34,2.8),focus,34.)
		elif i<271:photo(focus+Vector3(1.82,.0,-5.23),focus,39.)
		else:photo(focus+Vector3(-.92,.63,6.13),focus,42.)
		await process_frame
	print("HOOPS ",d.hits)

func altar()->void:
	var w=g.wedding
	w.begin(false)
	for i in 156:
		if i==96:g.toot()
		g.keys=[KEY_W] if i<34 else []
		advance()
		var p:Vector3=w.AISLE+Vector3.UP*1.18
		if i<51:photo(p+Vector3(3.52-i*.023,1.59,5.77),p,42.)
		elif i<92:photo(g.player.position+Vector3(2.49,1.64,-1.16),g.player.position+Vector3.UP*1.51,24.,.114)
		else:photo(p+Vector3(3.7,.37,-4.21),p,57.)
		await process_frame

func vows()->void:
	var w=g.wedding
	w.begin(false)
	for i in 144:
		if i==43:
			g.player.position=w.AISLE+Vector3.BACK*.72
			g.toot()
		g.keys=[KEY_W] if i<36 else []
		advance()
		var p:Vector3=w.AISLE+Vector3.UP*1.24
		if i<41:photo(p+Vector3(-3.+i*.029,.58,-4.84),g.player.position+Vector3.UP*1.15,34.)
		elif i<94:photo(p+Vector3(-4.71,1.2,4.05),p,48.)
		else:photo(p+Vector3(3.15,1.24,5.96),p,44.)
		await process_frame
	print("VOW ",g.mission)
	w.checkpoint=6
	w.restore()
	var car:Node3D=w.wedding_car
	car.position=Vector3(71,0,-21.16)
	for i in 210:
		g.keys=[KEY_W] if i<84 or i>=149 else [KEY_SPACE]
		if i==78:g._report_impact(10,Vector3.RIGHT,car.position)
		if i==137:g.toot()
		advance()
		var p:Vector3=car.global_position
		var face:=Basis(Vector3.UP,car.rotation.y)
		var aim:=p+Vector3.UP*1.44
		if i<56:photo(p+face*Vector3(-4.3,1.45,-6.47),aim,35.)
		elif i<118:photo(p+face*Vector3(6.11,2.24,2.47),aim,42.)
		elif i<159:photo(p+face*Vector3(3.16,2.98,-4.18),aim,39.)
		else:photo(p+face*Vector3(-2.72,1.84,5.34),aim,47.)
		if i%30==0:print("CAKE ",i," ",w.tiers," ",p)
		await process_frame

func set_piece()->void:
	job("stunt")
	var lot=g.backlot
	var j=lot.job
	if not j.active:
		push_error("Stunt lot closed")
		quit(1)
		return
	j._reset(1)
	for i in 61:
		g.keys=[KEY_D] if i<20 else [KEY_W]
		advance()
		var at:Vector3=lot.can.global_position
		photo(at+Vector3(-1.82,.66,-1.85),at+Vector3.UP*.28,35.)
		await process_frame
	g.keys=[]
	j._reset(3)
	for i in (166 if "close" in args else 254):
		if j.finishing or g.wrecks.dead:g.keys=[]
		elif g.player.position.x<lot.SITE.x+1.69:g.keys=[KEY_D]
		else:g.keys=[KEY_S]
		advance()
		var p:Vector3=g.player.position
		var f:=p+Vector3.UP*1.23
		var close:bool="close" in args
		if close:photo(p+Vector3(-1.72+i*.012,1.13,4.72),f,36.,.025)
		else:photo(p+Vector3(-3.4+i*.022,1.34,6.62),f+Vector3(-.43,.6,-1.22),52.)
		if i%25==0:print("BOOM ",i," ",p-lot.SITE," ",j.trick.time," ",g.wrecks.dead)
		await process_frame

func pier()->void:
	job("tank")
	var s=g.campaign.tank
	if not s.active:
		push_error("Tank missing")
		quit(1)
		return
	for i in 245:
		if i==66:
			s.reset(1)
			s.truck.position=Vector3(0,0,-28.)
		if i in [99,212]:s.leap()
		g.keys=[KEY_W] if i<144 else []
		advance()
		s.deck.hide()
		s.arrows.hide()
		s.stripe.hide()
		s.circle.hide()
		s.ring.hide()
		var p:Vector3=s.truck.global_position
		var aim:Vector3=p+Vector3.UP*(1.29+s.hull.position.y*.78)
		if i<38:photo(p+Vector3(4.23,1.09,6.14),aim-Vector3.BACK*1.26,44.)
		elif i<66:photo(p+Vector3(-5.37,.75,-6.08),aim,34.)
		elif i<143:photo(p+Vector3(10.77,1.19,-6.9+i*.026),aim,34.,.0,-.045)
		else:photo(p+Vector3(2.67-(i-144)*.053,1.34,-9.11),aim,36.)
		if i%15==0:print("TANK ",i," ",p," ",s.hull.position.y)
		await process_frame

func fairground()->void:
	job("riot")
	var m=g.midway
	var e=m.fight
	var b=g.boxing
	for k in e.TASTES:
		g.player.position=m.booths[k]
		for j in 15:advance()
		g.refill()
	g.player.position=m.SITE+Vector3.BACK*.73
	for i in 341:
		if i==28:g.toot()
		if b.rival and not g.wrecks.dead:
			if b.streak>=2 and b.combo>.0 and g.fart_cooldown<=.0:g.toot()
			elif b.swing<.072:g.boxing.request()
		advance()
		var p:Vector3=g.player.position
		var focus:Vector3=p.lerp(e.opponent.position,.46) if is_instance_valid(e.opponent) else p
		focus.y=1.15
		var eye:=Vector3(4.45-i*.043,1.24,5.76)
		if i>=80:eye=Vector3(-4.14,.57,2.1+sin(i*.017))
		if i>=164:eye=Vector3(3.66,.12,2.4)
		if i>=242:eye=Vector3(1.34,1.7,5.01)
		photo(focus+eye,focus,49. if i<80 else 39.,.024)
		if i==65 and e.stage==0:push_error("The food fight did not start")
		if i%18==0:print("RING ",i," ",e.flavour," ",e.stage," ",b.streak," ",b.wins)
		await process_frame

func pursuit()->void:
	var car:Node3D=g.cars[0]
	var escort:bool="escort" in args
	car.position=Vector3(1.84,0,231.0 if escort else 93.)
	car.rotation=Vector3.ZERO
	g.player.position=car.to_global(Vector3(-1.55,0,0))
	g._change_vehicle()
	g.pursuit.report(g,4.64)
	for i in 19:advance()
	for i in g.pursuit.team.size():
		var unit=g.pursuit.team[i]
		unit.car.position=car.position+Vector3([-3.11,1.1,-2.65][i],.0,8.+i*8.)
		unit.car.rotation=Vector3.ZERO
		unit.car.set_meta("road_speed",12.)
	car.set_meta("speed",14.)
	for i in 336:
		g.keys=[KEY_W] if i<92 or i>138 else [KEY_SPACE,KEY_D]
		if i==57 or i==170:g.toot()
		advance()
		var p:=car.global_position
		var patrol:Vector3=g.police.global_position
		var h:=Basis(Vector3.UP,car.rotation.y)
		var f:=p+Vector3.UP*.92
		if escort:
			var fwd:Basis=g.police.basis
			var q:=patrol+Vector3.UP*.84
			if i<78:photo(patrol+fwd*Vector3(2.11-.04*i,1.1,-5.58),q,34.,.016)
			elif i<137:photo(patrol+fwd*Vector3(-4.96,1.19,3.12),q,36.)
			elif i<222:photo(patrol+fwd*Vector3(1.44,2.26,6.61),q,41.)
			else:photo(patrol+fwd*Vector3(-3.19,1.86,-5.57),q,33.)
		elif i<74:photo(p+h*Vector3(-1.69+.042*i,1.04,-6.76),f+Vector3.BACK*1.74,34.,.021,.047)
		elif i<137:photo(p+h*Vector3(-5.21,2.04,-5.44),f,44.,.0,-.038)
		elif i<205:photo(p+h*Vector3(.55,1.47,5.69),f,45.)
		else:photo(patrol+g.police.basis*Vector3(-2.9+.031*(i-205),1.24,-6.83),patrol+Vector3.UP*.85,34.)
		if i%20==0:print("PATROL ",i," ",p," ",patrol," ",g.pursuit.count)
		await process_frame
