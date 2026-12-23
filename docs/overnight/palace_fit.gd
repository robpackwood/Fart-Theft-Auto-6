extends "res://docs/overnight/pod_fit.gd"

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.player.hide()
	g.city.weather.hold=180.
	for k in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	for tile:Vector2i in [Vector2i(-1,-2),Vector2i(0,0)]+g.city.island.PALACES:
		var center:=Vector3(tile.x+.5,0,tile.y+.5)*23.
		var at:=center+Vector3(0.,2.28,4.5)
		var tag:String={-1:"hut",0:"palace",-30:"portPuff",4:"windward",21:"belcher"}[tile.x]
		g.player.position=center+Vector3.BACK*6.1
		for step in 6:
			g._process(.0167)
			g.game_interface.hide()
			await process_frame
		g.player.hide()
		await shot(tag,at+Vector3(-2.,.06,9.8),at,43.)
		await shot(tag+"Road",at+Vector3(-11.,1.36,7.6),at,48.)
		print("DATA stop ",tag,at)
	finish()
