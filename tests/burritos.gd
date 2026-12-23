extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Wallet:=preload("res://scripts/wallet.gd")

var g:Driver
var failures:=0

func _initialize()->void:call_deferred("run")

func expect(ok:bool,title:String)->void:
	if ok:print("OK ",title)
	else:
		push_error("FAIL "+title)
		failures+=1

func disk()->Wallet:
	var ledger:=Wallet.new()
	ledger.load_career()
	return ledger

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var w:Wallet=g.wallet
	var p:RefCounted=g.pursuit
	var m:Node=g.game_interface.theme_player
	g.player.position=Vector3.ZERO
	for car in g.vehicle_obstacles:car.hide()
	for person in g.people:person.position=Vector3(66.,0,46.)
	w.award("Day job",420,"test-day",true)
	expect(not w.award("Day job",420,"test-day",true) and w.packets==1,"One award and one packet per job receipt")
	expect(w.equip("hat",1,60,"Hat") and w.balance==360 and disk().get_item("hat")==1,"Purchase with persistent equipment")
	expect(w.equip("hat",0,0,"") and w.equip("hat",1,60,"Hat") and disk().balance==360,"Switch back without paying twice")
	expect(not w.equip("shades",2,500,"Shades") and not w.order(400,1,"Food") and not w.order(40,10,"Food") and w.balance==360,"No overdraft or discarded packets")
	g.gas=100.
	g.use_packet()
	expect(w.packets==1 and w.balance==360,"Full gauge safeguards stored paste")
	g.gas=32.
	g.use_packet()
	expect(g.gas==72. and disk().packets==0,"Packet restores forty on the street")
	expect(w.order(10,2,"Order") and w.balance==350 and disk().packets==2,"Paid order and sealed packets")
	for n in 6:expect(p.rating(n)==n,"Burrito rating "+str(n))
	expect(not p.incident(g,2.,Vector3.ZERO,"TEST") and g.heat==0.,"No civilian call on a deserted street")
	g.people[1].position=Vector3(0,0,5.)
	expect(p.incident(g,2.,Vector3.ZERO,"TEST") and p.caller==g.people[1] and p.pending>0. and not p.active,"A local notices and starts a call")
	g.player.position=Vector3(116.,0,23.)
	p.step(g,.28)
	expect(not p.active,"Report is delayed")
	p.step(g,.28)
	expect(p.active and p.center==Vector3.ZERO and p.outside and p.reports==1,"Search starts at the report, not the escaping player")
	p.reset(g)
	g.heat=0.
	g.player.position=Vector3.ZERO
	p.report(g,6.)
	p.step(g,.016)
	g.radio.enabled=true
	m.mix_for(g,true,.5)
	expect(m.tension.playing and m.tension.gain>.8 and p.tense(),"Suspense overrides the radio in the radius")
	m.mix_for(g,false,.5)
	expect(not m.tension.playing,"Music switch includes police score")
	g.player.position=Vector3(370.,0,23.)
	var seen:Dictionary={}
	for i in 270:
		p.step(g,.05)
		seen[p.rating(g.heat)]=true
		if i==5:
			m.mix_for(g,true,.51)
			expect(p.outside and not m.tension.playing,"Exit the circle and restore the radio")
	expect(seen.size()==6 and g.heat==0. and not p.active,"Escape sheds each of five burritos then clears")
	g.arrest()
	var ledger:=disk()
	expect(ledger.balance==0 and ledger.lifetime>400 and ledger.packets==2 and ledger.get_item("hat")==1,"Arrest forfeits all cash and retains purchases")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if failures==0:print("PASS burritos")
	quit(failures)
