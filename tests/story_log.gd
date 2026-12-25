extends SceneTree

const Log := preload("res://scripts/story_log.gd")
const Book := preload("res://scripts/episodes.gd")
var failures:=0
var journal:=Log.new()

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		failures+=1
		push_error(words)

func fresh()->RefCounted:
	var data:=Log.new()
	data.read()
	return data

func finish(id:String)->void:
	var opened:=journal.begin(id)
	var first:=journal.complete(id,0,2 if id=="signal" else 0)
	verify(opened and first and journal.issue=="",id+" brings its own checkpoint")
	journal=fresh()

func run()->void:
	var folder:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	var save:=ProjectSettings.globalize_path("user://").simplify_path()
	if not save.begins_with(folder+"/") or DisplayServer.get_name()!="headless":
		quit(2)
		return
	for key in Book.ORDER:
		verify(Book.INFO.has(key) and Book.INFO[key].steps.size()>0,"Objectives for "+key)
	journal.read()
	verify(not journal.started and not journal.locked,"No story save before Play")
	journal.start()
	verify(journal.available_count(Book.ORDER)==28 and journal.offers(Book.ORDER,false).size()==28,"All 28 jobs are playable on a fresh save")
	for key in Book.ORDER:
		if key==Book.FINALE:continue
		var blank:=Log.new()
		verify(blank.track(key) and blank.begin(key),"Start "+key+" as the first job")
		var missing:={}
		for other in Book.ORDER:
			if other!=key and other!=Book.FINALE:missing[other]=3
		missing["unknown"]=1
		verify(not Book.unlocked(Book.FINALE,missing) and Book.recommend(missing)==key,"Missing "+key+" blocks the studio even after repeats")
	verify(not journal.begin("signal") and not journal.track("signal") and not journal.begin("wrong"),"No early studio or unknown job")
	# Simulate a v1 player between recording and pressing the single.
	journal.active="signal"
	journal.tracked="signal"
	journal.steps["signal"]=1
	journal.pressing={"hits":40,"perfect":30,"points":4800,"streak":20,"phrase":"BBFH--HB","assist":false}
	verify(journal.store(),"Prepare old studio checkpoint")
	journal=fresh()
	verify(not journal.locked and journal.active=="" and journal.tracked=="" and journal.pressing.get("hits")==40 and journal.status("signal")=="LOCKED","An old take is preserved on hold until the other jobs are done")
	journal.begin("buns")
	journal.checkpoint("buns",2)
	journal.checkpoint("buns",99)
	journal.mark_seen("open")
	journal=fresh()
	verify(journal.active=="buns" and journal.step_for("buns")==2 and not journal.unread(),"Chapter, step and read state survive a boot")
	verify(not journal.complete("chili") and not journal.begin("copies"),"Completion belongs to the active job")
	journal.suspend()
	journal=fresh()
	verify(not journal.active and journal.status("buns")=="RESUME","Setting down a job retains its checkpoint")
	for key in ["buns","copies","express","shift","deli","dash"]:
		finish(key)
	verify(journal.status("dock")=="AVAILABLE" and journal.status("club")=="AVAILABLE","Dock and roof have no prerequisites")
	for key in ["chili","coast"]:
		finish(key)
	verify(journal.tracked=="" and "van" in journal.messages,"Clues send a tip without setting GPS")
	verify(journal.begin("dash") and not journal.complete("dash",18400) and journal.tracked=="","Replays preserve the route choice")
	journal.begin("dash")
	journal.complete("dash",22000)
	journal=fresh()
	verify(journal.best.get("dash")==18400 and journal.done.get("dash")==3,"Only the fastest time is kept")
	for key in ["dock","tax","final","wedding","classic","fondue","club"]+Book.INDOOR.keys()+["brown","alibi","riot","stunt","heist","watt","pest","forecast","tank"]:
		finish(key)
	verify(journal.tracked=="signal" and journal.messages[-1]=="final" and journal.status("signal")=="RESUME" and journal.pressing.hits==40,"The last job unlocks the saved take and invites you once")
	finish("signal")
	verify(journal.done.size()==Book.ORDER.size() and journal.tracked=="" and journal.choices.get("signal")==2,"All jobs with a saved ending")
	verify(Book.completion_heading(journal.done).contains("GAME COMPLETE") and Book.completion_text(journal.done).contains("All 29 jobs"),"Full completion is clearly identified")
	var partial:=journal.done.duplicate()
	partial.erase("forecast")
	verify(Book.completion_heading(partial)=="" and not Book.unlocked("signal",partial),"An old release cannot bypass the new requirements")
	journal.done=partial.duplicate()
	journal.tracked="signal"
	verify(journal.store(),"Prepare legacy completed story")
	journal=fresh()
	verify(not journal.locked and journal.record.hits==40 and journal.choices.signal==2 and not journal.begin("signal"),"Legacy master and rights survive a locked studio")
	finish("forecast")
	verify(journal.done.signal==1 and journal.messages.count("final")==1 and journal.begin("signal"),"Legacy player can replay without losing the original completion")
	journal.suspend()
	partial.erase("signal")
	verify(Book.completion_heading(partial)=="" and Book.completion_text(partial)=="","No ending before the live finale")
	verify(journal.messages.count("van")==1 and journal.messages.count("dash")==1,"No duplicate texts")
	var bad:=ConfigFile.new()
	bad.set_value("story","version",1)
	bad.set_value("story","phone",{"active":90})
	bad.save(Log.FILE)
	journal=fresh()
	verify(journal.loaded_backup and journal.active=="signal","Fallback checkpoint survives an incomplete write")
	journal.suspend()
	journal=fresh()
	verify(not journal.locked and not journal.loaded_backup and journal.active=="","Restore the backup on a normal save")
	bad.set_value("story","version",99)
	bad.save(Log.FILE)
	journal=fresh()
	var future:=FileAccess.get_sha256(Log.FILE)
	journal.start()
	verify(journal.locked and FileAccess.get_sha256(Log.FILE)==future,"Newer saves protected from downgrade")
	if failures==0:print("PASS story_log")
	quit(failures)
