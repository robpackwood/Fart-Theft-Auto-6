extends RefCounted

# Change jobs inside one running world. The city keeps its weather, time,
# character pool, radio, collectibles and street activity between chapters.
const Book:=preload("res://scripts/episodes.gd")
const Oven:=preload("res://scripts/dutch_oven.gd")

static func blocking(g:Node3D)->String:
	if g.club.active or g.dash.active or (g.lunch.shift and g.lunch.shift.visible):return "Leave the event first"
	if g.lunch.active:return "Finish or cancel your order on the map"
	if g.air_miles.fare_car:return "Drop off your passenger first"
	if g.fragile_air.delivery_car:return "Finish the fragile delivery first"
	if g.delivery_time>0. or g.replay_delivery>=0:return "End the delivery on the map first"
	if g.inspection_time>0.:return "Finish the air inspection first"
	if g.quiet_test_remaining>0.:return "Finish the quiet test first"
	if g.city.slalom.remaining>0.:return "Finish the slalom first"
	if g.city.transit.remaining>0.:return "Finish the transit run first"
	if g.boxing.rival:return "Finish the street fight first"
	if g.pursuit.active or g.heat>0. or g.pursuit.pending>0.:return "Lose the police first"
	return ""

static func arrive(g:Node3D,id:String,checkpoint:int)->void:
	# This runs between terrain poses. Restore requests from inside a
	# simulation step already operate on the level street grid.
	g.curb_pickup.cancel(g)
	g.mission=10
	g.destination_map._set_pin("",Vector3.INF)
	g.delivery_marker.hide()
	g.wedding.ui.pointer.hide()
	g.wedding.ui.last_stage=-1
	g.game_interface.gameplay.show()
	g.message_time=0.
	g.banner.hide()
	g.street_guide.cancel()
	g.coast_clock.leave(g)
	g.pranks.clear()
	g.boxing.reset()
	g.pursuit.reset(g)
	g.reset_jump()
	g.nitrous.cut()
	g.clear_clouds()
	g.hot_box_time=0.
	g.cabin=0.
	g.heat=0.
	# Starting or resuming from the phone must not buy a free full tank.
	g.gas=maxf(g.START_RESERVE,g.gas)
	g.patrol_event=false
	g.arrest_timer=0.
	g.camera_shake=0.
	g.camera_subject=null
	g.fart_cooldown=0.
	g.horn_cooldown=0.
	g.route_timer=0.
	g.police.position=g.POLICE_START
	g.police.hide()
	g.windows_open=false
	if g.current_car:
		var car:Node3D=g.current_car
		g._hide_headlights(car)
		car.set_meta("speed",0.)
		car.set_meta("occupied",false)
		g.vehicle_effects.release_driver(car)
		g._sync_cabin_glass(car,.0)
		g.current_car=null
	g.passenger=false
	g.player.show()
	g.player.rotation=Vector3.ZERO
	g._center_view()
	if id in ["buns","wedding","classic","coast","copies"]:
		var cyan:Node3D=g.cars[0]
		g.rollovers.reset(cyan)
		g.bodywork.restore(cyan)
		g.pushes.reset(cyan)
		g.vehicle_effects.release_driver(cyan)
		cyan.set_meta("speed",0.)
		cyan.set_meta("road_speed",0.)
		cyan.set_meta("wake_velocity",Vector3.ZERO)
		cyan.remove_meta("tire_sample")
		cyan.show()
	if g.campaign.odd_jobs.handles(id):
		g.campaign.odd_jobs.enter(id,checkpoint)
		return
	if id in Book.INDOOR:g.campaign.shifts.begin(id,checkpoint)
	match id:
		"stunt":g.backlot.job.begin(checkpoint)
		"riot":g.midway.fight.begin(checkpoint)
		"alibi":g.campaign.alibi.begin(checkpoint)
		"brown":g.metro.ride.job.begin(checkpoint)
		"tank":g.campaign.tank.enter(checkpoint)
		"signal":g.campaign.finale.enter()
		"copies":g.campaign.copies.begin(checkpoint)
		"express","dock","final":g.campaign.race.enter(id)
		"buns":
			g.wedding.begin_tour()
			if checkpoint==0 and DisplayServer.get_name()!="headless":
				g.roadshow=preload("res://scripts/roadshow.gd").new()
				g.roadshow.begin(g)
		"wedding":
			var w:Node=g.wedding
			w.tour_active=false
			w._load_run(w.SAVE,w.TITLES.size())
			w.checkpoint=checkpoint
			w.begin(checkpoint>0)
		"classic":
			_classic(g,checkpoint)
		"coast":
			g._enter_island()
		"tax":
			g.tax.checkpoint=checkpoint
			g.tax.enter()
		"dash":
			g.dash.begin()
		"fondue","deli","chili":
			g.lunch.take(Book.JOBS.find(id))
		"club","shift":
			g.player.position=Oven.DOOR+Vector3.BACK*.81
			g.update_camera(1.)
			if id=="club":g.club.start(g)
			else:g.lunch.clock_in()
	if not (g.metro.ride.active or g.dash.active or g.club.active or g.campaign.finale.active or g.campaign.tank.active):
		g.update_camera(1.)
		g.update_hud()

