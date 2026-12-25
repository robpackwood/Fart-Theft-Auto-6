extends RefCounted
# One phone and one case across all activities. Save at decisions, never on a
# frame tick. Replays can earn a better time without erasing a completed lead.
const Book := preload("res://scripts/episodes.gd")
const Ending := preload("res://scripts/airwaves_ending.gd")
const FILE := "user://dead-air.cfg"
const BACKUP := FILE + ".previous"
const DRAFT := FILE + ".writing"
const VERSION := 1

var avatar:=0 # Zero preserves pre-3.3 saves.
# A fresh profile or a legacy career can have no recorded selection. Use
# the same lead for 3D scenes and callers without writing a new choice.
var player_id: int:
	get: return 2 if avatar==2 else 1
var started := false
var active := ""
var tracked := ""
var done := {}
var steps := {}
var service := []
var tasters := 0
var pest_rooms := 0 # One bit per cleared room. The player chooses the order.
var pressing := {}
var record := {}
var best := {}
var marks := {} # Best clean result for each scored job.
var edition := {} # Career totals at the last release.
var choices := {}
var messages: Array[String] = []
var seen := {}
var failed := {}
var issue := ""
var locked := false
var revision := 0
var loaded_backup := false

func read() -> void:
	if not FileAccess.file_exists(FILE) and not FileAccess.file_exists(BACKUP):
		return
	for path in [FILE, BACKUP]:
		var cfg := ConfigFile.new()
		if not FileAccess.file_exists(path) or cfg.load(path) != OK:continue
		var version:Variant=cfg.get_value("story","version",null)
		if version is int and version > VERSION:
			locked=true
			issue="Newer story save. This session won’t overwrite it."
			return
		if version!=VERSION:continue
		var data:Variant=cfg.get_value("story","phone",null)
		if not _valid(data):continue
		started=true
		avatar=data.get("avatar",0)
		done=data.done
		steps=data.steps
		service=data.get("service",[])
		tasters=data.get("tasters",0)
		pest_rooms=data.get("pest_rooms",0)
		pressing=data.get("pressing",{})
		record=data.get("record",{})
		tracked=data.tracked
		active=data.active
		# A v1 career may have reached the studio through the old short route.
		# Keep its recording, rewards and review checkpoint, but suspend the job.
		if tracked==Book.FINALE and not Book.unlocked(tracked,done):
			active=""
			tracked=""
		best=data.best
		marks=data.get("marks",{})
		edition=data.get("edition",{})
		choices=data.choices
		messages.assign(data.messages)
		seen=data.seen
		failed=data.failed
		loaded_backup=path==BACKUP
		if loaded_backup:issue="Recovered your previous checkpoint."
		return
	locked=true
	issue="Story save unreadable. This session won’t overwrite it."

func _valid(raw:Variant) -> bool:
	if not raw is Dictionary:return false
	if not raw.get("avatar",0) is int or raw.get("avatar",0) not in [0,1,2]:return false
	for k in ["done","steps","best","choices","seen","failed"]:
		if not raw.get(k) is Dictionary:return false
	for k in ["active","tracked"]:
		if not raw.get(k) is String:return false
		if raw[k]!="" and not Book.INFO.has(raw[k]):return false
	if raw.active!="" and raw.active!=raw.tracked:return false
	for k in ["done","steps","failed","best"]:
		for id in raw[k]:
			if not id is String or not Book.INFO.has(id):return false
			var v:Variant=raw[k][id]
			if not v is int or v<0:return false
			if k=="steps" and v>=Book.INFO[id].steps.size():return false
			if k!="steps" and v<1:return false
	var rooms:Variant=raw.get("pest_rooms",0)
	if not rooms is int or rooms<0 or rooms>7:return false
	if [0,1,1,2,1,2,2,3][rooms]!=mini(3,raw.steps.get("pest",0)):return false
	var food:Variant=raw.get("tasters",0)
	if not food is int or food<0 or food>3 or food>0 and not raw.steps.has("riot"):return false
	var values:Variant=raw.get("service",[])
	if not values is Array:return false
	if not values.is_empty():
		if values.size()!=7 or not raw.steps.get("shift",0) in [1,2]:return false
		for item in values:
			if not item is int or item<0 or item>1000000:return false
		if values[0]+values[4]!=(6 if raw.steps.shift==1 else 14) or values[4]>=3:return false
		if values[1]>5450 or values[2]>values[3] or values[3]>values[0] or values[5]>values[0]:return false
	if not Ending.valid(raw.get("marks",{}),raw.get("edition",{}),raw.done):return false
	for key in ["pressing","record"]:
		if not preload("res://scripts/single_chart.gd").valid(raw.get(key,{})):return false
	if not raw.get("pressing",{}).is_empty() and raw.steps.get("signal",0)!=1:return false
	if not raw.get("record",{}).is_empty() and not raw.done.has("signal"):return false
	for k in raw.choices:
		if not k is String or not raw.choices[k] is int:return false
		if raw.choices[k]<0 or raw.choices[k]>2:return false
	if raw.done.has("signal") and not raw.choices.get("signal",0) in [1,2]:return false
	if not raw.get("messages") is Array or raw.messages.size()>512:return false
	for key in raw.messages:
		if not key is String or key.length()>80:return false
	for key in raw.seen:
		if not key in raw.messages or raw.seen[key]!=true:return false
	return true

