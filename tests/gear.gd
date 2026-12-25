extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const AudioShutdown:=preload("res://tests/audio_shutdown.gd")
const Wallet:=preload("res://scripts/wallet.gd")
class FailedSave extends Wallet:
	func _save()->bool:return false

var g:Driver
var errors:=0

func _initialize()->void:call_deferred("run")
func expect(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		push_error(label)
		errors+=1

func pad(button:JoyButton)->void:
	var event:=InputEventJoypadButton.new()
	event.button_index=button
	event.pressed=true
	g._input(event)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var story:=g.campaign
	story.live=true
	story.logbook.start()
	story.logbook.active=""
	g.destination_map.browse()
	var atlas:Control=g.destination_map.atlas
	g.destination_map.hide()
	atlas.here=g.player.position
	atlas._collect()
	var entries:Array=atlas.pages[atlas.GEAR]
	var w:=g.wallet
	expect(entries.size()==7,"All seven specialists have a GPS listing")
	expect(not w.buy_kit("coffee") and not w.buy_kit("bogus") and w.owned.is_empty(),"Cash required and unknown SKUs rejected")
	var blocked:=FailedSave.new()
	blocked.balance=1200
	expect(not blocked.buy_kit("tailor") and blocked.balance==1200 and not blocked.has_kit("tailor"),"Failed save rolls back debit and gear")
	var heist:=preload("res://scripts/burglary.gd").new()
	var bugs:=preload("res://scripts/pest_control.gd").new()
	heist.g=g
	bugs.g=g
	heist.add_child(heist.house)
	bugs.add_child(bugs.house)
	g.add_child(heist)
	g.add_child(bugs)
	g.gas=100.
	expect(g.sprint_cost()==5. and w.packet_gain()==40 and heist.pressure_rate()==1. and g.lunch.aim_rate()==1.,"Original rates on an existing career")
	var reach:=bugs.range_now()
	expect(not bugs.house.street_front,"Checking the upgrade range never builds an unparented porch")
	var credit:=10000
	w.award("Back pay",credit,"",true)
	var s:=g.stores
	for entry:Dictionary in entries:
		var kind:String=entry.gear
		var kit:Dictionary=w.SPECIALS[kind]
		g.player.position=entry.spot
		s.outside(1.)
		s.outside(1.)
		g.interact()
		expect(s.inside and s.active.kind==kind,"Map points to "+entry.detail)
		if not s.inside:continue
		s.passage.finish()
		s.on_floor.z=1.02
		pad(JOY_BUTTON_Y)
		pad(JOY_BUTTON_DPAD_UP)
		expect(s.counter.visible and s.catalog[s.current][0]=="kit" and kit.effect in s.feedback.text,"Browse "+kit.title)
		pad(JOY_BUTTON_A)
		credit-=kit.cost
		pad(JOY_BUTTON_A)
		expect(w.has_kit(kind) and w.balance==credit and s._status(s.catalog[s.current])=="OWNED","Charged once for "+kind)
		pad(JOY_BUTTON_B)
		pad(JOY_BUTTON_B)
	var saved:=Wallet.new()
	saved.load_career()
	atlas._collect()
	for entry:Dictionary in atlas.pages[atlas.GEAR]:
		expect(saved.has_kit(entry.gear) and "OWNED" in entry.detail,"Owned after reload "+entry.gear)
	expect(saved.balance==credit and saved.packets==1 and saved.lifetime==10000,"Cash and inventory stay together")
	g.gas=5.
	g.use_packet()
	expect(g.gas==70. and w.packets==0,"Stronger paste")
	g.runner.reset()
	expect(g.spend_sprint(.1,.05) and g.gas==67.,"Cheaper sprint")
	g.gas=100.
	expect(is_equal_approx(bugs.range_now(),reach*1.25),"Shorts reach farther")
	expect(is_equal_approx(heist.pressure_rate(),.7),"Extra stealth time")
	expect(g.lunch.aim_rate()==.75,"Slower deliveries meter")
	g.current_car=g.cars[0]
	g.nitrous.arm(g)
	expect(is_equal_approx(g.nitrous.tap,g.nitrous.TAP+.25),"Longer nitrous charge")
	g.nitrous.cut()
	g.current_car=null
	expect(w.confiscate() and w.balance==floori(credit*.75),"Protected cash")
	await AudioShutdown.finish(self,g)
	if errors==0:print("PASS gear")
	quit(int(errors>0))
