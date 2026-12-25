extends SceneTree

const Log:=preload("res://scripts/story_log.gd")
const Book:=preload("res://scripts/episodes.gd")
const Ending:=preload("res://scripts/airwaves_ending.gd")
const Chart:=preload("res://scripts/single_chart.gd")
const T:=preload("res://scripts/air_type.gd")
var failures:=0

func check(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		failures+=1
		push_error(words)

func take(hits:int,perfect:int)->Dictionary:
	return {"hits":hits,"perfect":perfect,"streak":hits,"points":hits*90+perfect*40,"phrase":Chart.DEFAULT,"assist":true}

func _initialize()->void:
	var save:=ProjectSettings.globalize_path("user://").simplify_path()
	if not save.begins_with(ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()+"/") or DisplayServer.get_name()!="headless":
		quit(2)
		return
	check(Ending.tier(64)==0 and Ending.tier(65)==1 and Ending.tier(87)==1 and Ending.tier(88)==2,"Both score boundaries")
	var top:=take(48,48)
	check(Ending.score(top,{})==100 and Ending.score(top,{"clean":0,"rated":19})==60,"Unmeasured jobs stay neutral and a perfect single cannot replace a rough career")
	var journal:=Log.new()
	journal.start()
	for id:String in Book.ORDER:
		if id==Book.FINALE:continue
		journal.begin(id)
		if id in Ending.NO_LOSS:
			journal.loss(id)
			journal.suspend()
			journal.begin(id)
		journal.complete(id)
	check(journal.marks.size()==19 and not true in journal.marks.values(),"Only scored jobs count and holding preserves an earlier loss")
	journal.begin("signal")
	journal.complete("signal",0,1)
	check(journal.active=="signal" and not journal.published(),"Rights alone cannot finish Dead Air")
	var titles:={}
	for level in 3:
		for side in [1,2]:
			if not journal.active:journal.begin("signal")
			journal.mix(top)
			journal.complete("signal",0,side)
			journal=Log.new()
			journal.read()
			var points:=Ending.score(journal.record,journal.edition)
			var page:=Ending.story(points,side)
			var height:=T.BODY.get_multiline_string_size(page[2],HORIZONTAL_ALIGNMENT_LEFT,556,22).y+T.BOLD.get_multiline_string_size(page[3],HORIZONTAL_ALIGNMENT_LEFT,556,22).y
			var inbox:=T.BODY.get_multiline_string_size(page[1]+". "+page[3],HORIZONTAL_ALIGNMENT_LEFT,540,22).y
			check(height<=188 and inbox<=137,"Copy fits the Gazette and phone for "+page[0]+"   "+str(height)+" / "+str(inbox))
			check(journal.published() and journal.headline()==page[0].to_upper() and Ending.tier(points)==level and journal.choices.signal==side,"Saved ending "+page[0])
			titles[page[0]]=true
		var previous:=journal.headline()
		for id:String in journal.marks.keys():
			if level==0 and journal.marks.values().count(true)>=8:break
			journal.begin(id)
			journal.complete(id,0,0,true)
		check(journal.headline()==previous,"Replays cannot rewrite a published edition")
	check(titles.size()==6,"Six distinct epilogues")
	journal.begin("dock")
	journal.loss("dock")
	journal.complete("dock")
	check(journal.marks.dock and journal.marks.values().count(true)==19,"A weaker replay preserves the best mark")
	journal.begin("signal")
	journal.mix(take(19,0))
	journal.complete("signal",0,1)
	check(Ending.tier(Ending.score(journal.record,journal.edition))==0,"Studio timing can change the story on the same route")
	check(not Ending.valid({"wrong":true},{},journal.done) and not Ending.valid(journal.marks,{"clean":20,"rated":19},journal.done),"Reject unknown goals and impossible totals")
	if failures==0:print("PASS editions")
	quit(failures)