static func _classic(g:Node3D,beat:int)->void:
	g.player.position=g.START
	g._reset_cyan_car()
	g.npc_ids.clear()
	g.survey_index=0
	g.downtown_sampled.clear()
	g.downtown_tags=0
	g.delivery_time=0.
	g.delivery_index=0
	g.mission=beat
	if beat>=2 and beat!=5 and beat!=7:
		var car:Node3D=g.cars[0]
		g.current_car=car
		g.player.position=car.position
		g.player.hide()
		g.passenger=false
		car.set_meta("occupied",false)
	match beat:
		2:g.curb_pickup.begin(g)
		5:g._late_marker(g._nearest_downtown_sample(),"AIR SAMPLE")
		7:g._late_marker(g.SURVEY_POINTS[0],g.SURVEY_SITES[0])
		9:g._late_marker(g.GARAGE,"GARAGE")
	g.message("DOT   /   "+Book.INFO.classic.steps[beat],3.)

static func release(g:Node3D,id:String)->void:
	# Player initiated suspension. Do not erase the last stage or any
	# side activity rewards. Released vehicles remain where they parked.
	if g.campaign.odd_jobs.handles(id):g.campaign.odd_jobs.retire()
	if id in Book.INDOOR:g.campaign.shifts.retire()
	match id:
		"buns","wedding":
			g.wedding.retire()
			g.passenger=false
		"tax":g.tax.retire()
		"stunt":g.backlot.job.retire()
		"riot":g.midway.fight.retire()
		"alibi":g.campaign.alibi.retire()
		"brown":g.metro.ride.job.retire()
		"tank":g.campaign.tank.retire()
		"signal":g.campaign.finale.retire()
		"copies":g.campaign.copies.retire()
		"express","dock","final":g.campaign.race.retire()
		"club":g.club.leave()
		"shift":
			if g.lunch.shift and g.lunch.shift.visible:g.lunch.shift.close(false)
		"fondue","deli","chili":
			if g.lunch.active:g.lunch._close()
		"dash":g.dash.leave()
		"coast":g.coast_clock.leave(g)
		"classic":
			g.curb_pickup.cancel(g)
			g.delivery_time=0.
			g.delivery_index=0
			g.delivery_marker.hide()
			g.downtown_sampled.clear()
			g.downtown_tags=0
			g.survey_index=0
	g.mission=10
	g.wedding.ui.finish()
	g.wedding.ui.pointer.hide()
	g.game_interface.gameplay.show()
	g.patrol_event=false
	g.pursuit.reset(g)
	g.heat=0.
	g.arrest_timer=0.
	g.police.hide()
	g.reset_jump()
	g.nitrous.cut()
	g.pranks.clear()
	g.boxing.reset()
	g.street_guide.cancel()
	g.camera_subject=null
	if g.current_car:
		g.current_car.set_meta("speed",0.)
		g.vehicle_effects.release_driver(g.current_car)
	if g.destination_map.destination_name==g.destination_map.ACTIVE_MISSION:g.destination_map._set_pin("",Vector3.INF)
	g.update_camera(1.)
	g.update_hud()
