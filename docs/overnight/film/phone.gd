extends "res://production/city.gd"
# In-world selection of Pest in Peace via the current Jobs page.
func run()->void:
	if not setup():return
	g.player.show()
	g.game_interface.show()
	g.game_interface.gameplay.hide()
	var c:=g.campaign
	c.live=true
	c.logbook.start()
	for i in 152:
		if i==12:c.open_phone("heist")
		if i==33:c.phone._select_tab(0,"watt")
		if i==58:c.phone._select_tab(0,"pest")
		if i==94 or i==120:
			var e:=InputEventKey.new()
			e.keycode=KEY_ENTER
			e.pressed=true
			c.phone.handle(e)
		g._process(1./RATE)
		if i%30==0:print("DATA ",i," ",c.phone.is_visible_in_tree()," ",c.phone.current()," ",c.odd_jobs.active)
		await process_frame
	if c.odd_jobs.active:c.odd_jobs.retire()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit()