func store() -> bool:
	revision+=1
	if locked or not started:return false
	var cfg:=ConfigFile.new()
	var data:={"avatar":avatar,"active":active,"tracked":tracked,"done":done,"steps":steps,"best":best,
		"pest_rooms":pest_rooms,"tasters":tasters,"service":service,"pressing":pressing,"record":record,"marks":marks,"edition":edition,"choices":choices,"messages":messages,"seen":seen,"failed":failed}
	if not _valid(data):
		issue="Invalid checkpoint. Kept your last save."
		return false
	cfg.set_value("story","version",VERSION)
	cfg.set_value("story","phone",data)
	if cfg.save(DRAFT)!=OK:
		issue="Couldn’t save the story. Check free space."
		return false
	if not loaded_backup and FileAccess.file_exists(FILE):
		if DirAccess.rename_absolute(FILE,BACKUP)!=OK:
			issue="Couldn’t back up the story. Kept your last save."
			return false
	if DirAccess.rename_absolute(DRAFT,FILE)!=OK:
		loaded_backup=FileAccess.file_exists(BACKUP)
		issue="Couldn’t replace your story save."
		return false
	loaded_backup=false
	issue=""
	return true

func start() -> void:
	if started:return
	started=true
	add_message("open")
	store()

func add_message(key:String) -> void:
	if key.is_empty() or key in messages:return
	messages.append(key)

func mark_seen(key:String) -> void:
	if key in messages and not seen.has(key):
		seen[key]=true
		store()

func unread() -> int:
	return messages.size()-seen.size()

func step_for(id:String) -> int:
	return steps.get(id,0)

# Keep related events in story order within each section. A save from an
# earlier version can have fresh jobs in the middle of a completed act.
func offers(catalog:Array, include_locked:=true)->Array:
	var here:=[]
	var ready:=[]
	var later:=[]
	var encore:=[]
	for id:String in catalog:
		if id==active or id==tracked:here.push_front(id)
		elif not Book.unlocked(id,done):
			if include_locked:later.append(id)
		elif done.has(id):encore.append(id)
		elif steps.has(id):here.append(id)
		else:ready.append(id)
	return here+ready+later+encore

func available_count(catalog:Array)->int:
	var count:=0
	for id:String in catalog:
		if Book.unlocked(id,done) and not done.has(id):count+=1
	return count

func status(id:String) -> String:
	if id==active:return "REPLAY" if done.has(id) else "IN PROGRESS"
	if not Book.unlocked(id,done):return "LOCKED"
	if done.has(id):return "COMPLETE"
	if steps.has(id):return "RESUME"
	if id==tracked:return "TRACKED"
	return "AVAILABLE"

func track(id:String) -> bool:
	if active!="" or (id!="" and not Book.unlocked(id,done)):return false
	tracked=id
	store()
	return true

func begin(id:String) -> bool:
	if active!="" or not Book.unlocked(id,done):return false
	active=id
	tracked=id
	if not steps.has(id):steps[id]=0
	store()
	return true

func checkpoint(id:String,n:int) -> void:
	if active!=id or id.is_empty() or not Book.INFO.has(id):return
	if n<0 or n>=Book.INFO[id].steps.size() or step_for(id)==n:return
	steps[id]=n
	store()

func next_service(chef:RefCounted)->void:
	if active!="shift" or chef.level<=0 or step_for("shift")==chef.level:return
	service=[chef.solved,chef.points,chef.combo,chef.longest,chef.misses,chef.perfect,chef.early]
	checkpoint("shift",chef.level)

func mix(raw:Dictionary)->void:
	if active!="signal" or not preload("res://scripts/single_chart.gd").valid(raw):return
	pressing=raw.duplicate()
	steps.signal=0 if raw.is_empty() else 1
	store()

func suspend() -> void:
	if active.is_empty():return
	active=""
	store()

func loss(id:String) -> void:
	if active!=id or id.is_empty():return
	failed[id]=int(failed.get(id,0))+1
	store()

func published()->bool:
	return Book.finished(done) and not edition.is_empty() and not record.is_empty()

func headline()->String:
	if not published():return Book.ENDINGS[choices.get(Book.FINALE,1)]
	return Ending.story(Ending.score(record,edition),choices[Book.FINALE])[0].to_upper()

func complete(id:String,time_ms:=0,option:=0,objective_met:=false) -> bool:
	if id!=active or not Book.unlocked(id,done):return false
	if id==Book.FINALE and (option not in [1,2] or pressing.is_empty()):return false
	var first:=not done.has(id)
	done[id]=int(done.get(id,0))+1
	if time_ms>0 and (not best.has(id) or time_ms<int(best[id])):
		best[id]=time_ms
	if option in [1,2]:choices[id]=option
	if id in Ending.NO_LOSS:
		marks[id]=marks.get(id,false) or not failed.has(id)
	elif id in Ending.OBJECTIVES:
		marks[id]=marks.get(id,false) or objective_met
	if id==Book.FINALE:
		edition=Ending.freeze(marks)
		record=pressing
		pressing={}
	steps.erase(id)
	if id=="shift":service.clear()
	if id=="riot":tasters=0
	if id=="pest":pest_rooms=0
	failed.erase(id)
	active=""
	# The player chooses the next route. Only the studio sends an invitation.
	tracked=""
	if id!="final":add_message(id)
	if id in Book.TIPS and Book.evidence(done)==2:add_message("van")
	if first and id!=Book.FINALE and Book.unlocked(Book.FINALE,done):
		tracked=Book.FINALE
		add_message("final")
	if id=="signal":add_message("end"+str(option))
	store()
	return first
