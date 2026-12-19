extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Wallet:=preload("res://scripts/wallet.gd")
var failures:=0
var g:Node3D

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)

func press(key:Key)->void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=key
	g._unhandled_input(e)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var ui:Control=g.game_interface
	var shop:Control=ui.shop
	var w:RefCounted=g.wallet
	var mask:int=g.camera.cull_mask
	check(w.balance==0 and not w.install(0),"No overdraft")
	g.wedding.begin_tour()
	g.wedding._next(500)
	var amount:int=w.balance
	check(amount>=150 and w.error.is_empty() and ui.cash_label.text==Wallet.dollars(amount),"First audition earns enough for a nitrous upgrade")
	g.wedding.restore()
	check(w.balance==amount,"Checkpoint retry keeps earnings")
	w.stage(true,0,500)
	check(w.balance==amount,"A repeated checkpoint does not pay twice")
	w.award("Delivery",680)
	press(KEY_U)
	check(g.paused and shop.visible and shop.rows[0].has_focus() and g.camera.cull_mask==0,"Open on foot with keyboard and suspend simulation")
	var model:Node3D=shop.preview.source
	var pad:=InputEventJoypadButton.new()
	pad.pressed=true
	pad.button_index=JOY_BUTTON_X
	g._unhandled_input(pad)
	check(shop.sticker_list.is_visible_in_tree() and shop.sticker_list.has_focus() and shop.preview.fitting,"Controller opens sticker preview")
	shop.sticker_list.select(1)
	shop.sticker_list.item_selected.emit(1)
	check(shop.preview.vinyl.has_node("BumperSticker") and not model.has_node("BumperSticker"),"Preview changes only the showroom")
	var lens:Camera3D=shop.preview.camera
	var before_turn:=lens.position
	shop.preview.rotate_car(.6)
	check(before_turn.distance_to(lens.position)>.3 and absf(shop.preview.turntable.rotation.y)>3.,"Right stick orbits the rear without changing the car")
	shop.close()
	check(not shop.fitting and not model.has_node("BumperSticker") and shop.sticker_button.has_focus(),"Back discards the preview")
	shop.sticker_button.pressed.emit()
	shop.sticker_list.item_activated.emit(1)
	check(model.has_node("BumperSticker") and model.get_meta("sticker")==0 and not shop.fitting,"Accept fits the selected car")
	shop.sticker_button.pressed.emit()
	shop.sticker_list.item_activated.emit(0)
	check(not model.has_node("BumperSticker"),"Remove vinyl without charging the wallet")
	shop.cycle()
	check(shop.preview.source!=model and shop.choices.size()>=5,"Browse the real fleet")
	shop._process(.4)
	shop.rows[0].pressed.emit()
	check(w.balance==amount+530 and w.levels[0]==1 and g.nitrous.efficiency>1.1 and g.nitrous.pressure>1.1,"Payment immediately improves thrust and gas use")
	shop.rows[0].pressed.emit()
	check(w.levels[0]==1,"Ignore accidental double press")
	press(KEY_ESCAPE)
	check(not shop.visible and not g.paused and g.camera.cull_mask==mask,"Leave the garage and restore camera and input")
	g._toggle_pause()
	ui.shop_button.pressed.emit()
	var back:=InputEventJoypadButton.new()
	back.button_index=JOY_BUTTON_B
	back.pressed=true
	g._unhandled_input(back)
	check(g.paused and not shop.visible and ui.shop_button.has_focus(),"Controller back returns to the garage entry in Pause")
	g._toggle_pause()
	var bank:=Wallet.new()
	bank.load_career()
	check(bank.balance==w.balance and bank.completed==w.completed and bank.levels==w.levels,"Reopen the saved balance, upgrades and first-time awards")
	check(not w.install(-1) and not w.install(7),"Reject an out of range item")
	w.award("Champion",12000)
	var spec:Dictionary=g.cars[0].get_meta("handling")
	var saved:=spec.duplicate()
	for i in Wallet.KITS.size():
		for j in range(w.levels[i],3):
			var before:int=w.balance
			var cost:int=w.cost(i)
			check(w.install(i) and before-w.balance==cost,"Buy %s level %d for %d"%[Wallet.KITS[i][0],j+1,cost])
		check(w.levels[i]==3 and w.cost(i)==-1 and not w.install(i),"Three level cap")
	var tuned:Dictionary=w.handling(spec)
	check(tuned.top>spec.top and tuned.power>spec.power and tuned.brakes>spec.brakes and saved==spec and g.pushes.leverage>1.4,"All builds improve without modifying the base car or AI")
	bank=Wallet.new()
	bank.load_career()
	check(bank.levels==w.levels and bank.balance==w.balance and bank.lifetime==w.lifetime,"Purchases survive another reload")
	check(Wallet.dollars(2543289)=="$2,543,289","Readable cash amounts")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failures:print("PASS garage")
	quit(failures)
