extends RefCounted

# Music never waits for disk on a driving frame. At most two requests in
# flight, four recently played records on hand. Decks hold their own streams.
# Repeatedly rolling the dial doesn't queue up all the songs one passes.
const Crate:=preload("res://scripts/record_crate.gd")
const LIMIT:=4
const WORKERS:=2
var active:Dictionary={}
var records:Dictionary={}
var recent:Array[int]=[]
var errors:Dictionary={}
var requested:=0
var released:=0

func _keep(id:int,stream:AudioStream)->AudioStream:
	if stream==null:
		errors[id]=true
		return null
	recent.erase(id)
	recent.append(id)
	records[id]=stream
	if recent.size()>LIMIT:
		records.erase(recent.pop_front())
		released+=1
	return stream

func pump()->void:
	if active.is_empty():return
	for id:int in active.keys():
		var file:=Crate.file(id)
		var state:=ResourceLoader.load_threaded_get_status(file)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		active.erase(id)
		_keep(id,ResourceLoader.load_threaded_get(file) as AudioStream)

func fetch(id:int)->AudioStream:
	if records.has(id):
		if recent.back()!=id:
			recent.erase(id)
			recent.append(id)
		return records[id]
	if active.has(id) or errors.has(id):return null
	var file:=Crate.file(id)
	if ResourceLoader.has_cached(file):
		return _keep(id,ResourceLoader.get_cached_ref(file) as AudioStream)
	if active.size()>=WORKERS:return null
	if ResourceLoader.load_threaded_request(file,"AudioStream")==OK:
		active[id]=true
		requested+=1
	else:errors[id]=true
	return null

func warm(id:int)->void:
	if not records.has(id):fetch(id)

func finish()->void:
	for id:int in active:
		ResourceLoader.load_threaded_get(Crate.file(id))
	active.clear()
	records.clear()
	recent.clear()
