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
	verify(not journal.begin("final") and not journal.track("club") and not journal.begin("wrong"),"No jumping a locked lead")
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
	verify(journal.status("dock")=="LOCKED" and journal.status("club")=="LOCKED","One lead cannot solve the case")
	for key in ["chili","coast"]:
		finish(key)
	verify(journal.tracked=="dock" and "van" in journal.messages,"Two clues unlock the dock race in any order")
	verify(journal.begin("dash") and not journal.complete("dash",18400) and journal.tracked=="dock","Replays preserve the plot")
	journal.begin("dash")
	journal.complete("dash",22000)
	journal=fresh()
	verify(journal.best.get("dash")==18400 and journal.done.get("dash")==3,"Only the fastest time is kept")
	for key in ["dock","tax","final","signal","wedding","classic","fondue","club"]+Book.INDOOR.keys()+["brown","alibi","riot","stunt","heist","watt","pest","tank"]:
		finish(key)
	verify(journal.done.size()==Book.ORDER.size() and journal.tracked=="" and journal.choices.get("signal")==2,"All jobs with a saved ending")
	verify(Book.completion_heading(journal.done).contains("GAME COMPLETE") and Book.completion_text(journal.done).contains("All 28 jobs"),"Full completion is clearly identified")
	var partial:=journal.done.duplicate()
	partial.erase("pest")
	verify(Book.completion_heading(partial).contains("STORY COMPLETE") and Book.completion_text(partial).contains("27 of 28"),"Optional jobs remain after the story")
	partial.erase("signal")
	verify(Book.completion_heading(partial)=="" and Book.completion_text(partial)=="","No ending before the live finale")
	verify(journal.messages.count("van")==1 and journal.messages.count("dash")==1,"No duplicate texts")
	var bad:=ConfigFile.new()
	bad.set_value("story","version",1)
	bad.set_value("story","phone",{"active":90})
	bad.save(Log.FILE)
	journal=fresh()
	verify(journal.loaded_backup and journal.active=="tank","Fallback checkpoint survives an incomplete write")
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
