extends "res://docs/overnight/pod_fit.gd"

# Actual storefronts along the restaurant and shopping routes. Check
# window depth at eye level, with the front doors closed and in the rain.
func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.city.weather.hold=180.
	g.player.hide()
	var lots:={"palace":Vector2i(0,0),"hut":Vector2i(-1,-2),"pizza":g.city.island.PIZZERIAS[0],
			"dairy":g.city.ANCHORS[4],"arcade":g.city.ANCHORS[9],"garage":g.city.ANCHORS[13],
			"hotel":g.city.ANCHORS[6],"dutch":g.city.DutchOven.TILE,"pane":g.city.ANCHORS[5]}
	for k in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	for light in ["day","rain"]:
		if light=="rain":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		for key in lots:
			var tile:Vector2i=lots[key]
			var center:=Vector3(tile.x+.5,.0,tile.y+.5)*23.
			g.player.position=center+Vector3.BACK*7.31
			for i in 6:
				g._process(.0167)
				g.game_interface.hide()
				await process_frame
			g.player.hide()
			var at:=center+Vector3(2.6,1.389,4.51)
			await shot(key+light,at+Vector3(.43,.17,3.62),at,36.)
			if key in ["hut","palace","pizza"]:
				await shot(key+"Front"+light,center+Vector3(2.87,1.89,12.46),center+Vector3(.0,2.16,4.127),41.)
			print("VIEW ",key," ",light)
	finish()
