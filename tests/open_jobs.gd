extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Book:=preload("res://scripts/episodes.gd")
var g:Node3D
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		failures+=1
		push_error(words)

func started(id:String)->bool:
	var c:Node=g.campaign
	if c.odd_jobs.handles(id):return c.odd_jobs.active and c.odd_jobs.id==id
	if id in Book.INDOOR:return c.shifts.active and c.shifts.id==id
	if id in Book.RACES:return c.race.active and c.race.id==id
	if id in Book.JOBS:return g.lunch.active and g.lunch.order==Book.JOBS.find(id)
	match id:
		"buns","wedding":return g.wedding.active and g.wedding.tour_active==(id=="buns")
		"copies":return c.copies.active
		"classic":return g.mission==0
		"coast":return g.coastal_drive
		"dash":return g.dash.active
		"club":return g.club.active
		"shift":return g.lunch.shift and g.lunch.shift.visible
		"tank":return c.tank.active
		"tax":return g.tax.active
		"brown":return g.metro.ride.job.active
		"alibi":return c.alibi.active
		"stunt":return g.backlot.job.active
		"riot":return g.midway.fight.active
	return false

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	var c:Node=g.campaign
	var phone:Control=c.phone
	var logbook:RefCounted=c.logbook
	g.wedding.tour.checkpoint=1
	c.start_as(2)
	var disk:=preload("res://scripts/story_log.gd").new()
	disk.read()
	check(disk.step_for("buns")==1 and disk.active=="","Legacy tour progress imports without forcing a mission")
	var jobs:=Book.ORDER.duplicate()
	jobs.reverse()
	for id:String in jobs:
		if id==Book.FINALE:continue
		check(c.open_phone(id),"Phone available before "+id)
		phone._select_tab(0,id)
		phone._use(0)
		check(not phone.visible and logbook.active==id and started(id),"Launch "+id+" without completing any other job")
		g._process(.016)
		c.hold()
		check(logbook.done.is_empty() and logbook.active=="" and logbook.issue=="" and not Book.unlocked("signal",logbook.done),"Suspend "+id+" without unlocking the studio")
		await process_frame
	check(logbook.steps.size()==Book.required(),"All 28 checkpoints can coexist")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.25).timeout
	if failures==0:print("PASS open_jobs")
	quit(failures)
